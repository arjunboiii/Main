local Players = game:GetService("Players")
local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameConfig = require(ReplicatedStorage.Modules.GameConfig)

local DataManager = {}
DataManager.__index = DataManager

local dataStore = DataStoreService:GetDataStore(GameConfig.DataStore.Name)
local sessionData = {}
local dirtyFlags = {}

local function deepCopy(value)
    if type(value) ~= "table" then
        return value
    end

    local copy = {}
    for key, child in pairs(value) do
        copy[key] = deepCopy(child)
    end
    return copy
end

local function mergeDefaults(defaults, loaded)
    local merged = deepCopy(defaults)
    if type(loaded) ~= "table" then
        return merged
    end

    for key, value in pairs(loaded) do
        if type(value) == "table" and type(merged[key]) == "table" then
            merged[key] = mergeDefaults(merged[key], value)
        else
            merged[key] = value
        end
    end

    return merged
end

local function getKey(userId)
    return string.format("user_%d", userId)
end

function DataManager.LoadPlayer(player)
    local key = getKey(player.UserId)
    local data

    local ok, result = pcall(function()
        return dataStore:GetAsync(key)
    end)

    if not ok then
        warn(string.format("[DataManager] Failed loading %s: %s", player.Name, tostring(result)))
        data = deepCopy(GameConfig.DefaultPlayerData)
    else
        data = mergeDefaults(GameConfig.DefaultPlayerData, result)
    end

    sessionData[player.UserId] = data
    dirtyFlags[player.UserId] = false
    return data
end

function DataManager.GetPlayerData(player)
    return sessionData[player.UserId]
end

function DataManager.MarkDirty(player)
    if sessionData[player.UserId] then
        dirtyFlags[player.UserId] = true
    end
end

function DataManager.UpdatePlayerData(player, mutator)
    local data = sessionData[player.UserId]
    if not data then
        return false, "Missing session data"
    end

    local ok, err = pcall(function()
        mutator(data)
    end)

    if not ok then
        warn(string.format("[DataManager] Mutator failed for %s: %s", player.Name, tostring(err)))
        return false, "Mutator failed"
    end

    dirtyFlags[player.UserId] = true
    return true
end

function DataManager.SavePlayer(player, force)
    local userId = player.UserId
    local data = sessionData[userId]
    if not data then
        return true
    end

    if not dirtyFlags[userId] and not force then
        return true
    end

    local key = getKey(userId)
    local retries = GameConfig.DataStore.SaveRetries
    local success = false
    local lastError

    for attempt = 1, retries do
        local ok, err = pcall(function()
            dataStore:UpdateAsync(key, function(old)
                old = type(old) == "table" and old or {}
                local payload = deepCopy(data)
                payload._meta = {
                    SavedAt = os.time(),
                    ServerJobId = game.JobId,
                }
                return payload
            end)
        end)

        if ok then
            success = true
            break
        end

        lastError = err
        task.wait(attempt)
    end

    if not success then
        warn(string.format("[DataManager] Save failed for %s: %s", player.Name, tostring(lastError)))
        return false
    end

    dirtyFlags[userId] = false
    return true
end

function DataManager.ReleasePlayer(player)
    DataManager.SavePlayer(player, true)
    sessionData[player.UserId] = nil
    dirtyFlags[player.UserId] = nil
end

function DataManager.BindAutoSave()
    task.spawn(function()
        while true do
            task.wait(60)
            for _, player in ipairs(Players:GetPlayers()) do
                DataManager.SavePlayer(player, false)
            end
        end
    end)
end

return DataManager
