local Players = game:GetService("Players")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local RemoteNames = require(ReplicatedStorage.Modules.RemoteNames)
local remotes = ReplicatedStorage:WaitForChild("RemoteEvents")

local notifyGui = Instance.new("ScreenGui")
notifyGui.Name = "WorldEventsGUI"
notifyGui.ResetOnSpawn = false
notifyGui.Parent = playerGui

local banner = Instance.new("TextLabel")
banner.Size = UDim2.new(0.5, 0, 0, 36)
banner.Position = UDim2.new(0.25, 0, 0, 10)
banner.BackgroundTransparency = 0.2
banner.BackgroundColor3 = Color3.fromRGB(20, 20, 20)
banner.TextColor3 = Color3.new(1, 1, 1)
banner.Visible = false
banner.Parent = notifyGui

local function showMessage(message)
    banner.Text = message
    banner.Visible = true
    task.delay(3, function()
        if banner then
            banner.Visible = false
        end
    end)
end

remotes:WaitForChild(RemoteNames.ServerNotification).OnClientEvent:Connect(showMessage)

remotes:WaitForChild(RemoteNames.WeatherUpdated).OnClientEvent:Connect(function(weatherName)
    if weatherName == "Sunny" then
        Lighting.Brightness = 2
        Lighting.ClockTime = 14
    elseif weatherName == "Rain" then
        Lighting.Brightness = 1.4
        Lighting.ClockTime = 13
    elseif weatherName == "Storm" then
        Lighting.Brightness = 0.9
        Lighting.ClockTime = 18
    end

    showMessage("Weather changed to " .. weatherName)
end)
