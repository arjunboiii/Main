local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameConfig = require(ReplicatedStorage.Modules.GameConfig)

local MarketplaceManager = {}

local dependencies = {
    DataManager = nil,
    SendInventory = nil,
    SendStats = nil,
}

function MarketplaceManager.Init(deps)
    for key, value in pairs(deps) do
        dependencies[key] = value
    end
end

function MarketplaceManager.SellCrop(player, cropName, amount)
    if type(cropName) ~= "string" then
        return false, "Invalid crop"
    end

    if type(amount) ~= "number" or amount <= 0 or amount % 1 ~= 0 then
        return false, "Invalid amount"
    end

    local cropInfo = GameConfig.Crops[cropName]
    if not cropInfo then
        return false, "Unknown crop"
    end

    local data = dependencies.DataManager.GetPlayerData(player)
    if not data then
        return false, "Data unavailable"
    end

    local currentQty = data.Inventory[cropName] or 0
    if currentQty < amount then
        return false, "Not enough stock"
    end

    local payout = cropInfo.SalePrice * amount

    dependencies.DataManager.UpdatePlayerData(player, function(playerData)
        playerData.Inventory[cropName] = math.max((playerData.Inventory[cropName] or 0) - amount, 0)
        playerData.Money += payout
    end)

    dependencies.SendInventory(player)
    dependencies.SendStats(player)

    return true, payout
end

return MarketplaceManager
