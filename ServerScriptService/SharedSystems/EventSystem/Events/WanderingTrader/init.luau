local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")

local EventClass = require("../EventClass")
local Information = require(ReplicatedStorage.Shared.Information)
local NPCClass = require(ServerScriptService.SharedSystems.NPCSystem.NPCClass)
local Nodes = require(ReplicatedStorage.Nodes)
local PlayerClasses = require(ServerStorage.Modules.PlayerClasses)
local ShopClass = require(ServerScriptService.LobbySystems.ShopSystem.ShopHandler.ShopClass)
local Stock = require(script.Stock)
local Tuning = require(ReplicatedStorage.Shared.Information.Events.WanderingTrader.Tuning)
local Types = require(ReplicatedStorage.Shared.Types)
local Utils = require(ReplicatedStorage.Shared.Utils)

const NPC_UNIT = "Senku"
const SHOP_DATA_KEY = "WanderingTrader"
const SECTIONS = { Units = true, Items = true, Resources = true, Cosmetics = true }
const MAX_PURCHASE_AMOUNT = 1000

local WanderingTrader = {}
WanderingTrader.__index = WanderingTrader

type ShopItem = ShopClass.ShopItem & { Chance: number }

export type WanderingTrader = typeof(setmetatable(
    {} :: {
        NPC: NPCClass.Class?,
        Pool: { ShopItem },
        MaxItems: number,
        SpawnInterval: number,
        DespawnInterval: number
    },
    WanderingTrader
))
export type Class = WanderingTrader & EventClass.Class

function WanderingTrader.new(eventName: string): Class
    local self = setmetatable(EventClass.new(eventName) :: any, WanderingTrader) :: Class
    setmetatable(WanderingTrader, EventClass)

    return self
end

function WanderingTrader.OnStart(self: Class)
    EventClass.OnStart(self)

    self.ActiveMaid:GiveTask(Nodes.BIND_TO_PLAYER_CLASSES:InvokeSelf(function(
        player: Player,
        playerClass: PlayerClasses.Class
    )
        self:ClearOldQuestData(playerClass)
    end))

    self.ActiveMaid:GiveTask(task.spawn(function()
        while true do
            self:CheckSpawnability()
            task.wait(2)
        end
    end))
end

-- The old buy-5/10/15 quests were removed in 5.0; drop their leftover quest data.
function WanderingTrader.ClearOldQuestData(self: Class, playerClass: PlayerClasses.Class)
    if playerClass:Get({ "QuestData", "WanderingTrader" }) ~= nil then
        playerClass:Set({ "QuestData", "WanderingTrader" }, nil)
    end
end

-- Seed for the NPC's spawn point; the same on every server for one rotation.
function WanderingTrader.GetCycleSeed(self: Class): number
    local rotation = Tuning.GetRotation(os.time())
    return 67 * rotation
end

-- // Shop

-- The trader has no shared ShopClass shop: every player has their own stock, saved in
-- EventData.
function WanderingTrader.SetupEventShop(self: Class) end

local function isValidAsset(name: string): boolean
    local assetInfo = Information.Assets[name]
    return assetInfo ~= nil and (tonumber(assetInfo.Update) or 0) <= Information.Update
end

local function getGrantedUnit(unit: string): string
    return Information.Evolutions:GetFirstEvolvedUnit(unit) or unit
end

-- Rolls and saves the player's shop the first time they open it in a rotation. A sheet
-- change mid-week doesn't reshuffle a shop the player has already seen.
function WanderingTrader.EnsurePlayerStock(self: Class, player: Player): {}
    local playerClass = PlayerClasses[player]
    assert(playerClass, `PlayerClass not found for {player.Name}`)

    local rotation, rotationStart = Tuning.GetRotation(os.time())
    local data = self:GetPlayerEventData(player) or {}
    if data.Rotation == rotation and data.Stock then
        return data
    end

    local shop, hasSecret = Stock.Roll({
        Tuning = Tuning,
        UserId = player.UserId,
        Rotation = rotation,
        RotationStart = rotationStart,
        SecretMiss = data.SecretMiss or 0,
        IsValidAsset = isValidAsset,
        GetGrantedUnit = getGrantedUnit
    })
    self:SetPlayerEventData(player, { "Rotation" }, rotation)
    self:SetPlayerEventData(player, { "Stock" }, shop)
    self:SetPlayerEventData(player, { "SecretMiss" }, if hasSecret then 0 else (data.SecretMiss or 0) + 1)
    playerClass:ReconcileSet({ "ShopData", "PurchaseHistory", SHOP_DATA_KEY }, {})
    return self:GetPlayerEventData(player)
end

function WanderingTrader.Request_OpenShop(self: Class, player: Player): boolean
    local playerClass = PlayerClasses[player]
    if not playerClass then
        return false
    end
    if not Tuning.IsOpen(os.time()) then
        playerClass:SendWarning("The Wandering Trader has moved on. Come back next week!")
        return false
    end
    self:EnsurePlayerStock(player)
    return true
end

-- Grants shards; each completed set grants the unit (never shiny) and is subtracted.
function WanderingTrader.GrantShards(
    self: Class,
    player: Player,
    entry: Stock.Entry,
    amount: number,
    source: Types.RewardSource
): { Types.RewardEntry }
    local playerClass = PlayerClasses[player]
    local unit = entry.Unit :: string
    local needed = math.max(entry.ShardsNeeded or 1, 1)
    local shards = (self:GetPlayerEventData(player, { "Shards", unit }) or 0) + amount
    local completed = {}
    while shards >= needed do
        playerClass:AddReward(entry.Name, 1, { Shiny = false }, {
            Source = source,
            ShinyDisabled = true
        })
        shards -= needed
        table.insert(completed, { Asset = entry.Name, Amount = 1, Data = { Shiny = false } })
    end
    self:SetPlayerEventData(player, { "Shards", unit }, if shards > 0 then shards else nil)
    return completed
