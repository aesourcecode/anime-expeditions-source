local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local GameShopClass = require(ServerScriptService.GameSystems.Gameplay.ServerGameplay.GameClass.GameShopClass)
local Information = require(ReplicatedStorage.Shared.Information)
local LootPlan = require(ReplicatedStorage.Shared.LootPlan)
local TableUtils = require(ReplicatedStorage.Shared.Utils.Table)
local ExpeditionsInfo = Information.Expeditions
local StatAnvils = ExpeditionsInfo.StatAnvils

local TRAIT_PRICES = {
    ["Precision 1"] = 5000,
    ["Precision 2"] = 12500,
    ["Optics"] = 15000,
    ["Bolt"] = 12500,
    ["Limit Breaker"] = 7500,
    ["Investor"] = 5000,
    ["Draconic"] = 15000,
    ["Forsaken"] = 15000,
    ["Primordial"] = 15000,
    ["Unbound"] = 30000
}

local TRAIT_CHANCES = {
    ["Precision 1"] = 15,
    ["Precision 2"] = 13,
    ["Optics"] = 10,
    ["Bolt"] = 15,
    ["Limit Breaker"] = 16,
    ["Investor"] = 10,
    ["Draconic"] = 6,
    ["Forsaken"] = 6,
    ["Primordial"] = 6,
    ["Unbound"] = 3
}

local REPAIR_CHANCES = {
    [0] = 0.25,
    [0.25] = 0.5,
    [0.5] = 0.75,
    [0.75] = 1
}

local CheckpointPlayerShop = {}
CheckpointPlayerShop.__index = CheckpointPlayerShop

export type Class = GameShopClass.Class & typeof(setmetatable({} :: {}, CheckpointPlayerShop))

function CheckpointPlayerShop.new(
    gameClass: typeof(require(
        "@game/ServerScriptService/GameSystems/Gameplay/ServerGameplay/GameClass"
    ).new()),
    player: Player
): Class
    local self = setmetatable(
        GameShopClass.new({
            Player = player,
            DataKey = "CheckpointShop",
            GameClass = gameClass :: {},
            Shops = {},
            Replicates = true,
            DisableReplication = true
        }),
        CheckpointPlayerShop
    ) :: Class
    setmetatable(CheckpointPlayerShop, GameShopClass)

    self.Player = player

    self:SetShop("Payload", {
        Name = "Checkpoint Shop",
        Currency = "Yen",
        Items = {},
        MaxRefreshes = 1
    })

    self.Restocked:Connect(function()
        self:RestockShop()
    end)

    return self
end

function CheckpointPlayerShop.CanPurchaseItem(
    self: Class,
    player: Player,
    shopKey: string,
    itemIndex: number,
    purchaseAmount: number?
): boolean
    if player ~= self.Player then
        return false
    end

    local gamePlayer = self.GameClass:GetGamePlayer(player)
    if not gamePlayer then
        return false
    end

    local shopItem = self:GetShopItemInfo(shopKey, itemIndex)
    if shopItem then
        local extraData = shopItem.Data or {}
        local assetData = TableUtils.Merge(extraData, { Asset = shopItem.Name })
        local assetId = HttpService:JSONEncode(assetData)

        local hotbar = gamePlayer.HotbarClass
        if not hotbar:GetItem(assetId) and hotbar:IsFull() then
            return false
        end
    end

    return GameShopClass.CanPurchaseItem(self, player, shopKey, itemIndex, purchaseAmount)
end

-- Roll only Legendary+ traits. Return's x amount of trait names
function CheckpointPlayerShop.RollTraits(self: Class)
    local traits = {}
    -- local nodeHistory = self.GameClass:GetNodeHistory() local currentCheckpointCount =
    -- ExpeditionsInfo:GetPassedNodeCount(nodeHistory, "Checkpoint") local luck = 1 +
    -- (currentCheckpointCount * 0.05)

    local plan = LootPlan.newSingle()
    for trait, chance in TRAIT_CHANCES do
        plan:AddLoot(trait, chance)
    end

    while #traits < ExpeditionsInfo.ShopTraitCount do
        local rolledTrait = plan:GetRandomLoot()
        if rolledTrait then
            table.insert(traits, rolledTrait)
        end
    end

    return traits
end

function CheckpointPlayerShop.RollRepairHammer(self: Class): number
    local roll = math.random()
    local highest = 0

    for requiredRoll in REPAIR_CHANCES do
        if roll < requiredRoll then
            continue
        end
        highest = math.max(highest, requiredRoll)
    end
    return REPAIR_CHANCES[highest]
end

