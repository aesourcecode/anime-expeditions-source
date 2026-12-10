local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Types = require(Package.Types)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local peek = Fusion.peek
local innerScope = Fusion.innerScope

local EventProcessor = require(Package.Components.Processors.Event)
local Components = {
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    Sizeless = require(Package.Components.Base.Sizeless),
    Stroke = require(Package.Components.Base.Stroke),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    VirtualScroller = require(Package.Components.Base.VirtualScroller),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    ShadowTextLabel = require(Package.Components.Base.StyledTextLabel.Shadow),
    ViewportModel = require(Package.Components.Base.ViewportGui.ViewportModel),
    MenuHeader = require(Package.Components.Base.Menu.Header),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    FlowLabel = require(Package.Components.Labels.FlowLabel),
    SparkleDecal = require(Package.Components.Decals.Sparkle),
    CrowDecal = require(Package.Components.Decals.CrowDecal),
    BaseTooltip = require(Package.Components.Tooltips.Base),
    Shine = require(Package.Components.Effects.Shine),
    DirectionalSpecks = require(Package.Components.Effects.DirectionalSpecks),
    Chain = require(Package.Components.Effects.ScrollingBase.Chain),
    ShineSwipeGradient = require(Package.Components.Effects.ShineSwipeGradient),
    StageEntryPrompt = require(Package.Components.Prompts.StageEntryPrompt),
    ProgressDisplay = require(Package.Components.Menu.EventView.ProgressDisplay),
    RemainingDisplay = require(Package.Components.Menu.EventView.RemainingDisplay),
    EventTimer = require(Package.Components.Menu.EventView.EventTimer),
    StyledEventDescription = require(Package.Components.Menu.EventView.Shared.StyledEventDescription),
    EventActions = require(Package.Components.Menu.EventView.Shared.EventActions),
    UnitProcessor = require(Package.Components.Processors.Asset.Unit),
    ActSelection = require(Package.Components.Menu.EventView.Layouts.VillainInvasion.ActSelection)
}

type Properties = {
    EventStates: EventProcessor.State,
    Intro: Fusion.UsedAs<number>?,
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local eventStates = props.EventStates

    -- Styling
    local intro = scope:Intro(6)

    -- Functions
    local function onPromptEventStages(actName: string, factions: { string }?)
        local queueData = peek(eventStates.QueueData)

        scope:StageEntryPrompt({
            Title = eventStates.DisplayName,
            QueueData = Utils.merge(queueData, {
                ActName = actName,
                Factions = factions
            }),
            Gradient = eventStates.Gradient,

            OnSelect = function(queueData: Types.QueueData)
                Actions.CancelMatchmaking()
                Actions.PartySetQueueData(queueData)
                Actions.ToggleMenu("Play")
            end,
            OnMatchmake = function(queueData: Types.QueueData)
                Actions.StartMatchmaking(queueData)
            end
        })
    end
    local function onSelectAct(actName: string)
        onPromptEventStages(actName, {})
    end

    return {
        Content = {
            scope:New "UIPadding" {
                PaddingTop = UDim.new(0, 64),
                PaddingBottom = UDim.new(0, 8)
                -- PaddingLeft = UDim.new(0, 48), PaddingRight = UDim.new(0, 48),
            },
            Header = scope:Block({
                Size = UDim2.fromScale(1, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                VerticalAlignment = Enum.VerticalAlignment.Center,
                ZIndex = 10,

                [Children] = {
                    scope:New "UIPadding" {
                        PaddingTop = scope:Lerp(UDim.new(0, 160), UDim.new(), intro)
                    },
                    scope:GlowTextLabel({
                        AutomaticSize = Enum.AutomaticSize.XY,
                        Text = "Act Selection",
                        TextSize = 80,
                        TextGradient = eventStates.Gradient,
                        GradientRotation = 90,
                        FontFace = Font.fromId(12187372175)
                    }),
                    scope:StyledTextLabel({
                        AutomaticSize = Enum.AutomaticSize.XY,
                        Text = "Choose an act to enter!",
                        TextSize = 24,
                        TextTransparency = 0.25,
                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold)
                    })
                }
            }),
            Content = scope:Block({
                Size = UDim2.fromScale(1, 1),
                AutomaticSize = Enum.AutomaticSize.None,
                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                VerticalAlignment = Enum.VerticalAlignment.Center,
                Padding = UDim.new(0, 12),
                LayoutOrder = 10,

                [Children] = {
                    scope:New "UIFlexItem" {
                        FlexMode = Enum.UIFlexMode.Fill
                    },
                    scope:New "UIPadding" {
                        PaddingTop = scope:Lerp(UDim.new(0, 160), UDim.new(), intro)
                    },
                    scope:ActSelection({
                        EventStates = eventStates,

                        OnSelection = function(actName: string)
                            onSelectAct(actName)
                        end
                    })
                }
            })
        },
        Styling = {
            scope:New "Frame" {
                Size = UDim2.fromScale(1, 1),
                Position = UDim2.fromScale(0.5, 0.5),
                AnchorPoint = Vector2.new(0.5, 0.5),
                BackgroundTransparency = 1,

                [Children] = {
                    scope:New "UIScale" {
                        Scale = scope:Lerp(1.25, 1, intro)
                    }
                }
            }
        }
    }
end
