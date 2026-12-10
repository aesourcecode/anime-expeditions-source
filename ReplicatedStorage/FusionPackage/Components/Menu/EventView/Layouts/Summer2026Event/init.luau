local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local peek = Fusion.peek
local innerScope = Fusion.innerScope

local PageDirectory = script.Pages

local EventProcessor = require(Package.Components.Processors.Event)
local Components = {
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    BuyButton = require(Package.Components.Base.PrimaryButton.Buy),
    Stroke = require(Package.Components.Base.Stroke),
    Frame = require(Package.Components.Base.Frame),
    Sizeless = require(Package.Components.Base.Sizeless),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    ThemedBlock = require(Package.Components.Base.StyledBlock.Themed),
    StyledVirtualScroller = require(Package.Components.Base.VirtualScroller.StyledBase),
    VirtualRewardScroller = require(Package.Components.Base.VirtualScroller.Rewards),
    StyledScrollingFrame = require(Package.Components.Base.ScrollingFrame.StyledBase),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    ShadowTextLabel = require(Package.Components.Base.StyledTextLabel.Shadow),
    ViewportModel = require(Package.Components.Base.ViewportGui.ViewportModel),
    SparkleDecal = require(Package.Components.Decals.Sparkle),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    FlowLabel = require(Package.Components.Labels.FlowLabel),
    CurrencyDisplay = require(Package.Components.Shop.CurrencyDisplay),
    UnitProcessor = require(Package.Components.Processors.Asset.Unit),
    QueueDataProcessor = require(Package.Components.Processors.QueueData),
    Flow = require(Package.Components.Effects.Flow),
    Shine = require(Package.Components.Effects.Shine),
    DirectionalSpecks = require(Package.Components.Effects.DirectionalSpecks),
    ProgressDisplay = require(Package.Components.Menu.EventView.ProgressDisplay),
    RemainingDisplay = require(Package.Components.Menu.EventView.RemainingDisplay),
    EventTimer = require(Package.Components.Menu.EventView.EventTimer),
    EventDescription = require(Package.Components.Menu.EventView.Shared.EventDescription),
    StyledEventDescription = require(Package.Components.Menu.EventView.Shared.StyledEventDescription),
    EventActions = require(Package.Components.Menu.EventView.Shared.EventActions),
    ConfirmationPrompt = require(Package.Components.Prompts.Confirmation)
}

type Properties = {
    EventStates: EventProcessor.State,
    [any]: any
}
local DefaultProperties = {
    CornerRadius = UDim.new(0, 8)
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local eventStates = props.EventStates

    -- States
    local menuStates = {
        SelectedPage = scope:Value("Home"),
        TargetPage = scope:Value("Home")
    }

    -- Styling
    local intro = scope:Intro(6)
    local _osClock = scope:OsClock(false)
    local gradient = eventStates.Gradient
    local primaryColor = scope:KeyOf(gradient, "Keypoints", 2, "Value")
    local secondaryColor = scope:KeyOf(gradient, "Keypoints", 1, "Value")

    local isTransition = scope:Value(false)
    local intro = scope:Intro(6)
    local outro = scope:Intro(25, nil, nil, isTransition)
    local alpha = scope:Lerp(intro, 0, outro)

    scope:Observer(menuStates.TargetPage):onChange(function()
        isTransition:set(true)
    end)
    scope:Observer(outro):onChange(function()
        if peek(isTransition) then
            if peek(outro) >= 0.975 then
                menuStates.SelectedPage:set(peek(menuStates.TargetPage))
                isTransition:set(false)
            end
        end
    end)

    -- Page
    local pageConstructor = scope:ChildOf(PageDirectory, menuStates.SelectedPage)
    local pageContent = scope:Construct(
        pageConstructor,
        Utils.merge(props, {
            MenuStates = menuStates,
            Gradient = gradient
        })
    )

    -- Functions

    return scope:StyledBlock({
        Size = UDim2.fromScale(1, 1),
        AutomaticSize = Enum.AutomaticSize.None,
        HorizontalAlignment = Enum.HorizontalAlignment.Center,
        Padding = UDim.new(0, 24),
        LayoutOrder = 10,

        Content = {
            pageContent
        },
        Styling = {
            scope:Flow({
                Size = UDim2.fromScale(1, 0.6),
                Position = UDim2.fromScale(0, 1),
                AnchorPoint = Vector2.new(0.5, 0.75),
                Rotation = 15,
                Velocity = -0.1,
                Length = 1.5,
                Transparency = 0.25,
                Color = primaryColor
            }),
            scope:Flow({
                Size = UDim2.fromScale(1, 0.6),
                Position = UDim2.fromScale(1, 1),
                AnchorPoint = Vector2.new(0.5, 0.75),
                Rotation = -15,
                Velocity = 0.1,
                Length = 1.5,
                Transparency = 0.25,
                Color = primaryColor
            }),
            scope:Flow({
                Size = UDim2.fromScale(1, 0.5),
                Position = UDim2.fromScale(0, 1),
                AnchorPoint = Vector2.new(0.5, 0.75),
                Rotation = 30,
                Velocity = -0.25,
                Length = 1,
                Transparency = 0.5,
                Color = secondaryColor
            }),
            scope:Flow({
                Size = UDim2.fromScale(1, 0.5),
                Position = UDim2.fromScale(1, 1),
                AnchorPoint = Vector2.new(0.5, 0.75),
                Rotation = -30,
                Velocity = 0.25,
                Length = 1,
                Transparency = 0.5,
                Color = secondaryColor
            }),
            scope:New "Frame" {
                Size = UDim2.fromScale(1, 1),
                BackgroundColor3 = Colors.Black,
                BackgroundTransparency = 0,
                ZIndex = 10,

                [Children] = scope:New "UIGradient" {
                    Transparency = NumberSequence.new({
                        NumberSequenceKeypoint.new(0, 1),
                        NumberSequenceKeypoint.new(0.75, 1),
                        NumberSequenceKeypoint.new(1, 0)
                    }),
                    Rotation = 90
                }
            }
        },
        Overlay = {
            scope:New "Frame" {
                Size = UDim2.fromScale(1, 1),
                BackgroundColor3 = Colors.Black,
                BackgroundTransparency = alpha,
                ZIndex = 10
            }
        },
        [Children] = {
            scope:New "UIFlexItem" {
                FlexMode = Enum.UIFlexMode.Fill,
                ItemLineAlignment = Enum.ItemLineAlignment.Stretch
            }
        }
    })
end