function CheckpointPlayerShop.UpdateExpeditionStatAnvilPrice(self: Class, itemIndex: number)
    local hasDiscount = self.GameClass.GameUpgrades:HasBonus("Economy1")
    local itemCostMultiplier = 1 + (self.GameClass.ItemCostIncrease or 0) / 100
    local newPrice = math.round(
        StatAnvils:GetPrice(self.GameClass:GetPlayerStatAnvilPurchaseCount(self.Player), hasDiscount)
            * itemCostMultiplier
    )
    if self.Replicates then
        self.Replica:Set({ "Shops", "Payload", "Items", itemIndex, "Price" }, newPrice)
    end
end

function CheckpointPlayerShop.UpdateShopPrices(self: Class)
    local items = self:GetShopItems("Payload")
    for itemIndex, shopItem in items do
        local name = shopItem.Name
        local updateKey = `Update{name}Price`
        if CheckpointPlayerShop[updateKey] then
            CheckpointPlayerShop[updateKey](self, itemIndex)
        end
    end
end

function CheckpointPlayerShop.RestockShop(self: Class)
    local nodeHistory = self.GameClass:GetNodeHistory()
    local currentCheckpointCount = ExpeditionsInfo:GetPassedNodeCount(nodeHistory, "Checkpoint")
    local repairCost = ExpeditionsInfo:GetPayloadRepairCost(currentCheckpointCount)

    local purchaseCount = self.GameClass:GetPlayerStatAnvilPurchaseCount(self.Player)
    local hasDiscount = self.GameClass.GameUpgrades:HasBonus("Economy1")
    local statAnvilPrice = StatAnvils:GetPrice(purchaseCount, hasDiscount)

    local items = {}

    if not self.GameClass.GameModifiers:Get("NoTomes") then
        local traits = self:RollTraits()

        for _, trait in traits do
            local traitInfo = Information.Traits:GetTraitInfo(trait)

            table.insert(items, {
                Name = "ExpeditionTome",
                Data = {
                    Trait = trait,
                    Rarity = traitInfo.Rarity
                },
                Price = TRAIT_PRICES[trait] or 10000,
                Currency = "Yen",
                Stock = 1,
                Restocks = true
            })
        end
    end

    -- Repair (% of max health)

    if not self.GameClass.GameModifiers:Get("NoRepair") then
        local maxHealth = self.GameClass:GetBaseMaxHealth() or self.GameClass:GetDefaultBaseHealth()
        if not maxHealth then
            warn(`no max health for base health`)
            return
        end
        local repairPercentage = self:RollRepairHammer()

        table.insert(items, {
            Name = "ExpeditionRepair",
            Data = {
                Health = math.round(maxHealth * repairPercentage)
            },
            Price = math.round(repairCost * repairPercentage),
            Currency = "Yen",
            Stock = 1,
            Restocks = true
        })
    end

    if not self.GameClass.GameModifiers:Get("NoAnvils") then
        table.insert(items, {
            Name = "ExpeditionStatAnvil",
            Price = statAnvilPrice,
            Currency = "Yen"
            -- Stock = 1, Restocks = true,
        })
    end

    local itemCostMultiplier = 1 + (self.GameClass.ItemCostIncrease or 0) / 100

    for _, item in items do
        item.Price = math.round(item.Price * itemCostMultiplier)
    end

    self:SetShopItems("Payload", items)
    self.Replica:Set({ "PurchaseHistory" }, {})
end

-- Override GameShopClass.IgnoreInventoryLimits to allow purchasing unobtainable items
function CheckpointPlayerShop.IgnoreInventoryLimits(self: Class, shopKey: string, itemIndex: number): boolean
    local shopItem = self:GetShopItemInfo(shopKey, itemIndex)
    local assetInfo = Information:GetAsset(shopItem.Name) or {}
    return assetInfo.Unobtainable == true
end

-- Extend GameShopClass.GiveShopPurchase to hook custom purchase handling (like traits)
function CheckpointPlayerShop.GiveShopPurchase(
    self: Class,
    player: Player,
    shopKey: string,
    itemIndex: number,
    purchaseAmount: number?
)
    if player ~= self.Player then
        return
    end

    local shopItem = self:GetShopItemInfo(shopKey, itemIndex)
    if not shopItem then
        return
    end

    local gamePlayer = self.GameClass:GetGamePlayer(player)
    if not gamePlayer then
        return
    end

    local extraData = shopItem.Data or {}
    local assetData = TableUtils.Merge(extraData, {
        Asset = shopItem.Name
    })
    local itemId, itemData = gamePlayer.HotbarClass:AddItem(assetData, shopItem.Amount)

    if not itemId then
        local gamePlayer = self.GameClass:GetGamePlayer(player)
        gamePlayer.PlayerClass:SendWarning(`Your inventory is full!`)
        return
    end

    if assetData.Asset == "ExpeditionStatAnvil" then
        self.GameClass:IncrementPlayerStatAnvilPurchaseCount(player)
        gamePlayer.PlayerClass:IncrementQuestObjective("PurchaseStatAnvil", purchaseAmount or 1, {})
    end
    self:UpdateShopPrices()
end

return CheckpointPlayerShop
