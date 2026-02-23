local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer
local remoteFolder = ReplicatedStorage:WaitForChild("RemoteEvents")
local RemoteNames = require(ReplicatedStorage.Modules.RemoteNames)

local function getMouseHit()
    local mouse = player:GetMouse()
    local hit = mouse.Hit
    if not hit then
        return nil
    end
    return hit.Position
end

local function bindTool(tool)
    if not tool:IsA("Tool") then
        return
    end

    tool.Activated:Connect(function()
        local hitPos = getMouseHit()
        if not hitPos then
            return
        end

        if tool.Name == "SoilTool" then
            remoteFolder:WaitForChild(RemoteNames.RequestSoilPlacement):FireServer(hitPos)
        elseif tool.Name:match("Seed$") then
            local cropName = tool.Name:gsub("Seed$", "")
            remoteFolder:WaitForChild(RemoteNames.RequestPlantSeed):FireServer(cropName, hitPos)
        end
    end)
end

local function bindContainer(container)
    for _, child in ipairs(container:GetChildren()) do
        bindTool(child)
    end

    container.ChildAdded:Connect(bindTool)
end

bindContainer(player:WaitForChild("Backpack"))
if player.Character then
    bindContainer(player.Character)
end
player.CharacterAdded:Connect(bindContainer)
