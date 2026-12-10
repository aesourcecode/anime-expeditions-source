-- Opens the Wandering Trader's personal shop. The server rolls and saves the stock in
-- EventData.WanderingTrader; this builds ShopPrompt data from it and sends purchases to
-- the trader event.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Actions = require(FusionPackage.Actions) :: any
local Catalog = require(FusionPackage.Components.Processors.ShopDirectory.Catalog) :: any
local Colors = require(FusionPackage.Colors) :: any
local Dependencies = require(FusionPackage.Dependencies) :: any
local Fusion = require("@packages/Fusion") :: any
local State = require(FusionPackage.State) :: any
local Tuning = require(ReplicatedStorage.Shared.Information.Events.WanderingTrader.Tuning) :: any
local WanderingTraderItem = require(FusionPackage.Components.Processors.WanderingTraderItem)
local scoped = Fusion.scoped
local peek = Fusion.peek

local Components = {
    ObtainedRewardSlots = require(FusionPackage.Components.Prompts.ObtainedRewardSlots)
}

const EVENT_NAME = "WanderingTrader"
const DATA_KEY = "WanderingTrader"
const SECTIONS = { "Units", "Items", "Resources", "Cosmetics" }

local scope = scoped(Fusion, State, Components)
local isBusy = false

-- States
local stock = scope:KeyOf(Dependencies.PlayerData, "EventData", EVENT_NAME, "Stock")
local shopData = scope:Computed(function(use)
    local sections = use(stock) or {}
    local shops = {}
    for index, section in SECTIONS do
        local items = sections[section]
        if not items or #items == 0 then
            continue
        end
        shops[section] = {
            Name = section,
            Index = index,
            Currency = "Gem",
            Items = items
        }
    end
    return {
        [DATA_KEY] = {
            Shops = shops
        }
    }
end)

local serverTime = scope:ServerTime()
local timerText = scope:Computed(function(use)
    local now = use(serverTime) or os.time()
    local secondsLeft = math.max(Tuning.GetNextChange(now) - now, 0)
    if not Tuning.IsOpen(now) then
        return "Gone for the week"
    end
    return string.format("Leaves in %02d:%02d:%02d", secondsLeft // 3600, secondsLeft // 60 % 60, secondsLeft % 60)
end)
local directoryEntries = scope:Computed(function(use)
    local output = {}
    for section in use(shopData)[DATA_KEY].Shops do
        output[Catalog.Id(DATA_KEY, section)] = {
            DataKey = DATA_KEY,
            ShopKey = section,
            Available = true,
            EventStates = { TimerText = timerText }
        }
    end
    return output
end)

-- Functions
local function showCompletedUnits(rewards: { any })
    if #rewards == 0 then
        return
    end
    scope:ObtainedRewardSlots({
        Title = "Unit Complete!",
        Rewards = rewards
    })
end

local function purchase(index: number, amount: number?, shopKey: string?)
    if isBusy or not shopKey then
        return
    end
    isBusy = true
    task.spawn(function()
        local success, completed =
            Actions.RequestEventReplica(scope, EVENT_NAME, "PurchaseItem", shopKey, index, amount or 1)
        isBusy = false
        if success and type(completed) == "table" then
            showCompletedUnits(completed)
        end
    end)
end

local function viewTrader()
    task.spawn(function()
        local opened = Actions.RequestEventReplica(scope, EVENT_NAME, "OpenShop")
        if not opened then
            return
        end
        local sections = peek(shopData)[DATA_KEY].Shops
        local firstSection = nil
        for _, section in SECTIONS do
            if sections[section] then
                firstSection = section
                break
            end
        end
        Actions.ViewShop({
            Title = "Wandering Trader",
            DataKey = DATA_KEY,
            ShopKey = firstSection,
            AllowShopSelection = true,
            ShopData = shopData,
            DirectoryEntries = directoryEntries,
            ItemProcessor = WanderingTraderItem,
            Gradient = Colors.Gradients.Green,
            HideBuyAll = true,
            OnPurchase = purchase
        }, true)
    end)
end

scope:BindAction("ViewWanderingTrader", viewTrader)
