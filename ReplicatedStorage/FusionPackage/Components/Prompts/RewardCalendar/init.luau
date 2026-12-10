local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Constants = require(Package.Constants)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Types = require(Package.Types)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local peek = Fusion.peek
local innerScope = Fusion.innerScope

local Components = {
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    CloseButton = require(Package.Components.Base.PrimaryButton.Close),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    Stroke = require(Package.Components.Base.Stroke),
    Sizeless = require(Package.Components.Base.Sizeless),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    FlowLabel = require(Package.Components.Labels.FlowLabel),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    DirectionalSpecks = require(Package.Components.Effects.DirectionalSpecks),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    PromptMenu = require(Package.Components.Base.Prompt.Menu),
    RewardCalendarProcessor = require(Package.Components.Processors.RewardCalendar),
    CalendarReward = require(Package.Components.Prompts.RewardCalendar.CalendarReward)
}

type Properties = {
    Calendar: Fusion.UsedAs<string>?,
    HideUI: Fusion.UsedAs<boolean>?,
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    local _intro = scope:Intro(12)
    local serverTime = scope:ServerTime()

    local selectedCalendar = scope:Value(peek(props.Calendar) or "DailyRewards")
    local calendarStates = scope:RewardCalendarProcessor({
        Calendar = selectedCalendar
    })

    scope:PromptMenu({
        Size = UDim2.fromOffset(1000, 0),
        Title = "Reward Calendar",
        Gradient = calendarStates.Gradient,
        HeaderIcon = Images.MenuIcons.Calendar,
        BackgroundTransparency = 1,
        SinkInput = false,
        HideUI = props.HideUI,
        UniqueID = "RewardCalendar",

        [Children] = {
            scope:Block({
                Size = UDim2.new(1, 0, 0, 540),
                AutomaticSize = Enum.AutomaticSize.None,
                FillDirection = Enum.FillDirection.Vertical,

                [Children] = {
                    -- Calendars = scope:StyledBlock { Size = UDim2.new(1, 0, 0, 0),
                    -- AutomaticSize = Enum.AutomaticSize.Y, FillDirection =
                    -- Enum.FillDirection.Horizontal, SortOrder = Enum.SortOrder.Name,
                    -- Padding = UDim.new(0, 12),

                    --  Content = { scope:New "UIPadding" { PaddingLeft = UDim.new(0, 12),
                    --  PaddingRight = UDim.new(0, 12), PaddingTop = UDim.new(0, 8),
                    --  PaddingBottom = UDim.new(0, 8), },
                    --  scope:ForPairs(Dependencies.CalendarData, function(use, scope:
                    --  typeof(scope), calendarKey: string, calendarData: any) local
                    --  isSelected = scope:IsEqual(selectedCalendar, calendarKey) local
                    --  calendarStates = scope:RewardCalendarProcessor { Calendar =
                    --  calendarKey, }

                    --          return calendarKey, scope:PrimaryButton {
                    --              Name = calendarKey,
                    --              Size = UDim2.fromOffset(240, 56),
                    --              Text = calendarStates.Name,
                    --              TextSize = 24,
                    --              Gradient = calendarStates.Gradient,
                    --              Icon = Images.Icons_26px.Gift,
                    --              --Selected = isSelected,
                    --              --Outlined = isSelected,
                    --          }
                    --      end)
                    --  }, Styling = { scope:New "Frame" { Size = UDim2.fromScale(1, 1),
                    --  BackgroundColor3 = Colors.DarkerGray, BackgroundTransparency =
                    --  0.5, }, }, },
                    CalendarContent = scope:StyledBlock({
                        Size = UDim2.fromScale(1, 1),
                        AutomaticSize = Enum.AutomaticSize.None,
                        Padding = UDim.new(0, 16),
                        LayoutOrder = 20,

                        Content = {
                            scope:New "UIPadding" {
                                PaddingLeft = UDim.new(0, 24),
                                PaddingRight = UDim.new(0, 24),
                                PaddingTop = UDim.new(0, 16),
                                PaddingBottom = UDim.new(0, 24)
                            },
                            Header = scope:StyledBlock({
                                Size = UDim2.fromScale(1, 0),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                FillDirection = Enum.FillDirection.Vertical,
                                VerticalAlignment = Enum.VerticalAlignment.Center,

                                Content = {
                                    Title = scope:FlowLabel({
                                        Text = scope:Computed(function(use, scope: typeof(scope))
                                            local name = use(calendarStates.Name)
                                            return `{name} Calendar`
                                        end),
                                        TextSize = 28,
                                        TextGradient = calendarStates.Gradient,
                                        GradientRotation = 0
                                    }),
                                    Description = scope:Computed(function(use, scope: typeof(scope))
                                        if use(calendarStates.HasDescription) then
                                            return scope:StyledTextLabel({
                                                AutomaticSize = Enum.AutomaticSize.XY,
                                                Text = calendarStates.Description,
                                                TextSize = 19,
                                                TextTransparency = 0.35,
                                                FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
                                                LayoutOrder = 10
                                            })
                                        end
                                    end),
                                    DailyTimer = scope:Sizeless({
                                        [Children] = scope:Block({
                                            Size = UDim2.fromOffset(0, 34),
                                            AutomaticSize = Enum.AutomaticSize.X,
                                            Position = UDim2.fromScale(1, 0.5),
                                            AnchorPoint = Vector2.new(1, 0.5),
                                            BackgroundTransparency = 0,
                                            BackgroundColor3 = Colors.DarkerGray,
                                            FillDirection = Enum.FillDirection.Horizontal,
                                            VerticalAlignment = Enum.VerticalAlignment.Center,
                                            Padding = UDim.new(0, 6),
                                            LayoutOrder = 10,

                                            [Children] = {
                                                scope:New "UICorner" {
                                                    CornerRadius = UDim.new(0, 6)
                                                },
                                                scope:New "UIPadding" {
                                                    PaddingLeft = UDim.new(0, 6),
                                                    PaddingRight = UDim.new(0, 12),
                                                    PaddingTop = UDim.new(0, 8),
                                                    PaddingBottom = UDim.new(0, 8)
                                                },
                                                scope:Icon_26px({
                                                    Icon = Images.Icons_26px.Clock,
                                                    ImageTransparency = 0.25
                                                }),
                                                scope:StyledTextLabel({
                                                    AutomaticSize = Enum.AutomaticSize.XY,
                                                    Text = scope:Computed(function(use, scope: typeof(scope))
                                                        local serverTime = use(serverTime) or os.time()
                                                        local resetInterval = use(calendarStates.RewardInterval)
                                                        local timeUntilReset = resetInterval
                                                            - serverTime % resetInterval
                                                        return `Next Reward in {Utils.formatTime(timeUntilReset, 2)}`
                                                    end),
                                                    TextSize = 18,
                                                    TextTransparency = 0.25,
                                                    FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold)
                                                })
                                            }
                                        })
                                    })
                                },
                                Styling = {
                                    scope:DirectionalSpecks({
                                        Size = UDim2.fromScale(0.5, 1),
                                        Position = UDim2.new(),
                                        AnchorPoint = Vector2.zero,
                                        Gradient = calendarStates.Gradient,
                                        Direction = Vector2.new(1, 0),
                                        Count = 8
                                    })
                                }
                            }),
                            scope:Block({
                                Size = UDim2.new(1, 0),
                                AutomaticSize = Enum.AutomaticSize.None,
                                FillDirection = Enum.FillDirection.Horizontal,
                                Padding = UDim.new(0, 16),
                                LayoutOrder = 10,
                                ZIndex = 10,

                                [Children] = {
                                    scope:New "UIFlexItem" {
                                        FlexMode = Enum.UIFlexMode.Fill
                                    },
                                    scope:Block({
                                        Size = UDim2.fromScale(1, 1),
                                        AutomaticSize = Enum.AutomaticSize.None,
                                        FillDirection = Enum.FillDirection.Horizontal,
                                        HorizontalFlex = Enum.UIFlexAlignment.Fill,
                                        VerticalFlex = Enum.UIFlexAlignment.Fill,
                                        Padding = UDim.new(0, 16),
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

                                                local dataValue =
                                                    scope:KeyOf(calendarStates.RewardData, tostring(rewardIndex))

                                                return rewardIndex,
                                                    scope:CalendarReward({
                                                        Size = UDim2.new(0, 200, 0, 0),
                                                        Day = rewardIndex,
                                                        Rewards = rewards,
                                                        Gradient = calendarStates.Gradient,
                                                        Locked = scope:IsEqual(dataValue, nil),
                                                        Claimed = scope:IsEqual(dataValue, true),
                                                        LayoutOrder = rewardIndex,

                                                        [OnEvent("Activated")] = function()
                                                            Actions.ClaimCalendarReward(
                                                                peek(selectedCalendar),
                                                                rewardIndex
                                                            )
                                                        end,

                                                        [Children] = {
                                                            scope:New "UISizeConstraint" {
                                                                MinSize = Vector2.new(200, 0)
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
                                        Locked = scope:IsEqual(
                                            scope:KeyOf(calendarStates.RewardData, tostring(7)),
                                            nil
                                        ),
                                        Claimed = scope:IsEqual(
                                            scope:KeyOf(calendarStates.RewardData, tostring(7)),
                                            true
                                        ),
                                        LayoutOrder = 7,
                                        ZIndex = -10,

                                        [OnEvent("Activated")] = function()
                                            Actions.ClaimCalendarReward(peek(selectedCalendar), 7)
                                        end
                                    })
                                }
                            })
                        },
                        Styling = {
                            scope:RoundFrame({
                                Size = UDim2.fromScale(1, 1),
                                BackgroundTransparency = 0.8,
                                CornerRadius = Constants.CornerRadius.Prompt,
                                CornerPosition = Vector2.new(0.5, 1),

                                [Children] = {
                                    scope:New "UIGradient" {
                                        Color = calendarStates.Gradient,
                                        Transparency = NumberSequence.new(1, 0),
                                        Rotation = 90
                                    }
                                }
                            })
                        },

                        [Children] = {
                            scope:New "UIFlexItem" {
                                FlexMode = Enum.UIFlexMode.Fill
                            }
                        }
                    })
                }
            })
        }
    })
    return scope
end
