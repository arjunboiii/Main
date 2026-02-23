local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local GameConfig = require(ReplicatedStorage.Modules.GameConfig)

local FarmingManager = {}

local activeCrops = {}
local playerSoil = {}
local placementThrottle = {}

local dependencies = {
    PlotManager = nil,
    DataManager = nil,
    LevelManager = nil,
    WeatherManager = nil,
    SendInventory = nil,
    SendStats = nil,
}

local function getPlotFarmFolder(plotModel)
    local farmFolder = plotModel:FindFirstChild("FarmTiles")
    if not farmFolder then
        farmFolder = Instance.new("Folder")
        farmFolder.Name = "FarmTiles"
        farmFolder.Parent = plotModel
    end
    return farmFolder
end

local function getCropFolder()
    local folder = Workspace:FindFirstChild("Crops")
    if not folder then
        folder = Instance.new("Folder")
        folder.Name = "Crops"
        folder.Parent = Workspace
    end
    return folder
end

local function quantize(value, grid)
    return math.round(value / grid) * grid
end

local function cellKey(position)
    return string.format("%d:%d", math.floor(position.X), math.floor(position.Z))
end

local function createSoilPart(plotModel, position)
    local tile = Instance.new("Part")
    tile.Name = "SoilTile"
    tile.Size = Vector3.new(GameConfig.Plot.SoilGridSize, 1, GameConfig.Plot.SoilGridSize)
    tile.Anchored = true
    tile.Material = Enum.Material.Ground
    tile.Color = Color3.fromRGB(101, 67, 33)
    tile.TopSurface = Enum.SurfaceType.Smooth
    tile.BottomSurface = Enum.SurfaceType.Smooth
    tile.CFrame = CFrame.new(position)
    tile.Parent = getPlotFarmFolder(plotModel)
    return tile
end

local function buildCropModel(cropName, stage, worldPos, isMutated)
    local cropAssets = ReplicatedStorage:FindFirstChild("CropAssets")
    local cropFolder = cropAssets and cropAssets:FindFirstChild(cropName)
    local template = cropFolder and cropFolder:FindFirstChild("Stage" .. stage)

    local model
    if template and template:IsA("Model") then
        model = template:Clone()
    else
        model = Instance.new("Model")
        model.Name = cropName .. "_Stage" .. stage

        local stalk = Instance.new("Part")
        stalk.Name = "Primary"
        stalk.Size = Vector3.new(2, 1 + stage, 2)
        stalk.Color = isMutated and Color3.fromRGB(167, 97, 255) or Color3.fromRGB(85, 170, 0)
        stalk.Material = Enum.Material.Grass
        stalk.Anchored = true
        stalk.CFrame = CFrame.new(worldPos + Vector3.new(0, stalk.Size.Y * 0.5, 0))
        stalk.Parent = model
        model.PrimaryPart = stalk
    end

    if not model.PrimaryPart then
        local firstPart = model:FindFirstChildWhichIsA("BasePart", true)
        if firstPart then
            model.PrimaryPart = firstPart
        end
    end

    if model.PrimaryPart then
        model:PivotTo(CFrame.new(worldPos))
    end

    model.Parent = getCropFolder()
    return model
end

local function destroyCropVisual(cropRecord)
    if cropRecord and cropRecord.Model and cropRecord.Model.Parent then
        cropRecord.Model:Destroy()
    end
end

local function sendState(player)
    dependencies.SendInventory(player)
    dependencies.SendStats(player)
end

local function grantHarvestRewards(player, cropName, isMutated)
    local cropInfo = GameConfig.Crops[cropName]
    if not cropInfo then
        return
    end

    dependencies.DataManager.UpdatePlayerData(player, function(data)
        data.Inventory[cropName] = (data.Inventory[cropName] or 0) + 1
        local xp = cropInfo.XP
        if isMutated then
            xp = math.floor(xp * 1.5)
        end
        local _, leveled = dependencies.LevelManager.ApplyXP(data, xp)
        if leveled then
            dependencies.LevelManager.ApplySeedUnlocks(data)
        end
    end)

    sendState(player)
end

