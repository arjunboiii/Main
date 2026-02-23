local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameConfig = require(ReplicatedStorage.Modules.GameConfig)

local LevelManager = {}

function LevelManager.GetRequiredXP(level)
    local cfg = GameConfig.Leveling
    local required = cfg.BaseXP * (cfg.GrowthFactor ^ math.max(level - 1, 0))
    return math.floor(required)
end

function LevelManager.ApplyXP(data, amount)
    if amount <= 0 then
        return false, false
    end

    data.FarmingXP = math.max(0, data.FarmingXP + amount)
    local leveledUp = false

    while data.FarmingLevel < GameConfig.Leveling.MaxLevel do
        local req = LevelManager.GetRequiredXP(data.FarmingLevel)
        if data.FarmingXP < req then
            break
        end

        data.FarmingXP -= req
        data.FarmingLevel += 1
        leveledUp = true
    end

    return true, leveledUp
end

function LevelManager.ApplySeedUnlocks(data)
    for cropName, cropInfo in pairs(GameConfig.Crops) do
        if data.FarmingLevel >= cropInfo.UnlockLevel then
            data.UnlockedSeeds[cropName] = true
        end
    end
end

return LevelManager
