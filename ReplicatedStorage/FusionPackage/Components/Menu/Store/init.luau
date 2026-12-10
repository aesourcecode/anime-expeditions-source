local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Constants = require(Package.Constants)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local Shared = require(Package.Shared)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local Components = {
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    Menu = require(Package.Components.Base.Menu),
    Block = require(Package.Components.Base.Block),
    VirtualMapScroller = require(Package.Components.Base.VirtualMapScroller),
    ItemPosition = require(Package.Components.Base.VirtualMapScroller.ItemPosition),
    ProductTimerProcessor = require(Package.Components.Processors.Asset.ProductTimer)
}
type Properties = {
    Gradient: Fusion.UsedAs<ColorSequence>?,
    CornerRadius: Fusion.UsedAs<UDim>?,
    [any]: any
}
local DefaultProperties = {
    Gradient = Colors.Gradients.BrightPurple,
    CornerRadius = UDim.new(0, 8)
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local canvasPosition = scope:Value(Vector2.zero)
    local categories = { "Bundles", "Gamepasses", "Items" }

    -- Styling
    local _intro = scope:Intro(8)
    local component = scope:Value()
    local _inputPosition = scope:InputPosition(component)
    local gradient = props.Gradient

    Actions.SetMusic("Music", "StoreMusic")
    table.insert(scope, Actions.ResetMusic)

    -- Scroller Items
    local playerProductData = scope:TKeyOf(Dependencies.PlayerData, { "Products" })
    local activeTimedProducts = scope:Computed(function(use)
        local playerProductData = use(playerProductData)
        local osTime = use(Shared.ServerTime)
        return Dependencies.Information.Products:GetActiveTimedProducts(playerProductData, osTime)
    end)

    local layout = scope:Computed(function(use)
        local activeTimedProducts = peek(activeTimedProducts) or {}
        local hasTimedProducts = #activeTimedProducts > 0

        local output = {
            { Type = "Label", Icon = Images.Icons_26px.Star, Text = "Bundles", Gradient = props.Gradient },

            { Type = "SubLabel", Text = "Halloween Bundles" },
            { Type = "FeaturedBundle", Value = "HalloweenBundle3", Alignment = "Right" },
            { Type = "FeaturedBundle", Value = "HalloweenBundle2", Alignment = "Left" },
            { Type = "FeaturedBundle", Value = "HalloweenBundle1", Alignment = "Right" },

            { Type = "SubLabel", Text = "Halloween Candy" },
            { Type = "ProductRow", Value = { "CandyCorn1", "CandyCorn2" } },
            { Type = "ProductRow", Value = { "CandyCorn3", "CandyCorn4" } },

            { Type = "SubLabel", Text = "Update 4 Bundles" },
            { Type = "FeaturedBundle", Value = "Update4Bundle4", Alignment = "Right" },
            { Type = "FeaturedBundle", Value = "Update4Bundle3", Alignment = "Left" },
            { Type = "FeaturedBundle", Value = "Update4Bundle2", Alignment = "Right" },
            { Type = "FeaturedBundle", Value = "Update4Bundle1", Alignment = "Left" },
            { Type = "BundleRow", Value = { "TrainingPack", "SealPack" } },

            { Type = "SubLabel", Text = "Monster Clash Bundles" },
            { Type = "FeaturedBundle", Value = "Update3.5Bundle3", Alignment = "Right" },
            { Type = "FeaturedBundle", Value = "Update3.5Bundle2", Alignment = "Left" },
            { Type = "FeaturedBundle", Value = "Update3.5Bundle1", Alignment = "Right" },

            -- { Type = "SubLabel", Text = "Infernal Bundles" }, { Type =
            -- "FeaturedBundle", Value = "Update3Bundle1", Alignment = "Right" }, { Type =
            -- "FeaturedBundle", Value = "Update3Bundle2", Alignment = "Left" }, { Type =
            -- "FeaturedBundle", Value = "StarterPack", Alignment = "Right" },

            -- { Type = "SubLabel", Text = "Eclipse Bundles" }, { Type = "FeaturedBundle",
            -- Value = "Update2.5Bundle1", Alignment = "Left" }, { Type =
            -- "FeaturedBundle", Value = "Update2.5Bundle2", Alignment = "Right" }, { Type =
            -- "FeaturedBundle", Value = "Update2.5BundleBoba", Alignment = "Left" },

            -- { Type = "SubLabel", Text = "Permanent Bundles" }, { Type = "Bundle", Value =
            -- "StarterBundle" },

            { Type = "Label", Icon = Images.Icons_26px.Star, Text = "Gamepasses", Gradient = props.Gradient },
            { Type = "GamepassRow", Value = { "VipGamepass", "DisplayAllUnitsGamepass" } },
            { Type = "GamepassRow", Value = { "ShinyHunterGamepass" } },

            { Type = "Label", Icon = Images.Icons_26px.Star, Text = "Items", Gradient = props.Gradient },

            { Type = "SubLabel", Text = "Trait Crystal Packs" },
            { Type = "ProductRow", Value = { "TraitRerollPack1", "TraitRerollPack2", "TraitRerollPack3" } },
            { Type = "ProductRow", Value = { "TraitRerollPack4", "TraitRerollPack5", "TraitRerollPack6" } },

            { Type = "SubLabel", Text = "Battlepass" },
            { Type = "ProductRow", Value = { "PremiumBattlepass", "Battlepass10LevelSkip", "Battlepass50LevelSkip" } },
            { Type = "ProductRow", Value = { "PremiumMaxBattlepass" } },

            { Type = "SubLabel", Text = "Potions" },
            { Type = "ProductRow", Value = { "LuckPotionProduct", "SuperLuckPotionProduct" } },

            { Type = "SubLabel", Text = "Gem Packs" },
            { Type = "ProductRow", Value = { "GemPack1", "GemPack2", "GemPack3" } },
            { Type = "ProductRow", Value = { "GemPack4", "GemPack5", "GemPack6" } },

            { Type = "SubLabel", Text = "Stat Packs" },
            { Type = "ProductRow", Value = { "StatReroll1", "StatReroll2", "StatReroll3" } },
            { Type = "ProductRow", Value = { "StatLock1", "StatLock2", "StatLock3" } },

            { Type = "SubLabel", Text = "Equipment Packs" },
            { Type = "ProductRow", Value = { "EquipmentReroll1", "EquipmentReroll2", "EquipmentReroll3" } },
            { Type = "ProductRow", Value = { "EquipmentLock1", "EquipmentLock2", "EquipmentLock3" } },

            { Type = "SubLabel", Text = "Gold Packs" },
            { Type = "ProductRow", Value = { "GoldPack1", "GoldPack2", "GoldPack3" } },
            { Type = "ProductRow", Value = { "GoldPack4", "GoldPack5", "GoldPack6" } }
        }

        if hasTimedProducts then
            local direction = "Left"
            for _, assetName in activeTimedProducts do
                table.insert(output, 2, { Type = "FeaturedBundle", Value = assetName, Alignment = direction })
                direction = if direction == "Left" then "Right" else "Left"
            end

            table.insert(output, 2, {
                Type = "SubLabel",
                Icon = Images.Icons_26px.Clock,
                Text = "Time-Limited",
                Gradient = props.Gradient
            })
        end
        return output
    end)
    local itemProperties = Utils.merge(props, {
        Layout = layout,
        OnPurchase = Actions.StorePurchaseProduct,
        OnGift = Actions.StoreGiftProduct,
        OnPreview = Actions.StorePreviewProduct
    })

    local itemMap = scope:Computed(function(use, scope: typeof(scope))
        local moduleScripts = script.ScrollerItems:GetChildren()
        local output = {}

        for _, moduleScript in moduleScripts do
            local success, result = pcall(require, moduleScript)
            if not success then
                warn(result)
                continue
            end

            local success, result = pcall(result, itemProperties)
            if not success then
                warn(result)
                continue
            end

            output[moduleScript.Name] = result
        end
        return output
    end)
    local itemKeys = scope:Computed(function(use, scope: typeof(scope))
        local layout = use(layout)
        local output = {}

        for index, info in layout do
            output[index] = info.Type
        end
        return output
    end)
    local itemPadding = 18

    return component:set(scope:Menu({
        Size = Constants.Size.Menu + UDim2.fromOffset(180, 120),
        Position = props.Position,
        AnchorPoint = props.AnchorPoint,
        Title = "Store",
        HeaderHeight = 72,
        Gradient = gradient,
        LayoutOrder = props.LayoutOrder,
        ZIndex = props.ZIndex,
        Parent = props.Parent,

        OnClose = function()
            Actions.ToggleMenu("Shop")
        end,

        HeaderChildren = scope:Block({
            Size = UDim2.fromScale(1, 1),
            FillDirection = Enum.FillDirection.Horizontal,
            VerticalAlignment = Enum.VerticalAlignment.Center,
            HorizontalFlex = Enum.UIFlexAlignment.Fill,
            Padding = UDim.new(0, 8),

            [Children] = {
                scope:ForPairs(categories, function(use, scope: typeof(scope), index: number, category: string)
                    local nextCategory = categories[index + 1]

                    local itemIndex = scope:Computed(function(use, scope: typeof(scope))
                        local layout = use(layout)
                        for index, layoutItem in layout do
                            if layoutItem.Type ~= "Label" then
                                continue
                            end
                            if string.sub(layoutItem.Text, 1, string.len(category)) == category then
                                return index
                            end
                        end
                    end)
                    local nextItemIndex = scope:Computed(function(use, scope: typeof(scope))
                        if not nextCategory then
                            return
                        end

                        local layout = use(layout)
                        for index, layoutItem in layout do
                            if layoutItem.Type ~= "Label" then
                                continue
                            end
                            if string.sub(layoutItem.Text, 1, string.len(nextCategory)) == nextCategory then
                                return index
                            end
                        end
                    end)

                    local itemPosition = scope:ItemPosition({
                        ItemIndex = itemIndex,
                        ItemKeys = itemKeys,
                        ItemMap = itemMap,
                        ItemPadding = itemPadding
                    })
                    local nextItemPosition = scope:ItemPosition({
                        ItemIndex = nextItemIndex,
                        ItemKeys = itemKeys,
                        ItemMap = itemMap,
                        ItemPadding = itemPadding
                    })
                    local isSelected = scope:Computed(function(use, scope: typeof(scope))
                        local canvasPosition = use(canvasPosition) or Vector2.zero
                        local itemPosition = use(itemPosition)
                        if canvasPosition.Y < itemPosition then
                            return false
                        end

                        if nextCategory then
                            local nextItemPosition = use(nextItemPosition)
                            if canvasPosition.Y >= nextItemPosition then
                                return false
                            end
                        end
                        return true
                    end)

                    return index,
                        scope:PrimaryButton({
                            Size = UDim2.fromOffset(120, 52),
                            Text = category,
                            TextSize = 22,
                            Gradient = scope:Switch(isSelected)({
                                [false] = Colors.Gradients.Grey,
                                [true] = gradient
                            }),
                            LayoutOrder = index,
                            ZIndex = 10,

                            [OnEvent("Activated")] = function()
                                canvasPosition:set(Vector2.new(0, peek(itemPosition) + 1))
                            end
                        })
                end)
            }
        }),

        [Children] = {
            scope:VirtualMapScroller({
                Size = UDim2.new(1, -4, 1, 0),
                ScrollBarImageColor3 = scope:KeyOf(gradient, "Keypoints", 1, "Value"),
                ScrollBarThickness = 8,

                ItemKeys = itemKeys,
                ItemMap = itemMap,
                ItemPadding = itemPadding,
                RetentionPadding = 96,
                CanvasPosition = canvasPosition,
                ZIndex = -10,

                [Children] = {
                    scope:New "UIPadding" {
                        PaddingTop = UDim.new(0, 16),
                        PaddingBottom = UDim.new(0, 16),
                        PaddingLeft = UDim.new(0, 32),
                        PaddingRight = UDim.new(0, 40)
                    }
                }
            })
        }
    }))
end
