local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local RemoteNames = require(ReplicatedStorage.Modules.RemoteNames)
local remoteFolder = ReplicatedStorage:WaitForChild("RemoteEvents")

local screenGui = Instance.new("ScreenGui")
screenGui.Name = "InventoryUIScreen"
screenGui.ResetOnSpawn = false
screenGui.Parent = playerGui

local frame = Instance.new("Frame")
frame.Name = "InventoryFrame"
frame.Size = UDim2.fromOffset(260, 220)
frame.Position = UDim2.fromOffset(12, 12)
frame.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
frame.BackgroundTransparency = 0.15
frame.Parent = screenGui

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, 0, 0, 30)
title.BackgroundTransparency = 1
title.Text = "Inventory"
title.TextColor3 = Color3.new(1, 1, 1)
title.TextScaled = true
title.Parent = frame

local statLabel = Instance.new("TextLabel")
statLabel.Size = UDim2.new(1, -8, 0, 64)
statLabel.Position = UDim2.fromOffset(4, 34)
statLabel.BackgroundTransparency = 1
statLabel.TextXAlignment = Enum.TextXAlignment.Left
statLabel.TextYAlignment = Enum.TextYAlignment.Top
statLabel.Text = "Money: $0\nLevel: 1\nXP: 0/100"
statLabel.TextColor3 = Color3.new(1, 1, 1)
statLabel.Font = Enum.Font.Gotham
statLabel.TextSize = 16
statLabel.Parent = frame

local inventoryLabel = Instance.new("TextLabel")
inventoryLabel.Size = UDim2.new(1, -8, 1, -104)
inventoryLabel.Position = UDim2.fromOffset(4, 98)
inventoryLabel.BackgroundTransparency = 1
inventoryLabel.TextXAlignment = Enum.TextXAlignment.Left
inventoryLabel.TextYAlignment = Enum.TextYAlignment.Top
inventoryLabel.TextWrapped = true
inventoryLabel.Text = "Crops:\n-"
inventoryLabel.TextColor3 = Color3.new(1, 1, 1)
inventoryLabel.Font = Enum.Font.Gotham
inventoryLabel.TextSize = 15
inventoryLabel.Parent = frame

local function formatInventory(inventory)
    local lines = { "Crops:" }
    for cropName, amount in pairs(inventory) do
        if amount > 0 then
            table.insert(lines, string.format("%s x%d", cropName, amount))
        end
    end

    if #lines == 1 then
        table.insert(lines, "-")
    end

    return table.concat(lines, "\n")
end

remoteFolder:WaitForChild(RemoteNames.InventoryUpdated).OnClientEvent:Connect(function(inventory)
    inventoryLabel.Text = formatInventory(inventory)
end)

remoteFolder:WaitForChild(RemoteNames.StatsUpdated).OnClientEvent:Connect(function(stats)
    statLabel.Text = string.format(
        "Money: $%d\nLevel: %d\nXP: %d/%d",
        stats.Money,
        stats.FarmingLevel,
        stats.FarmingXP,
        stats.NextLevelXP
    )
end)
