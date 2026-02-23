local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local GameConfig = require(ReplicatedStorage.Modules.GameConfig)
local RemoteNames = require(ReplicatedStorage.Modules.RemoteNames)

local remotes = ReplicatedStorage:WaitForChild("RemoteEvents")

local screenGui = Instance.new("ScreenGui")
screenGui.Name = "MarketUIScreen"
screenGui.ResetOnSpawn = false
screenGui.Parent = playerGui

local frame = Instance.new("Frame")
frame.Size = UDim2.fromOffset(280, 200)
frame.Position = UDim2.new(1, -292, 0, 12)
frame.BackgroundColor3 = Color3.fromRGB(25, 37, 52)
frame.BackgroundTransparency = 0.15
frame.Parent = screenGui

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, 0, 0, 28)
title.BackgroundTransparency = 1
title.Text = "Marketplace"
title.TextScaled = true
title.TextColor3 = Color3.new(1, 1, 1)
title.Parent = frame

local y = 34
for cropName, cropInfo in pairs(GameConfig.Crops) do
    local button = Instance.new("TextButton")
    button.Size = UDim2.new(1, -12, 0, 30)
    button.Position = UDim2.fromOffset(6, y)
    button.Text = string.format("Sell 1 %s ($%d)", cropName, cropInfo.SalePrice)
    button.BackgroundColor3 = Color3.fromRGB(55, 88, 120)
    button.TextColor3 = Color3.new(1, 1, 1)
    button.Font = Enum.Font.GothamSemibold
    button.TextSize = 14
    button.Parent = frame

    button.MouseButton1Click:Connect(function()
        remotes:WaitForChild(RemoteNames.RequestSellCrop):FireServer(cropName, 1)
    end)

    y += 34
end
