local GameConfig = {}

GameConfig.MaxPlayersPerServer = 30

GameConfig.DefaultPlayerData = {
    Money = 100,
    FarmingLevel = 1,
    FarmingXP = 0,
    Inventory = {},
    UnlockedSeeds = {
        Carrot = true,
    },
}

GameConfig.Crops = {
    Carrot = {
        SeedCost = 5,
        SalePrice = 12,
        XP = 8,
        GrowthStages = 3,
        StageDurations = { 25, 35, 45 },
        UnlockLevel = 1,
    },
    Potato = {
        SeedCost = 12,
        SalePrice = 24,
        XP = 15,
        GrowthStages = 3,
        StageDurations = { 35, 45, 60 },
        UnlockLevel = 3,
    },
    Blueberry = {
        SeedCost = 18,
        SalePrice = 38,
        XP = 25,
        GrowthStages = 4,
        StageDurations = { 30, 40, 55, 70 },
        UnlockLevel = 6,
    },
}

GameConfig.Leveling = {
    BaseXP = 100,
    GrowthFactor = 1.25,
    MaxLevel = 100,
}

GameConfig.Weather = {
    CycleSeconds = 180,
    Types = {
        Sunny = {
            Weight = 60,
            GrowthMultiplier = 1.0,
            MutationChance = 0.0,
        },
        Rain = {
            Weight = 30,
            GrowthMultiplier = 0.75,
            MutationChance = 0.01,
        },
        Storm = {
            Weight = 10,
            GrowthMultiplier = 0.9,
            MutationChance = 0.08,
        },
    },
}

GameConfig.Plot = {
    AssignSpawnOffset = Vector3.new(0, 4, 0),
    BuildRadiusPadding = 2,
    SoilGridSize = 6,
    SoilPlacementCooldown = 0.2,
    MaxSoilTilesPerPlot = 200,
}

GameConfig.DonationEvent = {
    Goal = 150,
    RareMerchantDuration = 240,
}

GameConfig.DataStore = {
    Name = "HavenHollow_PlayerData_v1",
    SaveRetries = 3,
}

return GameConfig
