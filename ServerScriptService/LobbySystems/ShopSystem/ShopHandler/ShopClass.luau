local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Information = require(ReplicatedStorage.Shared.Information)
local Maid = require("@packages/Maid")
local Nodes = require(ReplicatedStorage.Nodes)
local PlayerClasses = require(ServerStorage.Modules.PlayerClasses)
local ReplicaService = require("@game/ServerStorage/Modules/ReplicaServerBindings")
local Signal = require("@packages/Signal")
local Utils = require(ReplicatedStorage.Shared.Utils)
local replicaToken = ReplicaService.Token(`ShopData`)
local Types = require(ReplicatedStorage.Shared.Types)
local activeShops = {} :: { [string]: Class }

export type ShopItem = {
    Name: string,
    Data: { any },
    Amount: number?,
    Price: number,
    Stock: number?,
    Restocks: boolean?,
    Currency: string?,
    Discount: number?,
    Category: number?
}
export type Shop = {
    Name: string?,
    Update: number?,
    Items: { ShopItem },
    Categories: { string }?,
    Currency: string?,
    RestockTime: number?,
    Index: number?,
    MaxRefreshes: number?
}
export type Shops = {
    [string]: Shop
}
export type PurchaseHistory = {}
export type ResetKeys = {}

local Shop = {}
Shop.__index = Shop

export type Class = typeof(setmetatable(
    {} :: {
        Replica: ReplicaService.Replica,
        Shops: Shops,
        Replicates: boolean?,
        DisableReplication: boolean?,

        RequestNode: Nodes.NodePoint,
        Restocked: Signal.Signal<string>,
        ResetKeyChanged: Signal.Signal<number>,
        Purchased: Signal.Signal<Player, string, number, number>,
        Maid: Maid.Class
    },
    Shop
))

export type Properties = {
    DataKey: string,
    Shops: Shops,
    Replicates: boolean?,
    DisableReplication: boolean?
}

function Shop.new(props: Properties): Class
    local replica = ReplicaService.New({
        Token = replicaToken,
        Data = {
            DataKey = props.DataKey,
            ResetKeys = {}
        }
    })
    local self = setmetatable({
        Replica = replica,
        Shops = props.Shops or {},
        Replicates = props.Replicates,
        DisableReplication = props.DisableReplication,

        RequestNode = Nodes[`SHOP_NODE_{replica.Id}`],
        Restocked = Signal.new(),
        ResetKeyChanged = Signal.new(),
        Purchased = Signal.new(),
        Maid = Maid.new()
    }, Shop) :: Class

    if props.Replicates then
        self.Replica:Set({ "Shops" }, self.Shops)
    end

    -- Update and replicate restock keys
    self.Maid:GiveTask(task.spawn(function()
        while true do
            for shopKey, shopInfo in self.Shops do
                local restockTime = shopInfo.RestockTime
                if not restockTime then
                    continue
                end

                local currentResetKey = self:GetCurrentResetKey(shopKey)
                local newResetKey = math.floor(os.time() / restockTime)

                if currentResetKey ~= newResetKey then
                    self.Replica:Set({ "ResetKeys", shopKey }, newResetKey)
                    self.ResetKeyChanged:Fire(newResetKey)
                    self:Restock(shopKey)
                end
            end
            task.wait(0.5)
        end
    end))

    self.Replica.OnServerEvent:Connect(function(...)
        self:HandlePlayerRequest(...)
    end)

    -- Add Node Request for RemoteFunction-like request behavior, instead of only client
    -- events
    self.Maid:GiveTask(self.RequestNode:HandleRequest(function(...)
        return self:HandlePlayerRequest(...)
    end))

    self.Maid:GiveTask(self.Restocked)
    self.Maid:GiveTask(self.ResetKeyChanged)
    self.Maid:GiveTask(self.RequestNode)

    if not self.DisableReplication then
        -- self.Replica:Replicate()
        self:Replicate()
    end

    activeShops[props.DataKey] = self

    self.Maid:GiveTask(function()
        activeShops[props.DataKey] = nil
    end)

    Nodes.SHOP_ADDED:FireSelf(props.DataKey, self)

    return self
end

function Shop.GetDataKey(self: Class): string
    return self.Replica.Data.DataKey
end

function Shop.GetCurrentResetKeys(self: Class): { [string]: number }
    return self.Replica.Data.ResetKeys
end

function Shop.GetCurrentResetKey(self: Class, shopKey: string): number
    return self.Replica.Data.ResetKeys[shopKey]
end

function Shop.GetShopInfo(self: Class, shopKey: string): Shop?
    local shopInfo = self.Shops[shopKey]
    return shopInfo
end

function Shop.GetShopRestockTime(self: Class, shopKey: string): any
    local shopInfo = self.Shops[shopKey]
    if shopInfo then
        return shopInfo.RestockTime
    end