end

-- The client sends only a section, slot and amount; price and stock come from the
-- player's saved shop.
function WanderingTrader.Request_PurchaseItem(
    self: Class,
    player: Player,
    shopKey: unknown,
    itemIndex: unknown,
    purchaseAmount: unknown
)
    local playerClass = PlayerClasses[player]
    if not playerClass then
        return false
    end
    if typeof(shopKey) ~= "string" or not SECTIONS[shopKey] then
        return false
    end
    if typeof(itemIndex) ~= "number" or not Utils:VerifyNumber(itemIndex, 1, 100, true) then
        return false
    end
    local amount = purchaseAmount or 1
    if typeof(amount) ~= "number" or not Utils:VerifyNumber(amount, 1, MAX_PURCHASE_AMOUNT, true) then
        return false
    end
    if not Tuning.IsOpen(os.time()) then
        playerClass:SendWarning("The Wandering Trader has moved on. Come back next week!")
        return false
    end

    local data = self:EnsurePlayerStock(player)
    local entry: Stock.Entry? = data.Stock and data.Stock[shopKey] and data.Stock[shopKey][itemIndex]
    if not entry then
        return false
    end
    local historyPath = { "ShopData", "PurchaseHistory", SHOP_DATA_KEY, shopKey, entry.Name }
    local bought = playerClass:Get(historyPath) or 0
    if bought + amount > entry.Stock then
        playerClass:SendWarning("That's sold out for this week!")
        return false
    end

    local isShard = shopKey == "Units"
    local receiveName = entry.Name
    local receiveAmount = if isShard then 1 else amount
    if not playerClass:CanReceiveAsset(receiveName, receiveAmount) then
        playerClass:SendWarning("Unable to exceed inventory limit!")
        return false
    end

    local source: Types.RewardSource = {
        SourceType = Enum.AnalyticsEconomyTransactionType.Shop,
        SourceSku = self.EventInfo.DisplayName
    }
    local total = entry.Price * amount
    if not playerClass:TryRemoveItem(entry.Currency, total, source) then
        playerClass:SendWarning("You don't have enough for that!")
        return false
    end

    local success, result = pcall(function()
        if isShard then
            return self:GrantShards(player, entry, amount, source)
        end
        playerClass:AddReward(entry.Name, amount, nil, { Source = source })
        return {}
    end)
    if not success then
        -- Grant failed: give the currency back so the purchase is all-or-nothing.
        playerClass:AddItem(entry.Currency, total, nil, source)
        playerClass:SendWarning("Something went wrong, your purchase was refunded.")
        warn(`[WanderingTrader] purchase failed for {player.Name}: {result}`)
        return false
    end

    playerClass:ReconcileSet(historyPath, bought + amount)
    playerClass:IncrementQuestObjective("ShopPurchase", amount, {
        DataKey = SHOP_DATA_KEY,
        ShopKey = shopKey
    })
    local displayName = Information:GetAssetDisplayName(entry.Name)
    playerClass:SendSuccess(if isShard
        then `Bought {amount}x {displayName} Shard!`
        else `Bought {amount}x {displayName}!`)
    return true, result
end

-- NPC
function WanderingTrader.CheckSpawnability(self: Class)
    local shouldBeSpawned = self:IsWithinSpawnWindow()
    local isSpawned = self.NPC ~= nil

    if shouldBeSpawned and not isSpawned then
        self:SpawnEventNPC()
    elseif not shouldBeSpawned and isSpawned then
        self:DespawnEventNPC()
    end
end

function WanderingTrader.IsWithinSpawnWindow(self: Class): boolean
    return Tuning.IsOpen(os.time())
end

function WanderingTrader.GetSpawnPoints(self: Class): { CFrame }
    local spawnParts = script.SpawnLocations:GetChildren()
    table.sort(spawnParts, function(a, b)
        return a.Name < b.Name
    end)

    local output = {}
    for _, part: BasePart in spawnParts do
        table.insert(output, part:GetPivot())
    end
    return output
end

function WanderingTrader.GetRandomSpawnPoint(self: Class): CFrame
    local seed = self:GetCycleSeed()
    local cframes = self:GetSpawnPoints()
    local seededRandom = Random.new(seed)
    return cframes[seededRandom:NextInteger(1, #cframes)]
end

function WanderingTrader.SpawnEventNPC(self: Class)
    if self.NPC then
        self.NPC:Destroy()
    end

    local npc = NPCClass.new(self.EventName, {
        Name = Information:GetAssetDisplayName(NPC_UNIT),
        Gradient = self.EventInfo.Gradient,
        Unit = NPC_UNIT,
        Dialogue = require(script.Dialogue)
    })
    npc:AddSubText({
        Text = self.EventInfo.DisplayName,
        Icon = Information.Images.Icons_26px.Coins
    })
    npc:SetCFrame(self:GetRandomSpawnPoint())
    npc:Initialize()
    self.NPC = npc

    Nodes.CLIENT_SUCCESS:FireAllClients("A Wandering Trader has spawned!", 5)
end

function WanderingTrader.DespawnEventNPC(self: Class)
    local wanderingNPC = self.NPC
    if wanderingNPC then
        wanderingNPC:Destroy()
        self.NPC = nil
    end
end

function WanderingTrader.OnEnd(self: Class)
    EventClass.OnEnd(self)
    self:DespawnEventNPC()
end

return WanderingTrader