local function runGrowth(cropId)
    local record = activeCrops[cropId]
    if not record then
        return
    end

    local cropInfo = GameConfig.Crops[record.CropName]
    if not cropInfo then
        activeCrops[cropId] = nil
        return
    end

    for stage = 1, cropInfo.GrowthStages do
        record.Stage = stage
        destroyCropVisual(record)
        record.Model = buildCropModel(record.CropName, stage, record.WorldPosition, record.IsMutated)

        if stage < cropInfo.GrowthStages then
            local multiplier = dependencies.WeatherManager.GetGrowthMultiplier()
            local stageDuration = cropInfo.StageDurations[stage] or cropInfo.StageDurations[#cropInfo.StageDurations]
            task.wait(math.max(stageDuration * multiplier, 1))

            if not activeCrops[cropId] then
                return
            end

            local mutationRoll = Random.new():NextNumber()
            if mutationRoll <= dependencies.WeatherManager.GetMutationChance() then
                record.IsMutated = true
            end
        else
            local prompt = Instance.new("ProximityPrompt")
            prompt.Name = "HarvestPrompt"
            prompt.ActionText = "Harvest"
            prompt.ObjectText = record.CropName
            prompt.KeyboardKeyCode = Enum.KeyCode.E
            prompt.MaxActivationDistance = 10
            prompt.HoldDuration = 0
            prompt.RequiresLineOfSight = false
            prompt.Parent = record.Model.PrimaryPart

            prompt.Triggered:Connect(function(player)
                local active = activeCrops[cropId]
                if not active or active.Harvested then
                    return
                end

                if player.UserId ~= active.OwnerUserId then
                    return
                end

                active.Harvested = true
                grantHarvestRewards(player, active.CropName, active.IsMutated)
                destroyCropVisual(active)
                activeCrops[cropId] = nil
            end)
        end
    end
end

function FarmingManager.Init(deps)
    for key, value in pairs(deps) do
        dependencies[key] = value
    end
end

function FarmingManager.HandleSoilPlacement(player, worldPosition)
    if typeof(worldPosition) ~= "Vector3" then
        return false, "Invalid position"
    end

    local now = os.clock()
    if placementThrottle[player.UserId] and now - placementThrottle[player.UserId] < GameConfig.Plot.SoilPlacementCooldown then
        return false, "Slow down"
    end
    placementThrottle[player.UserId] = now

    local plot = dependencies.PlotManager.GetPlayerPlot(player)
    if not plot then
        return false, "No plot"
    end

    if not dependencies.PlotManager.IsPlayerInsideOwnPlot(player, worldPosition) then
        return false, "Outside plot"
    end

    playerSoil[player.UserId] = playerSoil[player.UserId] or {}
    local soilMap = playerSoil[player.UserId]
    local soilCount = 0
    for _ in pairs(soilMap) do
        soilCount += 1
    end
    if soilCount >= GameConfig.Plot.MaxSoilTilesPerPlot then
        return false, "Soil limit reached"
    end

    local aligned = Vector3.new(
        quantize(worldPosition.X, GameConfig.Plot.SoilGridSize),
        worldPosition.Y,
        quantize(worldPosition.Z, GameConfig.Plot.SoilGridSize)
    )

    local key = cellKey(aligned)
    if soilMap[key] then
        return false, "Tile already exists"
    end

    local tile = createSoilPart(plot, aligned)
    soilMap[key] = {
        Position = aligned,
        Tile = tile,
        Occupied = false,
    }

    return true
end

function FarmingManager.HandlePlantSeed(player, cropName, worldPosition)
    if type(cropName) ~= "string" or typeof(worldPosition) ~= "Vector3" then
        return false, "Invalid payload"
    end

    local cropInfo = GameConfig.Crops[cropName]
    if not cropInfo then
        return false, "Unknown crop"
    end

    local playerData = dependencies.DataManager.GetPlayerData(player)
    if not playerData then
        return false, "Data unavailable"
    end

    if not playerData.UnlockedSeeds[cropName] then
        return false, "Seed locked"
    end

    local soilMap = playerSoil[player.UserId]
    if not soilMap then
        return false, "No soil"
    end

    local aligned = Vector3.new(
        quantize(worldPosition.X, GameConfig.Plot.SoilGridSize),
        worldPosition.Y,
        quantize(worldPosition.Z, GameConfig.Plot.SoilGridSize)
    )

    local key = cellKey(aligned)
    local tileRecord = soilMap[key]
    if not tileRecord then
        return false, "No soil tile"
    end

    if tileRecord.Occupied then
        return false, "Tile occupied"
    end

    local cropId = HttpService:GenerateGUID(false)
    tileRecord.Occupied = true

    activeCrops[cropId] = {
        CropId = cropId,
        CropName = cropName,
        Stage = 0,
        WorldPosition = tileRecord.Position + Vector3.new(0, 0.5, 0),
        OwnerUserId = player.UserId,
        IsMutated = false,
        Harvested = false,
        Model = nil,
    }

    task.spawn(runGrowth, cropId)
    return true
end

function FarmingManager.ReleasePlayer(player)
    playerSoil[player.UserId] = nil
    placementThrottle[player.UserId] = nil

    for cropId, crop in pairs(activeCrops) do
        if crop.OwnerUserId == player.UserId then
            destroyCropVisual(crop)
            activeCrops[cropId] = nil
        end
    end
end

return FarmingManager