end

function Shop.IsDevShop(self: Class, shopKey: string): boolean
    local keys = {
        "GoldShop3",
        "GoldShop4",
        "GoldShop5",
        "GoldShop6"
    }
    if table.find(keys, shopKey) then
        return true
    end
    return false
end

function Shop.IgnoreInventoryLimits(self: Class, shopKey: string, itemIndex: number): boolean
    if self:IsDevShop(shopKey) then
        return true
    end
    return false
end

function Shop.GetShopItemInfo(self: Class, shopKey: string, itemIndex: number): ShopItem?
    local shopInfo = self.Shops[shopKey] or {}
    local items = shopInfo.Items or {}
    return items[itemIndex]
end

function Shop.GetShopItems(self: Class, shopKey: string): { ShopItem }
    local shopInfo = self.Shops[shopKey] or {}
    return shopInfo.Items
end

function Shop.SetShop(self: Class, shopKey: string, shopInfo: any)
    self.Shops[shopKey] = shopInfo

    if self.Replicates then
        self.Replica:Set({ "Shops", shopKey }, shopInfo)
    end
end

function Shop.SetShopItems(self: Class, shopKey: string, shopItems: { ShopItem })
    local shopInfo = self.Shops[shopKey]
    if not shopInfo then
        return
    end

    shopInfo.Items = shopItems

    if self.Replicates then
        self.Replica:Set({ "Shops", shopKey, "Items" }, shopItems)
    end
end

function Shop.SetShopRestockTime(self: Class, shopKey: string, restockTime: number?): any
    local shopInfo = self.Shops[shopKey]
    if not shopInfo then
        return
    end

    shopInfo.RestockTime = restockTime

    if self.Replicates then
        self.Replica:Set({ "Shops", shopKey, "RestockTime" }, restockTime)
    end
end

function Shop.SetShopItemDiscount(self: Class, shopKey: string, itemIndex: number, discount: number?): () -> ()
    local shopItemInfo = self:GetShopItemInfo(shopKey, itemIndex)
    if not shopItemInfo then
        return
    end

    shopItemInfo.Discount = discount

    if self.Replicates then
        self.Replica:Set({ "Shops", shopKey, "Items", itemIndex, "Discount" }, discount)
    end

    return function()
        self:SetShopItemDiscount(shopKey, itemIndex, nil)
    end
end

function Shop.SetShopItemDiscountMultiplier(self: Class, shopKey: string, itemIndex: number, multiplier: number)
    local shopItemInfo = self:GetShopItemInfo(shopKey, itemIndex)
    if not shopItemInfo then
        return
    end

    return self:SetShopItemDiscount(shopKey, itemIndex, math.round(shopItemInfo.Price * multiplier))
end

function Shop.GetPlayerResetKey(self: Class, player: Player, shopKey: string): number
    local playerClass = PlayerClasses[player]
    assert(playerClass, `Player class not found for player {player.Name}`)

    local dataKey = self:GetDataKey()
    return playerClass:Get({ "ShopData", "ResetKeys", dataKey, shopKey }) or 0
end

function Shop.SetPlayerResetKey(self: Class, player: Player, shopKey: string, resetKey: number)
    local playerClass = PlayerClasses[player]
    assert(playerClass, `Player class not found for player {player.Name}`)

    local playerReplica = playerClass.Replica
    local playerResetKeys = playerReplica.Data.ShopData.ResetKeys
    local dataKey = self:GetDataKey()

    if not playerResetKeys[dataKey] then
        playerReplica:Set({ "ShopData", "ResetKeys", dataKey }, {})
    end
    playerReplica:Set({ "ShopData", "ResetKeys", dataKey, shopKey }, resetKey)
end

-- Returns the data key to save the passed shop item's purchase history as
function Shop.GetItemPurchaseKey(self: Class, shopKey: string, itemIndex: number): string
    local shopItemInfo = self:GetShopItemInfo(shopKey, itemIndex)
    return shopItemInfo.Name
end

function Shop.GetPurchaseHistory(self: Class, player: Player, shopKey: string): { [string]: number }?
    local playerClass = PlayerClasses[player]
    assert(playerClass, `Player class not found for player {player.Name}`)

    local dataKey = self:GetDataKey()
    return playerClass:Get({ "ShopData", "PurchaseHistory", dataKey, shopKey }) or {}
end

function Shop.GetItemPurchaseHistory(self: Class, player: Player, shopKey: string, itemIndex: number): number
    local playerClass = PlayerClasses[player]
    assert(playerClass, `Player class not found for player {player.Name}`)

    local shopPurchaseHistory = self:GetPurchaseHistory(player, shopKey)
    local itemPurchaseKey = self:GetItemPurchaseKey(shopKey, itemIndex)
    local itemPurchaseHistory = shopPurchaseHistory[itemPurchaseKey] or 0
    return itemPurchaseHistory
