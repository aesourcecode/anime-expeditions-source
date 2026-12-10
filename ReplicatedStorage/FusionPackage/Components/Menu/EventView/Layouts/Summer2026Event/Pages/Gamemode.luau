local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local peek = Fusion.peek
local innerScope = Fusion.innerScope

local EventProcessor = require(Package.Components.Processors.Event)
local ThemedBlock = require(Package.Components.Base.StyledBlock.Themed)
local Components = {
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    Frame = require(Package.Components.Base.Frame),
    Offset = require(Package.Components.Base.Offset),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    ThemedBlock = require(Package.Components.Base.StyledBlock.Themed),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    ShadowTextLabel = require(Package.Components.Base.StyledTextLabel.Shadow),
    ViewportModel = require(Package.Components.Base.ViewportGui.ViewportModel),
    ScreenFooter = require(Package.Components.Base.ScreenFooter),
    FlowLabel = require(Package.Components.Labels.FlowLabel),
    ShopPromptPurchase = require(Package.Components.Shop.ShopPromptPurchase),
    ModeButton = require(Package.Components.Menu.EventView.Layouts.Summer2026Event.ModeButton)
}

type Properties = ThemedBlock.Properties & {
    EventStates: EventProcessor.State,
    MenuStates: {
        TargetPage: Fusion.Value<string>
    },
    Gradient: Fusion.UsedAs<ColorSequence>?
}
local DefaultProperties = {
    Size = UDim2.fromScale(1, 1),
    AutomaticSize = Enum.AutomaticSize.None
}

local function findFirstPortalId(): string?
    local portalInventory = peek(Dependencies.PortalData) or {}
    local targetPortal = "SummerPortal"

    for assetId, assetData in portalInventory do
        local assetData = peek(assetData)
        if assetData.Asset == targetPortal then
            return assetId
        end
    end
end

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local menuStates = props.MenuStates
    local eventStates = props.EventStates

    -- Styling
    local intro = scope:Intro(8)
    local gradient = props.Gradient

    -- Functions
    local function findShopItem()
        local shops = peek(Dependencies.ShopData)
        local shopKey = peek(eventStates.ShopKey)
        local eventShops = peek(shops.EventShop)
        local shopData = eventShops.Shops[shopKey]

        for index, shopItemData in shopData.Items do
            if shopItemData.Name == "SummerPortal" then
                return index, shopItemData
            end
        end
    end

    local function promptPortalPurchase(): boolean
        local thread = coroutine.running()
        local index, data = findShopItem()

        scope:ShopPromptPurchase({
            DataKey = "EventShop",
            ShopKey = eventStates.ShopKey,
            Info = data,
            Assets = { { Asset = "SummerPortal" } },
            ConfirmSinglePurchase = true,

            OnPurchase = function(amount: number?)
                local result, assetIds =
                    Actions.ShopPurchaseItem("EventShop", peek(eventStates.ShopKey), index, amount or 1)
                coroutine.resume(thread, result, assetIds[1])
                return result
            end,
            OnClose = function()
                coroutine.resume(thread, false)
            end
        })
        return coroutine.yield(thread)
    end

    local function selectMode(mode: string)
        if mode == "Event" then
            Actions.PromptEventStages()
        else
            local assetId = findFirstPortalId()
            if not assetId then
                local success, receivedId = promptPortalPurchase()
                if not success or not receivedId then
                    return
                end

                assetId = receivedId
            end

            Actions.ItemInventory_ViewParameters({
                Category = "Portal",
                Selection = assetId
            })
        end
    end

    return scope:ThemedBlock(Utils.merge(props, {
        Content = {
            scope:Offset({
                Size = UDim2.fromScale(1, 1),
                OffsetPosition = scope:Lerp(UDim2.fromOffset(0, 64), UDim2.new(), intro),

                Content = scope:Block({
                    Size = UDim2.fromScale(1, 1),
                    AutomaticSize = Enum.AutomaticSize.None,
                    HorizontalAlignment = Enum.HorizontalAlignment.Center,
                    Padding = UDim.new(0, 24),

                    [Children] = {
                        scope:New "UIPadding" {
                            PaddingTop = UDim.new(0, 64),
                            PaddingBottom = UDim.new(0, 24),
                            PaddingLeft = UDim.new(0, 64),
                            PaddingRight = scope:InsetPadding("Right", UDim.new(0, 64), true)
                        },
                        Header = scope:ThemedBlock({
                            Size = UDim2.fromScale(1, 0),
                            AutomaticSize = Enum.AutomaticSize.Y,
                            HorizontalAlignment = Enum.HorizontalAlignment.Center,
                            Padding = UDim.new(0, -2),

                            Content = {
                                scope:FlowLabel({
                                    Text = "Mode Selection",
                                    TextSize = 64,
                                    TextGradient = eventStates.Gradient,
                                    GradientRotation = 90,
                                    StrokeThickness = 5,
                                    TextXAlignment = Enum.TextXAlignment.Center,
                                    HorizontalAlignment = Enum.HorizontalAlignment.Center
                                }),
                                scope:StyledTextLabel({
                                    AutomaticSize = Enum.AutomaticSize.XY,
                                    Text = "Choose a mode to enter!",
                                    TextSize = 24,
                                    TextTransparency = 0.25,
                                    FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
                                    LayoutOrder = 10
                                })
                            }
                        }),
                        Content = scope:Block({
                            Size = UDim2.fromScale(1, 1),
                            AutomaticSize = Enum.AutomaticSize.None,
                            FillDirection = Enum.FillDirection.Horizontal,
                            HorizontalAlignment = Enum.HorizontalAlignment.Center,
                            VerticalAlignment = Enum.VerticalAlignment.Center,
                            HorizontalFlex = Enum.UIFlexAlignment.Fill,
                            Padding = UDim.new(0, 64),
                            LayoutOrder = 10,

                            [Children] = {
                                scope:New "UIFlexItem" {
                                    FlexMode = Enum.UIFlexMode.Fill
                                },
                                scope:New "UIPadding" {
                                    PaddingTop = UDim.new(0, 64),
                                    PaddingBottom = UDim.new(0, 64)
                                },
                                scope:ForPairs(
                                    { "Event", "Portal" },
                                    function(use, scope: typeof(scope), index: number, mode: string)
                                        return index,
                                            scope:ModeButton({
                                                Size = UDim2.fromScale(0, 1),
                                                Mode = mode,
                                                EventStates = eventStates,
                                                LayoutOrder = index,

                                                [OnEvent("Activated")] = function()
                                                    selectMode(mode)
                                                end
                                            })
                                    end
                                )
                            }
                        })
                    }
                }),

                [Children] = scope:New "UIFlexItem" {
                    FlexMode = Enum.UIFlexMode.Fill
                }
            }),
            Footer = scope:ScreenFooter({
                BackgroundTransparency = 0.5,

                LeftContent = {
                    scope:PrimaryButton({
                        Size = UDim2.fromOffset(280, 64),
                        Position = UDim2.fromScale(0, 0.5),
                        AnchorPoint = Vector2.new(0, 0.5),
                        Text = "Back",
                        TextSize = 24,
                        Gradient = Colors.Gradients.Grey,

                        [OnEvent("Activated")] = function()
                            menuStates.TargetPage:set("Home")
                        end
                    })
                }
            })
        }
    }))
end
