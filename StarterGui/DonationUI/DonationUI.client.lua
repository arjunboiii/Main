local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local GameConfig = require(ReplicatedStorage.Modules.GameConfig)
local RemoteNames = require(ReplicatedStorage.Modules.RemoteNames)

local remotes = ReplicatedStorage:WaitForChild("RemoteEvents")

local screenGui = Instance.new("ScreenGui")
screenGui.Name = "DonationUIScreen"
screenGui.ResetOnSpawn = false
screenGui.Parent = playerGui

local frame = Instance.new("Frame")
frame.Size = UDim2.fromOffset(320, 140)
frame.Position = UDim2.new(0.5, -160, 1, -150)
frame.BackgroundColor3 = Color3.fromRGB(44, 31, 68)
frame.BackgroundTransparency = 0.2
frame.Parent = screenGui

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, 0, 0, 28)
title.BackgroundTransparency = 1
title.Text = "Community Donation Goal"
title.TextColor3 = Color3.new(1, 1, 1)
title.TextScaled = true
title.Parent = frame

local progressBarBg = Instance.new("Frame")
progressBarBg.Size = UDim2.new(1, -12, 0, 24)
progressBarBg.Position = UDim2.fromOffset(6, 40)
progressBarBg.BackgroundColor3 = Color3.fromRGB(34, 34, 34)
progressBarBg.Parent = frame

local progressBar = Instance.new("Frame")
progressBar.Size = UDim2.fromScale(0, 1)
progressBar.BackgroundColor3 = Color3.fromRGB(128, 203, 196)
progressBar.Parent = progressBarBg

local progressLabel = Instance.new("TextLabel")
progressLabel.Size = UDim2.new(1, 0, 0, 24)
progressLabel.Position = UDim2.fromOffset(0, 68)
progressLabel.BackgroundTransparency = 1
progressLabel.Text = "0 / " .. GameConfig.DonationEvent.Goal
progressLabel.TextColor3 = Color3.new(1, 1, 1)
progressLabel.TextScaled = true
progressLabel.Parent = frame

local donateButton = Instance.new("TextButton")
donateButton.Size = UDim2.new(1, -12, 0, 28)
donateButton.Position = UDim2.fromOffset(6, 100)
donateButton.Text = "Donate 1 Carrot"
donateButton.BackgroundColor3 = Color3.fromRGB(99, 69, 146)
donateButton.TextColor3 = Color3.new(1, 1, 1)
donateButton.Parent = frame

donateButton.MouseButton1Click:Connect(function()
    remotes:WaitForChild(RemoteNames.RequestDonateCrop):FireServer("Carrot", 1)
end)

remotes:WaitForChild(RemoteNames.DonationUpdated).OnClientEvent:Connect(function(progress, goal)
    local alpha = goal > 0 and (progress / goal) or 0
    progressBar.Size = UDim2.fromScale(math.clamp(alpha, 0, 1), 1)
    progressLabel.Text = string.format("%d / %d", progress, goal)
end)

remotes:WaitForChild(RemoteNames.CelebrationEvent).OnClientEvent:Connect(function(eventType)
    if eventType == "DonationGoalReached" then
        frame.BackgroundColor3 = Color3.fromRGB(245, 184, 73)
        task.delay(3, function()
            if frame then
                frame.BackgroundColor3 = Color3.fromRGB(44, 31, 68)
            end
        end)
    end
end)