end

function Shop.IncrementItemPurchaseHistory(
    self: Class,
    player: Player,
    shopKey: string,
    itemIndex: number,
    amount: number
)
    local playerClass = PlayerClasses[player]
    assert(playerClass, `Player class not found for player {player.Name}`)

    local dataKey = self:GetDataKey()
    local itemPurchaseHistory = self:GetItemPurchaseHistory(player, shopKey, itemIndex)
    local itemPurchaseKey = self:GetItemPurchaseKey(shopKey, itemIndex)
    playerClass:ReconcileSet(
        { "ShopData", "PurchaseHistory", dataKey, shopKey, itemPurchaseKey },
        itemPurchaseHistory + amount
    )
end

function Shop.ResetPurchaseHistory(self: Class, player: Player, shopKey: string)
    local playerClass = PlayerClasses[player]
    assert(playerClass, `Player class not found for player {player.Name}`)

    local dataKey = self:GetDataKey()
    local shopInfo = self.Shops[shopKey]

    for itemIndex, shopItemInfo in shopInfo.Items do
        if not shopItemInfo.Restocks then
            continue
        end
        playerClass:ReconcileSet({ "ShopData", "PurchaseHistory", dataKey, shopKey, shopItemInfo.Name }, nil)
    end
    playerClass:ReconcileSet({ "ShopData", "ResetKeys", dataKey, shopKey }, self:GetCurrentResetKey(shopKey))
end

function Shop.IsItemStocked(
    self: Class,
    player: Player,
    shopKey: string,
    itemIndex: number,
    purchaseAmount: number?
): boolean
    local shopInfo = self.Shops[shopKey]
    assert(shopInfo, `Player {player} sent an invalid shopKey {shopKey}`)

    local shopItemInfo = self:GetShopItemInfo(shopKey, itemIndex)
    assert(shopItemInfo, `Player {player} sent an invalid itemIndex {itemIndex}`)

    local purchaseAmount = purchaseAmount or 1
    assert(
        Utils:VerifyNumber(purchaseAmount, 1, 100_000, true),
        `Player {player} sent an invalid purchaseAmount {purchaseAmount}`
    )

    local stock = shopItemInfo.Stock
    if stock then
        -- Handle shop restocks
        if shopInfo.RestockTime and shopItemInfo.Restocks then
            local playerResetKey = self:GetPlayerResetKey(player, shopKey)
            local currentResetKey = self:GetCurrentResetKey(shopKey)

            if playerResetKey ~= currentResetKey then
                self:ResetPurchaseHistory(player, shopKey)
            end
        end

        local itemPurchaseHistory = self:GetItemPurchaseHistory(player, shopKey, itemIndex)
        return itemPurchaseHistory + purchaseAmount <= stock
    end
    return true
end

function Shop.TryRemoveCurrency(
    self: Class,
    player: Player,
    shopKey: string,
    itemIndex: number,
    currency: string,
    amount: number,
    source: Types.RewardSource
): boolean
    local playerClass = PlayerClasses[player]
    return playerClass:TryRemoveItem(currency, amount, source)
end

function Shop.GiveShopPurchase(
    self: Class,
    player: Player,
    shopKey: string,
    itemIndex: number,
    purchaseAmount: number?,
    source: Types.RewardSource
)
    local playerClass = PlayerClasses[player]
    local shopItemInfo = self:GetShopItemInfo(shopKey, itemIndex)

    local assetName = shopItemInfo.Name
    local amountPerPurchase = shopItemInfo.Amount or 1
    local assetAmount = purchaseAmount * amountPerPurchase

    return playerClass:AddReward(assetName, assetAmount, shopItemInfo.Data, {
        Source = source
    })
end

function Shop.CanPurchaseItem(
    self: Class,
    player: Player,
    shopKey: string,
    itemIndex: number,
    purchaseAmount: number?
): (boolean, string?)
    local shopItemInfo = self:GetShopItemInfo(shopKey, itemIndex)
    local assetName = shopItemInfo.Name
    local amountPerPurchase = shopItemInfo.Amount or 1
    local assetAmount = (purchaseAmount or 1) * amountPerPurchase
    local playerClass = PlayerClasses[player]
    local ignoreLimits = self:IgnoreInventoryLimits(shopKey, itemIndex)

    -- Currency shops must respect inventory caps even for Unit/Skin (CanBypassLimit).
    if not playerClass:CanReceiveAsset(assetName, assetAmount, ignoreLimits, not ignoreLimits) then
        return false, "Unable to exceed inventory limit!"
    end
    return true
end

