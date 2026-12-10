local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Types = require(Package.Types)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local peek = Fusion.peek
local innerScope = Fusion.innerScope

local EventProcessor = require(Package.Components.Processors.Event)
local Components = {
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    Stroke = require(Package.Components.Base.Stroke),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    BlackBlock = require(Package.Components.Base.StyledBlock.Black),
    DarkGrayBlock = require(Package.Components.Base.StyledBlock.DarkGray),
    VirtualScroller = require(Package.Components.Base.VirtualScroller),
    RewardScroller = require(Package.Components.Base.VirtualScroller.Rewards),
    StyledVirtualScroller = require(Package.Components.Base.VirtualScroller.StyledBase),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    ViewportModel = require(Package.Components.Base.ViewportGui.ViewportModel),
    MenuHeader = require(Package.Components.Base.Menu.Header),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    FlowLabel = require(Package.Components.Labels.FlowLabel),
    DarkTag = require(Package.Components.Labels.DarkTag),
    Shine = require(Package.Components.Effects.Shine),
    RewardCalendarProcessor = require(Package.Components.Processors.RewardCalendar),
    CalendarReward = require(Package.Components.Prompts.RewardCalendar.CalendarReward),
    IconLabel = require(Package.Components.HUD.Game.TopHUD.IconLabel)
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
    local props = Utils.merge(DefaultProperties, props)
    local eventStates = props.EventStates

    -- States
    local serverTime = scope:ServerTime()
    local calendarStates = scope:RewardCalendarProcessor({
        Calendar = scope:KeyOf(eventStates.Info, "Calendar")
    })

    -- Styling
    local intro = scope:Intro(6)

    scope:Observer(eventStates.EventId):onChange(function()
        intro:setPosition(0)
    end)

    return {
        scope:StyledBlock({
            Size = UDim2.fromScale(1, 0),
            AutomaticSize = Enum.AutomaticSize.None,
            LayoutOrder = 10,
            ZIndex = 10,

            Content = {
                Header = scope:StyledBlock({
                    Size = UDim2.new(1, 0, 0, 48),
                    AutomaticSize = Enum.AutomaticSize.None,
                    FillDirection = Enum.FillDirection.Horizontal,
                    VerticalAlignment = Enum.VerticalAlignment.Center,

                    Content = {
                        scope:New "UIPadding" {
                            PaddingLeft = UDim.new(0, 12),
                            PaddingRight = UDim.new(0, 12)
                        },
                        scope:FlowLabel({
                            Icon = Images.Icons_26px.Gift,
                            Text = "Calendar Rewards",
                            TextSize = 24,
                            TextGradient = eventStates.ActiveGradient,
                            GradientRotation = 90,
                            TextWrapped = true,
                            FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold),

                            [Children] = scope:New "UIFlexItem" {
                                FlexMode = Enum.UIFlexMode.Fill
                            }
                        }),
                        scope:DarkTag({
                            Text = scope:Computed(function(use, scope: typeof(scope))
                                local serverTime = use(serverTime) or os.time()
                                local resetInterval = use(calendarStates.RewardInterval)
                                local timeUntilReset = resetInterval - serverTime % resetInterval
                                return `Next reward in {Utils.formatTime(timeUntilReset, 2)}`
                            end),
                            TextSize = 20,
                            Gradient = eventStates.Gradient,
                            VerticalPadding = UDim.new(0, 8),
                            HorizontalPadding = UDim.new(0, 24)
                        })
                    },
                    Styling = scope:RoundFrame({
                        BackgroundColor3 = Colors.Black,
                        CornerRadius = props.CornerRadius,
                        CornerPosition = Vector2.new(0.5, 0)
                    })
                }),
                scope:Block({
                    Size = UDim2.new(1, 0),
                    AutomaticSize = Enum.AutomaticSize.None,
                    FillDirection = Enum.FillDirection.Horizontal,
                    Padding = UDim.new(0, 24),
                    LayoutOrder = 10,

                    [Children] = {
                        scope:New "UIFlexItem" {
                            FlexMode = Enum.UIFlexMode.Fill
                        },
                        scope:New "UIPadding" {
                            PaddingTop = UDim.new(0, 24),
                            PaddingBottom = UDim.new(0, 24),
                            PaddingLeft = UDim.new(0, 24),
                            PaddingRight = UDim.new(0, 24)
                        },
                        scope:Block({
                            Size = UDim2.fromScale(1, 1),
                            AutomaticSize = Enum.AutomaticSize.None,
                            FillDirection = Enum.FillDirection.Horizontal,
                            HorizontalFlex = Enum.UIFlexAlignment.Fill,
                            VerticalFlex = Enum.UIFlexAlignment.Fill,
                            Padding = UDim.new(0, 24),
                            Wraps = true,

                            [Children] = {
                                scope:New "UIFlexItem" {
                                    FlexMode = Enum.UIFlexMode.Fill
                                },
                                scope:ForPairs(calendarStates.Rewards, function(
                                    use,
                                    scope: typeof(scope),
                                    rewardIndex: number,
                                    rewards: { Types.RewardEntry }
                                )
                                    if rewardIndex >= 7 then
                                        return
                                    end

                                    local dataValue = scope:KeyOf(calendarStates.RewardData, tostring(rewardIndex))

                                    return rewardIndex,
                                        scope:CalendarReward({
                                            Size = UDim2.new(0, 180, 0, 0),
                                            Day = rewardIndex,
                                            Rewards = rewards,
                                            Gradient = calendarStates.Gradient,
                                            Locked = scope:IsEqual(dataValue, nil),
                                            Claimed = scope:IsEqual(dataValue, true),
                                            LayoutOrder = rewardIndex,

                                            [OnEvent("Activated")] = function()
                                                Actions.ClaimCalendarReward(peek(calendarStates.Calendar), rewardIndex)
                                            end,

                                            [Children] = {
                                                scope:New "UISizeConstraint" {
                                                    MinSize = Vector2.new(180, 0)
                                                }
                                            }
                                        })
                                end)
                            }
                        }),
                        scope:CalendarReward({
                            Size = UDim2.new(0, 240, 1, 0),
                            Day = 7,
                            Rewards = scope:KeyOf(calendarStates.Rewards, 7),
                            Gradient = calendarStates.Gradient,
                            Locked = scope:IsEqual(scope:KeyOf(calendarStates.RewardData, tostring(7)), nil),
                            Claimed = scope:IsEqual(scope:KeyOf(calendarStates.RewardData, tostring(7)), true),
                            LayoutOrder = 7,
                            ZIndex = -10,

                            [OnEvent("Activated")] = function()
                                Actions.ClaimCalendarReward(peek(calendarStates.Calendar), 7)
                            end
                        })
                    }
                })
            },
            Styling = scope:Output(eventStates.StyledFrame, scope, {
                Gradient = eventStates.ActiveGradient
            }),
            [Children] = {
                scope:New "UIFlexItem" {
                    FlexMode = Enum.UIFlexMode.Fill
                },
                scope:New "UISizeConstraint" {
                    MaxSize = Vector2.new(math.huge, 560)
                }
            }
        })
    }
end
