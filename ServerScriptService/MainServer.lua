local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameConfig = require(ReplicatedStorage.Modules.GameConfig)
local RemoteNames = require(ReplicatedStorage.Modules.RemoteNames)

local DataManager = require(script.Parent.DataManager)
local PlotManager = require(script.Parent.PlotManager)
local FarmingManager = require(script.Parent.FarmingManager)
local LevelManager = require(script.Parent.LevelManager)
local WeatherManager = require(script.Parent.WeatherManager)
local MarketplaceManager = require(script.Parent.MarketplaceManager)
local EventManager = require(script.Parent.EventManager)

local remoteFolder = ReplicatedStorage:FindFirstChild("RemoteEvents")
if not remoteFolder then
    remoteFolder = Instance.new("Folder")
    remoteFolder.Name = "RemoteEvents"
    remoteFolder.Parent = ReplicatedStorage
end

local remotes = {}
for _, name in pairs(RemoteNames) do
    local remote = remoteFolder:FindFirstChild(name)
    if not remote then
        remote = Instance.new("RemoteEvent")
        remote.Name = name
        remote.Parent = remoteFolder
    end
    remotes[name] = remote
end

local function sendInventory(player)
    local data = DataManager.GetPlayerData(player)
    if data then
        remotes[RemoteNames.InventoryUpdated]:FireClient(player, data.Inventory, data.UnlockedSeeds)
    end
end

local function sendStats(player)
    local data = DataManager.GetPlayerData(player)
    if data then
        remotes[RemoteNames.StatsUpdated]:FireClient(player, {
            Money = data.Money,
            FarmingLevel = data.FarmingLevel,
            FarmingXP = data.FarmingXP,
            NextLevelXP = LevelManager.GetRequiredXP(data.FarmingLevel),
        })
    end
end

FarmingManager.Init({
    PlotManager = PlotManager,
    DataManager = DataManager,
    LevelManager = LevelManager,
    WeatherManager = WeatherManager,
    SendInventory = sendInventory,
    SendStats = sendStats,
})

MarketplaceManager.Init({
    DataManager = DataManager,
    SendInventory = sendInventory,
    SendStats = sendStats,
})

WeatherManager.Init(remoteFolder)

EventManager.Init({
    DataManager = DataManager,
    SendInventory = sendInventory,
}, {
    DonationUpdated = remotes[RemoteNames.DonationUpdated],
    CelebrationEvent = remotes[RemoteNames.CelebrationEvent],
    ServerNotification = remotes[RemoteNames.ServerNotification],
})

DataManager.BindAutoSave()
WeatherManager.Broadcast()
WeatherManager.StartLoop()

local function onPlayerAdded(player)
    local data = DataManager.LoadPlayer(player)
    LevelManager.ApplySeedUnlocks(data)

    local plot = PlotManager.AssignPlot(player)
    if not plot then
        player:Kick("No farm plots are currently available. Please rejoin another server.")
        return
    end

    player.CharacterAdded:Connect(function()
        task.wait(0.2)
        PlotManager.TeleportToPlot(player)
    end)

    sendInventory(player)
    sendStats(player)
    EventManager.SendInitialState(player)
    remotes[RemoteNames.WeatherUpdated]:FireClient(player, WeatherManager.GetCurrentWeather())
end

local function onPlayerRemoving(player)
    FarmingManager.ReleasePlayer(player)
    PlotManager.ReleasePlot(player)
    DataManager.ReleasePlayer(player)
end

Players.PlayerAdded:Connect(onPlayerAdded)
Players.PlayerRemoving:Connect(onPlayerRemoving)

game:BindToClose(function()
    for _, player in ipairs(Players:GetPlayers()) do
        onPlayerRemoving(player)
    end
end)

remotes[RemoteNames.RequestSoilPlacement].OnServerEvent:Connect(function(player, worldPosition)
    local success, message = FarmingManager.HandleSoilPlacement(player, worldPosition)
    if not success and message then
        remotes[RemoteNames.ServerNotification]:FireClient(player, message)
    end
end)

remotes[RemoteNames.RequestPlantSeed].OnServerEvent:Connect(function(player, cropName, worldPosition)
    local success, message = FarmingManager.HandlePlantSeed(player, cropName, worldPosition)
    if not success and message then
        remotes[RemoteNames.ServerNotification]:FireClient(player, message)
    end
end)

remotes[RemoteNames.RequestSellCrop].OnServerEvent:Connect(function(player, cropName, amount)
    local success, result = MarketplaceManager.SellCrop(player, cropName, amount)
    if success then
        remotes[RemoteNames.ServerNotification]:FireClient(player, string.format("Sold for $%d", result))
    else
        remotes[RemoteNames.ServerNotification]:FireClient(player, result or "Unable to sell")
    end
end)

remotes[RemoteNames.RequestDonateCrop].OnServerEvent:Connect(function(player, cropName, amount)
    local success, result = EventManager.DonateCrop(player, cropName, amount)
    if success then
        remotes[RemoteNames.ServerNotification]:FireClient(player, "Donation successful!")
    else
        remotes[RemoteNames.ServerNotification]:FireClient(player, result or "Donation failed")
    end
end)

for cropName, cropData in pairs(GameConfig.Crops) do
    print(string.format("[HavenHollow] Crop %s unlocks at level %d", cropName, cropData.UnlockLevel))
end
