local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameConfig = require(ReplicatedStorage.Modules.GameConfig)

local PlotManager = {}

local plotOwners = {}
local playerPlots = {}

local function getPlotsFolder()
    local plotsFolder = Workspace:FindFirstChild("Plots")
    assert(plotsFolder, "Workspace.Plots is required")
    return plotsFolder
end

local function isPlotFree(plotModel)
    return plotOwners[plotModel] == nil
end

local function setPlotAttributes(plotModel, ownerUserId, ownerName)
    plotModel:SetAttribute("OwnerUserId", ownerUserId)
    plotModel:SetAttribute("OwnerName", ownerName)
end

function PlotManager.AssignPlot(player)
    if playerPlots[player.UserId] then
        return playerPlots[player.UserId]
    end

    local plotsFolder = getPlotsFolder()
    for _, plotModel in ipairs(plotsFolder:GetChildren()) do
        if plotModel:IsA("Model") and isPlotFree(plotModel) then
            plotOwners[plotModel] = player.UserId
            playerPlots[player.UserId] = plotModel
            setPlotAttributes(plotModel, player.UserId, player.Name)
            return plotModel
        end
    end

    return nil
end

function PlotManager.GetPlayerPlot(player)
    return playerPlots[player.UserId]
end

function PlotManager.IsPlayerInsideOwnPlot(player, worldPosition)
    local plotModel = playerPlots[player.UserId]
    if not plotModel then
        return false
    end

    local boundary = plotModel:FindFirstChild("Boundary")
    if not boundary or not boundary:IsA("BasePart") then
        return false
    end

    local localPoint = boundary.CFrame:PointToObjectSpace(worldPosition)
    local half = boundary.Size * 0.5
    local pad = GameConfig.Plot.BuildRadiusPadding

    return math.abs(localPoint.X) <= half.X - pad
        and math.abs(localPoint.Z) <= half.Z - pad
        and math.abs(localPoint.Y) <= half.Y + 8
end

function PlotManager.TeleportToPlot(player)
    local character = player.Character
    local plotModel = playerPlots[player.UserId]

    if not character or not plotModel then
        return
    end

    local hrp = character:FindFirstChild("HumanoidRootPart")
    local spawnPart = plotModel:FindFirstChild("Spawn") or plotModel.PrimaryPart

    if hrp and spawnPart and spawnPart:IsA("BasePart") then
        hrp.CFrame = CFrame.new(spawnPart.Position + GameConfig.Plot.AssignSpawnOffset)
    end
end

function PlotManager.ReleasePlot(player)
    local plotModel = playerPlots[player.UserId]
    if not plotModel then
        return
    end

    plotOwners[plotModel] = nil
    playerPlots[player.UserId] = nil
    setPlotAttributes(plotModel, 0, "")
end

return PlotManager
