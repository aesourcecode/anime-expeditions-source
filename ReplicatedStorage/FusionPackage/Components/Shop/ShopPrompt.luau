local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Constants = require(Package.Constants)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local peek = Fusion.peek
local innerScope = Fusion.innerScope

local Catalog = require(Package.Components.Processors.ShopDirectory.Catalog)
local PromptMenu = require(Package.Components.Base.Prompt.Menu)
local ShopDataProcessor = require(Package.Components.Processors.ShopData)
local ShopItemProcessor = require(Package.Components.Processors.ShopItem)
local Components = {
    AllShopsButton = require(Package.Components.Shop.AllShopsButton),
    ShopDirectoryProcessor = require(Package.Components.Processors.ShopDirectory),
    ShopNavigation = require(Package.Components.Shop.ShopNavigation),
    ShopItems = require(Package.Components.Shop.ShopItems),
    ShopTimers = require(Package.Components.Shop.ShopTimers),
    ShopBuyAllButton = require(Package.Components.Shop.ShopBuyAllButton),
    Block = require(Package.Components.Base.Block),
    PromptMenu = require(Package.Components.Base.Prompt.Menu),
    ShopDataProcessor = require(Package.Components.Processors.ShopData),
    FeaturedAsset = require(Package.Components.Shop.FeaturedAsset)
}