function Shop.PurchaseItem(
    self: Class,
    player: Player,
    shopKey: string,
    itemIndex: number,
    purchaseAmount: number?
): boolean
    local shopInfo = self:GetShopInfo(shopKey)
    local shopItemInfo = self:GetShopItemInfo(shopKey, itemIndex)
    assert(shopItemInfo, `Player {player} sent an invalid itemIndex {itemIndex}`)

    local purchaseAmount = purchaseAmount or 1
    assert(
        Utils:VerifyNumber(purchaseAmount, 1, 100_000, true),
        `Player {player} sent an invalid purchaseAmount {purchaseAmount}`
    )
    assert(
        self:IsItemStocked(player, shopKey, itemIndex, purchaseAmount),
        `Player {player} attempted to buy an out-of-stock item {shopKey} {itemIndex}!`
    )

    -- Inventory Limit
    local assetName = shopItemInfo.Name
    local amountPerPurchase = shopItemInfo.Amount or 1
    local assetAmount = purchaseAmount * amountPerPurchase
    local playerClass = PlayerClasses[player]

    local canPurchase, reason = self:CanPurchaseItem(player, shopKey, itemIndex, purchaseAmount)
    if not canPurchase then
        playerClass:SendWarning(reason or "Unable to exceed inventory limit!")
        return false
    end

    -- Handle Purchase
    local currency = shopItemInfo.Currency or shopInfo.Currency
    local stock = shopItemInfo.Stock

    local price = shopItemInfo.Price
    if shopItemInfo.Discount then
        price = math.max(price - shopItemInfo.Discount, 0)
    end

    local source: Types.RewardSource = {
        SourceType = self:IsDevShop() and "Command" or Enum.AnalyticsEconomyTransactionType.Shop,
        SourceSku = `{shopInfo.Name}`
    }

    if not self:TryRemoveCurrency(player, shopKey, itemIndex, currency, price * purchaseAmount, source) then
        playerClass:SendWarning(`You don't have enough for that!`)
        return false
    end

    local assetIds, dataEntries = self:GiveShopPurchase(player, shopKey, itemIndex, purchaseAmount, source)
    local displayName = Information:GetAssetDisplayName(assetName)
    playerClass:SendSuccess(`Bought {assetAmount}x {displayName}!`)
    playerClass:IncrementQuestObjective("ShopPurchase", purchaseAmount, {
        DataKey = self:GetDataKey(),
        ShopKey = shopKey
    })

    if stock then
        self:IncrementItemPurchaseHistory(player, shopKey, itemIndex, purchaseAmount)
    end

    self.Purchased:Fire(player, shopKey, itemIndex, purchaseAmount)
    return true, assetIds, dataEntries
end

function Shop.Restock(self: Class, shopKey: string)
    self.Restocked:Fire(shopKey)
end

-- TODO For now, if ANY of the shops has a future update, the entire shop will be hidden
-- to non-trusted players
function Shop.Replicate(self: Class)
    local latestUpdate = 0

    for _, shopInfo in self.Shops do
        local update = shopInfo.Update or Information.Update
        latestUpdate = math.max(latestUpdate, update)
    end

    -- if latestUpdate > Information.Update then
    -- self.Maid:GiveTask(Nodes.BIND_TO_PLAYER_CLASSES:InvokeSelf(function(player: Player,
    -- playerClass: PlayerClasses.Class) if playerClass:IsTrusted() then
    -- self.Replica:Subscribe(player) end end)) else
    self.Replica:Replicate()
    -- end
end

-- Player Requests
function Shop.HandlePlayerRequest(self: Class, player: Player, requestName: string, ...): any
    assert(typeof(requestName) == "string", `invalid requestName {requestName}`)

    local index = `Request_{requestName}`
    if not self[index] then
        warn(`Unknown request {requestName}`)
        return
    end
    return self[index](self, player, ...)
end

function Shop.Request_PurchaseItem(
    self: Class,
    player: Player,
    shopKey: string,
    itemIndex: number,
    purchaseAmount: number?,
    ...
)
    return self:PurchaseItem(player, shopKey, itemIndex, purchaseAmount, ...)
end

function Shop.Destroy(self: Class)
    self.Maid:Destroy()
    self.Replica:Destroy()
    setmetatable(self, nil)
    table.clear(self)
end

Nodes.SHOP_GET:IgnoreClient()
Nodes.SHOP_GET:Connect(function(shopCategory: string)
    return activeShops[shopCategory]
end)

Nodes.SHOP_GET_ALL:IgnoreClient()
Nodes.SHOP_GET_ALL:Connect(function(shopCategory: string)
    return activeShops
end)

Nodes.WAIT_FOR_SHOP:IgnoreClient()
Nodes.WAIT_FOR_SHOP:Connect(function(dataKey: string)
    if not activeShops[dataKey] then
        repeat
            Nodes.SHOP_ADDED:GetSignal():Wait()
        until activeShops[dataKey]
    end
    return activeShops[dataKey]
end)

return Shop
