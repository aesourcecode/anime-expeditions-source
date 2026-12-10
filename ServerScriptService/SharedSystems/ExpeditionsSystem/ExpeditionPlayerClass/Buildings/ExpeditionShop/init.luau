local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local BaseBuilding = require(script.Parent.BaseBuilding)
local Information = require(ReplicatedStorage.Shared.Information)
local Nodes = require(ReplicatedStorage.Nodes)
local ShopClass = require(ServerScriptService.LobbySystems.ShopSystem.ShopHandler.ShopClass)

local ShopInfo = require(script.ShopInfo)

local ExpeditionShop = {}
ExpeditionShop.__index = ExpeditionShop

export type Class = BaseBuilding.Class & {
    Shop: ShopClass.Class
}

function ExpeditionShop.new(player: Player): Class
    local self = setmetatable(BaseBuilding.new(player, script.Name) :: any, ExpeditionShop) :: Class
    setmetatable(ExpeditionShop, BaseBuilding)

    self.Shop = ShopClass.new({
        DataKey = "ExpeditionShop",
        Shops = {},
        Replicates = true,
        DisableReplication = true
    })
    self.Maid:GiveTask(self.Shop)

    self:Initialize()

    return self
end

function ExpeditionShop.Initialize(self: Class)
    self.Shop:SetShop("Shop", {
        Name = "Expedition Shop",
        Currency = "ExpeditionCoin",
        RestockTime = self:GetShopRestockTime()
    })

    ExpeditionShop.Restock(self)
    Nodes.REPLICA_SUBSCRIBE_PLAYER:InvokeSelf(self.Player, self.Shop.Replica)

    -- self.Shop.Replica:Subscribe(self.Player)

    self.Maid:GiveTask(self.Shop.Purchased:Connect(function(player, shopKey, itemIndex, purchaseAmount)
        local stockInfo = self:GetStockInfo(itemIndex)
        if stockInfo and stockInfo.DailyStock then
            self:IncrementDailyPurchaseHistory(stockInfo.Asset, purchaseAmount)
        end
    end))

    -- Disabled for now, going to look into making sure it doesnt fire on join

    -- self.Maid:GiveTask(self.Shop.ResetKeyChanged:Connect(function(newResetKey) local
    -- playerResetKey = self.Shop:GetPlayerResetKey(self.Player, "Shop") if playerResetKey
    -- and playerResetKey ~= 0 and playerResetKey ~= newResetKey then
    -- self.PlayerClass:SendSuccess("Expedition Shop Restocked!") end end))
end

function ExpeditionShop.OnUpgraded(self: Class, newUpgrade: number)
    self.Shop:SetShop("Shop", {
        Name = "Expedition Shop",
        Currency = "ExpeditionCoin",
        RestockTime = self:GetShopRestockTime()
    })
    self:Restock()
end

function ExpeditionShop.GetPriceMultiplier(self: Class)
    local upgrade = self:GetUpgradeLevel()
    return upgrade >= 3 and 0.85 or upgrade >= 2 and 0.9 or 1 -- 15%, 10%, 0%
end

function ExpeditionShop.GetShopRestockTime(self: Class)
    local upgrade = self:GetUpgradeLevel()
    return upgrade >= 3 and 86400 or upgrade >= 2 and 172800 or 259200 -- 1 day, 2 day, 3 day
end

function ExpeditionShop.GetStockChances(self: Class)
    local upgrade = self:GetUpgradeLevel()
    local seed = self:GetDailyResetKey()
    local shop = ShopInfo.ExpeditionShop1

    local chances = {}
    local mapping = {}

    for _, item in shop.Items do
        local minUpgrade = item.MinUpgrade or 0

        if upgrade >= minUpgrade then
            local shopItem = table.clone(item)

            if shopItem.IsRandomEquipment then
                shopItem.Asset = Information.Equipment:GetRandomEquipmentName(seed)
                -- shopItem.Data = { Quality =
                -- Information.Equipment:GetQualityForRarity(shopItem.Rarity or
                -- Information.Equipment:GetRandomRarity(), seed), }
            end

            local existingIndex = mapping[item.Asset]
            if existingIndex then
                if minUpgrade > (shop.Items[existingIndex].MinUpgrade or 0) then
                    chances[existingIndex] = shopItem
                end
            else
                table.insert(chances, shopItem)
                mapping[item.Asset] = #chances
            end
        end
    end

    -- Adjust shop prices based on building upgrade
    local priceMultiplier = self:GetPriceMultiplier()
    for _, chanceInfo in chances do
        chanceInfo.Price = math.round(chanceInfo.Price * priceMultiplier)
    end

    return chances
end

function ExpeditionShop.GetStockInfo(self: Class, itemIndex: number)
    local stockChances = self:GetStockChances()
    return stockChances[itemIndex]
end

function ExpeditionShop.GetDailyResetKey(self: Class): number
    local now = os.time()
    local interval = 24 * 60 * 60
    return math.floor(now / interval)
end

function ExpeditionShop.GetPlayerDailyResetKey(self: Class): number
    local expeditionData = self.PlayerClass:GetExpeditionData()
    local playerResetKey = expeditionData.ResetKey
    return playerResetKey
end

function ExpeditionShop.GetDailyPurchaseHistory(self: Class, itemName: string): number
    local expeditionData = self.PlayerClass:GetExpeditionData()
    local playerResetKey = expeditionData.ResetKey
    local currentResetKey = self:GetDailyResetKey()

    if playerResetKey == currentResetKey then
        local purchaseHistory = expeditionData.PurchaseHistory
        return purchaseHistory[itemName] or 0
    end
    return 0
end

function ExpeditionShop.IncrementDailyPurchaseHistory(self: Class, itemName: string, amount: number)
    local playerResetKey = self:GetPlayerDailyResetKey()
    local currentResetKey = self:GetDailyResetKey()

    if playerResetKey ~= currentResetKey then
        self.PlayerClass.Replica:Set({ "ExpeditionData", "ResetKey" }, currentResetKey)
        self.PlayerClass.Replica:Set({ "ExpeditionData", "PurchaseHistory" }, {})
    end

    local dailyPurchaseHistory = self:GetDailyPurchaseHistory(itemName)
    self.PlayerClass.Replica:Set({ "ExpeditionData", "PurchaseHistory", itemName }, dailyPurchaseHistory + amount)
end

function ExpeditionShop.Restock(self: Class)
    local resetKey = self.Shop:GetCurrentResetKey("Shop")
    local chances = self:GetStockChances()
    local random = Random.new(resetKey)
    local items = {}

    for index, stockInfo in chances do
        local chance = stockInfo.Chance or 1
        local isStocked = random:NextNumber() <= chance
        local stock = if isStocked then stockInfo.Stock else 0

        if stockInfo.DailyStock then
            local dailyPurchaseHistory = self:GetDailyPurchaseHistory(stockInfo.Asset)
            stock = math.min(stock, stockInfo.DailyStock - dailyPurchaseHistory)
        end

        items[index] = {
            Name = stockInfo.Asset,
            Data = stockInfo.Data,
            Amount = stockInfo.Amount,
            Price = stockInfo.Price,
            Stock = stock,
            Restocks = true,
            Currency = stockInfo.Currency
        }
    end

    self.Shop:SetShopItems("Shop", items)
    self.Shop.Restocked:Fire()
end

return ExpeditionShop
