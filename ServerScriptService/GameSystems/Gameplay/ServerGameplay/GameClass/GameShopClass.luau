local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")

local PlayerClasses = require(ServerStorage.Modules.PlayerClasses)
local ReplicaUtils = require(ReplicatedStorage.Shared.ReplicaUtils)
local ShopClass = require(ServerScriptService.LobbySystems.ShopSystem.ShopHandler.ShopClass)
local TableUtils = require(ReplicatedStorage.Shared.Utils.Table)

local DefaultProperties = {
    DisableReplication = true
}

local GameShopClass = {}
GameShopClass.__index = GameShopClass

export type Class =
    ShopClass.Class
    & typeof(setmetatable(
        {} :: {
            GameClass: any
        },
        GameShopClass
    ))

export type Properties = ShopClass.Properties & {
    GameClass: any,
    Player: Player?
}

function GameShopClass.new(props: Properties): Class
    local props: Properties = TableUtils.Merge(DefaultProperties, props)
    local self = setmetatable(ShopClass.new(props), GameShopClass) :: Class
    setmetatable(GameShopClass, ShopClass)

    self.GameClass = props.GameClass
    self.Player = props.Player
    self.Replica:SetValues({}, {
        PurchaseHistory = {},
        Refreshes = {}
    })
    self:Replicate()

    return self :: Class
end

-- Override ShopClass.Replicate to replicate to game players only
function GameShopClass.Replicate(self: Class)
    if self.Player then
        self.Replica:Subscribe(self.Player)
    else
        self.Replica:SetParent(self.GameClass.Replica)
    end
end

-- Extend ShopClass.PurchaseItem to support Yen currency
function GameShopClass.TryRemoveCurrency(
    self: Class,
    player: Player,
    shopKey: string,
    itemIndex: number,
    currency: string,
    amount: number
): boolean
    local gamePlayer = self.GameClass:GetGamePlayer(player)
    if not gamePlayer then
        return false
    end

    if currency == "Yen" then
        if not gamePlayer:HasSufficientYen(amount) then
            return
        end
        gamePlayer:RemoveYen(amount)
        return true
    end

    return ShopClass.TryRemoveCurrency(self, player, shopKey, itemIndex, currency, amount)
end

-- // Purchase History

-- Override ShopClass.GetItemPurchaseKey to index shop purchases by index Certain items,
-- like ExpeditionTomes with different traits, would be indexed under the same key
-- otherwise.
function GameShopClass.GetItemPurchaseKey(self: Class, shopKey: string, itemIndex: number): string
    return tostring(itemIndex)
end

-- Override ShopClass.GetPurchaseHistory to redirect purchase history to shop replica
function GameShopClass.GetPurchaseHistory(self: Class, player: Player, shopKey: string): { [string]: number }?
    return ReplicaUtils:Get(self.Replica, { "PurchaseHistory", player, shopKey }) or {}
end

-- Override ShopClass.IncrementItemPurchaseHistory to redirect purchase history to shop
-- replica
function GameShopClass.IncrementItemPurchaseHistory(
    self: Class,
    player: Player,
    shopKey: string,
    itemIndex: number,
    amount: number
)
    local itemPurchaseHistory = self:GetItemPurchaseHistory(player, shopKey, itemIndex)
    local itemPurchaseKey = self:GetItemPurchaseKey(shopKey, itemIndex)
    ReplicaUtils:ReconcileSet(
        self.Replica,
        { "PurchaseHistory", player, shopKey, itemPurchaseKey },
        itemPurchaseHistory + amount
    )
end

-- Override ShopClass.ResetPurchaseHistory to redirect purchase history to shop replica
function GameShopClass.ResetPurchaseHistory(self: Class, player: Player, shopKey: string)
    local shopInfo = self.Shops[shopKey]

    for itemIndex, shopItemInfo in shopInfo.Items do
        if not shopItemInfo.Restocks then
            continue
        end

        local itemPurchaseKey = self:GetItemPurchaseKey(shopKey, itemIndex)
        ReplicaUtils:ReconcileSet(self.Replica, { "PurchaseHistory", player, shopKey, itemPurchaseKey }, nil)
    end
end

-- // Restocking
function GameShopClass.Restock(self: Class, shopKey: string)
    local purchaseHistory = self.Replica.Data.PurchaseHistory or {}

    for player, playerPurchaseHistory in purchaseHistory do
        for shopKey, shopPurchaseHistory in playerPurchaseHistory do
            self:ResetPurchaseHistory(player, shopKey)
        end
    end

    ShopClass.Restock(self, shopKey)
end

function GameShopClass.GetMaxRefreshes(self: Class, shopKey: string): number
    local shopInfo = self:GetShopInfo(shopKey)
    return shopInfo and shopInfo.MaxRefreshes or 0
end

function GameShopClass.GetRefreshesUsed(self: Class, shopKey: string): number
    return self.Replica.Data.Refreshes[shopKey] or 0
end

function GameShopClass.CanRefresh(self: Class, shopKey: string): boolean
    return self:GetRefreshesUsed(shopKey) < self:GetMaxRefreshes(shopKey)
end

function GameShopClass.ResetRefreshes(self: Class, shopKey: string)
    self.Replica:Set({ "Refreshes", shopKey }, 0)
end

-- // Player Requests
function GameShopClass.Request_Refresh(self: Class, player: Player, shopKey: string)
    local playerClass = PlayerClasses[player]
    assert(playerClass, `Player class not found for {player.Name}`)

    if not self:CanRefresh(shopKey) then
        playerClass:SendWarning("No refreshes remaining!")
        return
    end

    self.Replica:Set({ "Refreshes", shopKey }, self:GetRefreshesUsed(shopKey) + 1)
    self:Restock(shopKey)

    local shopInfo = self:GetShopInfo(shopKey)
    self.GameClass:SendSuccess(`{shopInfo.Name} Restocked!`)
end

return GameShopClass
