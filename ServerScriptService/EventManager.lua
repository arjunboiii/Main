local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameConfig = require(ReplicatedStorage.Modules.GameConfig)

local EventManager = {}

local dependencies = {
    DataManager = nil,
    SendInventory = nil,
}

local remotes = {
    DonationUpdated = nil,
    CelebrationEvent = nil,
    ServerNotification = nil,
}

local donationProgress = 0
local donationGoal = GameConfig.DonationEvent.Goal
local eventActive = false

local function getVillageFolder()
    local village = Workspace:FindFirstChild("Village")
    if not village then
        village = Instance.new("Folder")
        village.Name = "Village"
        village.Parent = Workspace
    end
    return village
end

local function spawnRareMerchant()
    local village = getVillageFolder()
    local merchant = village:FindFirstChild("RareSeedMerchant")

    if not merchant then
        merchant = Instance.new("Part")
        merchant.Name = "RareSeedMerchant"
        merchant.Size = Vector3.new(4, 8, 4)
        merchant.Color = Color3.fromRGB(218, 133, 65)
        merchant.Material = Enum.Material.Neon
        merchant.Anchored = true
        merchant.Position = Vector3.new(0, 5, 0)
        merchant.Parent = village
    end

    merchant:SetAttribute("Active", true)
    task.delay(GameConfig.DonationEvent.RareMerchantDuration, function()
        if merchant and merchant.Parent then
            merchant:SetAttribute("Active", false)
            merchant.Transparency = 0.5
        end
        eventActive = false
    end)

    merchant.Transparency = 0
end

local function broadcastDonation()
    if remotes.DonationUpdated then
        remotes.DonationUpdated:FireAllClients(donationProgress, donationGoal)
    end
end

local function triggerCompletion()
    if eventActive then
        return
    end

    eventActive = true
    donationProgress = 0

    spawnRareMerchant()

    if remotes.CelebrationEvent then
        remotes.CelebrationEvent:FireAllClients("DonationGoalReached")
    end

    if remotes.ServerNotification then
        remotes.ServerNotification:FireAllClients("Community goal complete! Rare merchant has arrived.")
    end

    broadcastDonation()
end

function EventManager.Init(deps, remoteRefs)
    for key, value in pairs(deps) do
        dependencies[key] = value
    end

    for key, value in pairs(remoteRefs) do
        remotes[key] = value
    end
end

function EventManager.DonateCrop(player, cropName, amount)
    if type(cropName) ~= "string" then
        return false, "Invalid crop"
    end

    if type(amount) ~= "number" or amount <= 0 or amount % 1 ~= 0 then
        return false, "Invalid amount"
    end

    local data = dependencies.DataManager.GetPlayerData(player)
    if not data then
        return false, "Data unavailable"
    end

    local currentQty = data.Inventory[cropName] or 0
    if currentQty < amount then
        return false, "Not enough crops"
    end

    dependencies.DataManager.UpdatePlayerData(player, function(playerData)
        playerData.Inventory[cropName] = math.max((playerData.Inventory[cropName] or 0) - amount, 0)
    end)

    donationProgress = math.clamp(donationProgress + amount, 0, donationGoal)
    dependencies.SendInventory(player)
    broadcastDonation()

    if donationProgress >= donationGoal then
        triggerCompletion()
    end

    return true
end

function EventManager.SendInitialState(player)
    if remotes.DonationUpdated then
        remotes.DonationUpdated:FireClient(player, donationProgress, donationGoal)
    end
end

return EventManager
