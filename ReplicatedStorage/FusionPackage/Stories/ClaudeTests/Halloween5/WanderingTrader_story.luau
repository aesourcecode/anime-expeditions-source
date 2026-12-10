-- 5.0 Wandering Trader shop preview (Claude, 2026-10-28). Reuses ShopPrompt, Confirmation
-- and ObtainedRewardSlots with mock stock.
local Package = script:FindFirstAncestor("FusionPackage")

local Catalog = require(Package.Components.Processors.ShopDirectory.Catalog)
local Colors = require(Package.Colors)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local UILabs = require(Package.Stories["ui-labs"])
local Children = Fusion.Children
local peek = Fusion.peek
local scoped = Fusion.scoped

local Mock = require(script.Parent.Mock)
local TraderItemProcessor = require(script.Parent.TraderItemProcessor)
local Components = {
    ShopPrompt = require(Package.Components.Shop.ShopPrompt),
    ConfirmationPrompt = require(Package.Components.Prompts.Confirmation),
    ObtainedRewardSlots = require(Package.Components.Prompts.ObtainedRewardSlots),
    TooltipController = require(Package.Components.Tooltips.TooltipController)
}

const DATA_KEY = "WanderingTrader"

return {
    fusion = Fusion,
    controls = {
        Section = UILabs.Choose({ "Units", "Items", "Resources", "Cosmetics" }, 1),
        Prompt = UILabs.Choose({ "None", "Buy Confirmation", "Unit Complete" }, 1)
    },
    story = function(props)
        local scope = scoped(Fusion, State, Components)

        -- Mock gem balance (restored on cleanup)
        local itemData = peek(Dependencies.PlayerData).ItemData
        local previousGems = itemData.Gem
        itemData.Gem = { Amount = Mock.TraderGems }

        -- "Leaves in hh:mm:ss" uses the shop's existing event timer slot
        local leavesAt = os.time() + Mock.TraderLeavesIn
        local serverTime = scope:ServerTime()
        local timerText = scope:Computed(function(use)
            local secondsLeft = math.max(leavesAt - (use(serverTime) or os.time()), 0)
            local hours = secondsLeft // 3600
            local minutes = secondsLeft // 60 % 60
            return string.format("Leaves in %02d:%02d:%02d", hours, minutes, secondsLeft % 60)
        end)
        local directoryEntries = {}
        for shopKey in Mock.TraderShopData[DATA_KEY].Shops do
            directoryEntries[Catalog.Id(DATA_KEY, shopKey)] = {
                DataKey = DATA_KEY,
                ShopKey = shopKey,
                Available = true,
                EventStates = { TimerText = timerText }
            }
        end

        scope:New "Frame" {
            Size = UDim2.fromScale(1, 1),
            BackgroundTransparency = 1,
            Parent = props.target,

            [Children] = scope:Computed(function(use, scope: typeof(scope))
                local section = use(props.controls.Section)
                local prompt = use(props.controls.Prompt)

                scope:ShopPrompt({
                    Title = "Wandering Trader",
                    DataKey = DATA_KEY,
                    ShopKey = section,
                    AllowShopSelection = true,
                    ShopData = Mock.TraderShopData,
                    PlayerData = Mock.TraderPlayerData,
                    DirectoryEntries = directoryEntries,
                    ItemProcessor = TraderItemProcessor,
                    Gradient = Colors.Gradients.Green,
                    HideBuyAll = true,
                    OnPurchase = function() end,
                    OnClose = function() end
                })
                if prompt == "Buy Confirmation" then
                    scope:ConfirmationPrompt({
                        Title = "Buy Confirmation",
                        Text = "Are you sure you would like to buy the following?",
                        SubText = `(1x {Dependencies.Information:GetAssetDisplayName("GrimmjowEVO")} Shard)`,
                        Assets = { { Asset = "GrimmjowEVO", Amount = 1 } },
                        AssetDisplayType = "Labeled",
                        Price = 5000,
                        Currency = "Gem",
                        CurrencyAmount = Mock.TraderGems,
                        BuyText = "Buy 1x",
                        StackOrder = 10,
                        OnAccept = function() end,
                        OnCancel = function() end
                    })
                elseif prompt == "Unit Complete" then
                    -- 4/4 shards: the evolved unit is granted, shiny forced off
                    scope:ObtainedRewardSlots({
                        Title = "Unit Complete!",
                        Rewards = { { Asset = "GrimmjowEVO", Amount = 1, Data = { Shiny = false } } },
                        Animated = false,
                        HideUI = false,
                        StackOrder = 10
                    })
                end
                return nil
            end)
        }
        scope:TooltipController({})

        return function()
            scope:doCleanup()
            itemData.Gem = previousGems
        end
    end
}
