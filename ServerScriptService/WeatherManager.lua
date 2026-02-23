local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameConfig = require(ReplicatedStorage.Modules.GameConfig)
local RemoteNames = require(ReplicatedStorage.Modules.RemoteNames)

local WeatherManager = {}

local currentWeather = "Sunny"
local weatherEvent

local function weightedPick()
    local total = 0
    for _, weatherInfo in pairs(GameConfig.Weather.Types) do
        total += weatherInfo.Weight
    end

    local roll = Random.new():NextNumber(0, total)
    local cumulative = 0

    for weatherName, weatherInfo in pairs(GameConfig.Weather.Types) do
        cumulative += weatherInfo.Weight
        if roll <= cumulative then
            return weatherName
        end
    end

    return "Sunny"
end

function WeatherManager.Init(remoteFolder)
    weatherEvent = remoteFolder:FindFirstChild(RemoteNames.WeatherUpdated)
end

function WeatherManager.GetCurrentWeather()
    return currentWeather
end

function WeatherManager.GetGrowthMultiplier()
    local info = GameConfig.Weather.Types[currentWeather]
    return info and info.GrowthMultiplier or 1
end

function WeatherManager.GetMutationChance()
    local info = GameConfig.Weather.Types[currentWeather]
    return info and info.MutationChance or 0
end

function WeatherManager.Broadcast()
    if weatherEvent then
        weatherEvent:FireAllClients(currentWeather)
    end
end

function WeatherManager.StartLoop()
    task.spawn(function()
        while true do
            task.wait(GameConfig.Weather.CycleSeconds)
            currentWeather = weightedPick()
            WeatherManager.Broadcast()
        end
    end)
end

return WeatherManager