type Properties = ShopDataProcessor.Properties & PromptMenu.Properties & {
    Title: Fusion.UsedAs<string>?,
    AllowShopSelection: Fusion.UsedAs<boolean>?,
    DirectoryEntries: Fusion.UsedAs<{ [string]: any }>?,
    ItemProcessor: typeof(ShopItemProcessor)?,
    OnPurchase: ((number, number?, string?) -> ())?,
    Gradient: Fusion.UsedAs<ColorSequence>?,
    OnAllShops: (() -> ())?,
    HideBuyAll: boolean?,
    OnClose: () -> ()
}
local DefaultProperties: Properties = {
    Size = Constants.Size.Menu,
    AutomaticSize = Enum.AutomaticSize.None,
    FillDirection = Enum.FillDirection.Horizontal,
    CornerRadius = Constants.CornerRadius.Menu,
    SinkInput = false,
    UniqueID = "ShopPrompt"
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local selectedShopKey = scope:Value(peek(props.ShopKey))
    local isSelectionLocked = scope:And(scope:IsValid(props.ShopKey), scope:Not(props.AllowShopSelection))

    local shopStates = scope:ShopDataProcessor({
        DataKey = props.DataKey,
        ShopKey = selectedShopKey,
        ShopData = props.ShopData,
        PlayerData = props.PlayerData
    })

    local directoryEntries = props.DirectoryEntries
    if not directoryEntries and peek(props.AllowShopSelection) then
        directoryEntries = scope:ShopDirectoryProcessor({
            ShopData = props.ShopData,
            PlayerData = props.PlayerData
        })
    end
    local allowedShops = directoryEntries
        and scope:Computed(function(use)
            local output = {}
            for _, entry in use(directoryEntries) do
                if entry.DataKey == use(props.DataKey) and use(entry.Available) then
                    output[entry.ShopKey] = true
                end
            end
            return output
        end)
    local orderedShops = scope:Output(Catalog.OrderSubShops, shopStates.Shops, allowedShops, "")
    local hasShopSelection = scope:IsGreaterThan(scope:Length(orderedShops), 1)
    local selectedEntry = directoryEntries
        and scope:Computed(function(use)
            local shopKey = use(selectedShopKey)
            local dataKey = use(props.DataKey)
            return shopKey and dataKey and use(directoryEntries)[Catalog.Id(dataKey, shopKey)] or nil
        end)
    local unavailable = scope:Computed(function(use)
        if not directoryEntries then
            return false
        end
        local entry = use(selectedEntry)
        return entry == nil or not use(entry.Available)
    end)

    local eventStates = scope:Computed(function(use)
        local entry = use(selectedEntry)
        return entry and use(entry.EventStates)
    end)
    local isEventShop = scope:IsEqual(props.DataKey, "EventShop")

    -- Reconcile arrivals, removals, and an initial selection without locking the
    -- navigation.
    local function reconcileSelection()
        if peek(isSelectionLocked) then
            return
        end
        local keys = peek(orderedShops)
        if not table.find(keys, peek(selectedShopKey)) then
            selectedShopKey:set(keys[1])
        end
    end
    scope:Observer(orderedShops):onBind(reconcileSelection)

    -- Styling
    local shopButtonTextSize = 21
    local intro = scope:Intro(12)
    local gradient = scope:Fallback(props.Gradient, shopStates.Gradient, Colors.Gradients.BrightBlue)

    scope:Observer(selectedShopKey):onChange(function()
        intro:setPosition(0)
    end)

    -- Functions
    local function openAllShops()
        local onAllShops = props.OnAllShops
        scope:doCleanup()
        if onAllShops then
            onAllShops()
        else
            Actions.ToggleMenu("Shops", true)
        end
    end

    local function onPurchaseItem(index: number, amount: number?)
        if peek(unavailable) or index == nil then
            return
        end
        if props.OnPurchase then
            props.OnPurchase(index, amount, peek(shopStates.ShopKey))
        else
            Actions.ShopPurchaseItem(peek(shopStates.DataKey), peek(shopStates.ShopKey), index, amount)
        end
    end

    scope:PromptMenu(Utils.merge(
        props,
        {
            Title = scope:Fallback(props.Title, shopStates.Name, "Shop"),
            Gradient = gradient,
            HeaderHeight = 60,

            HeaderChildren = scope:Block({
                Size = UDim2.new(1, 0, 0, 60),
                AutomaticSize = Enum.AutomaticSize.None,
                FillDirection = Enum.FillDirection.Horizontal,
                HorizontalAlignment = Enum.HorizontalAlignment.Left,
                VerticalAlignment = Enum.VerticalAlignment.Center,
                HorizontalFlex = Enum.UIFlexAlignment.Fill,
                Padding = UDim.new(0, 8),

                [Children] = {
                    Timers = scope:Block({
                        Name = "HeaderTimers",
                        Size = UDim2.fromOffset(0, 60),
                        AutomaticSize = Enum.AutomaticSize.None,
                        VerticalAlignment = Enum.VerticalAlignment.Center,

                        [Children] = {
                            scope:New "UIFlexItem" {
                                FlexMode = Enum.UIFlexMode.Fill
                            },
                            scope:ShopTimers({
                                EventStates = eventStates,
                                IsEventShop = isEventShop,
                                RestockTime = shopStates.RestockTime,
                                Compact = true
                            })
                        }
                    }),
                    AllShops = scope:AllShopsButton({
                        Size = UDim2.fromOffset(164, 44),
                        TextSize = shopButtonTextSize,
                        OnOpen = openAllShops,
                        LayoutOrder = 20,

                        [Children] = scope:New "UIFlexItem" {
                            FlexMode = Enum.UIFlexMode.None
                        }
                    }),
                    BuyAll = if props.HideBuyAll
                        then nil
                        else scope:ShopBuyAllButton({
                            Size = UDim2.fromOffset(164, 44),
                            TextSize = shopButtonTextSize,
                            ShopStates = shopStates,
                            ItemProcessor = props.ItemProcessor,
                            Disabled = unavailable,
                            OnPurchase = props.OnPurchase,
                            Gradient = gradient,
                            LayoutOrder = 10,

                            [Children] = scope:New "UIFlexItem" {
                                FlexMode = Enum.UIFlexMode.None
                            }
                        })
                }
            }),

            [Children] = {
                Left = scope:Computed(function(use, scope: typeof(scope))
                    if use(hasShopSelection) and not use(isSelectionLocked) then
                        return scope:ShopNavigation({
                            TextSize = shopButtonTextSize,
                            Shops = shopStates.Shops,
                            Selected = selectedShopKey,
                            Allowed = allowedShops,
                            Gradient = gradient
                        })
                    end
                end),
                Content = scope:Block({
                    Size = UDim2.fromScale(1, 1),
                    AutomaticSize = Enum.AutomaticSize.None,
                    FillDirection = Enum.FillDirection.Horizontal,
                    HorizontalAlignment = Enum.HorizontalAlignment.Center,
                    Padding = UDim.new(0, 8),
                    LayoutOrder = 10,

                    [Children] = {
                        scope:New "UIFlexItem" {
                            FlexMode = Enum.UIFlexMode.Fill
                        },
                        scope:New "UIPadding" {
                            PaddingTop = UDim.new(0, 8),
                            PaddingBottom = UDim.new(0, 8),
                            PaddingLeft = UDim.new(0, 8),
                            PaddingRight = UDim.new(0, 8)
                        },
                        Items = scope:ShopItems({
                            ShopStates = shopStates,
                            ItemProcessor = props.ItemProcessor,
                            Intro = intro,
                            Disabled = unavailable,
                            OnPurchase = onPurchaseItem,
                            LayoutOrder = 10
                        }),
                        FeaturedAsset = scope:Computed(function(use, scope: typeof(scope))
                            if use(shopStates.HasFeaturedAsset) then
                                return scope:FeaturedAsset({
                                    Asset = shopStates.FeaturedAsset,
                                    Currencies = shopStates.Currencies,
                                    Gradient = gradient,
                                    Intro = intro,
                                    LayoutOrder = 10,
                                    ZIndex = -10
                                })
                            end
                        end)
                    }
                })
            }
        } :: Properties
    ))
    return scope
end
