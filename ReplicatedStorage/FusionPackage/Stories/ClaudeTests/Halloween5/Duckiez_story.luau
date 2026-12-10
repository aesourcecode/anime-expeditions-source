-- 5.0 Duckiez preview (Claude, 2026-10-28): event page content, pickup toast and the
-- Settings mute row.
local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local UILabs = require(Package.Stories["ui-labs"])
local Utils = require(Package.Utils)
local Children = Fusion.Children
local scoped = Fusion.scoped

local Mock = require(script.Parent.Mock)
local Components = {
    Block = require(Package.Components.Base.Block),
    BlackBlock = require(Package.Components.Base.StyledBlock.Black),
    DarkGrayBlock = require(Package.Components.Base.StyledBlock.DarkGray),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    FlowLabel = require(Package.Components.Labels.FlowLabel),
    PinnedQuest = require(Package.Components.HUD.PinnedObjectives.Quest),
    Setting = require(Package.Components.Menu.Settings.Setting),
    QuestDataProcessor = require(Package.Components.Processors.QuestData),
    DuckiezContent = require(script.Parent.DuckiezContent),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    ViewportGui = require(Package.Components.Base.ViewportGui),
    EventProcessor = require(Package.Components.Processors.Event),
    EventNavigation = require(Package.Components.Menu.EventView.EventNavigation),
    CreatorSpotlightLayout = require(Package.Components.Menu.EventView.Layouts.CreatorSpotlight),
    TooltipController = require(Package.Components.Tooltips.TooltipController)
}

const GRADIENT = Colors.Gradients.Yellow
const EVENT_ID = "CreatorSpotlight"
const EventBackgrounds = Package.Components.Menu.EventView.Backgrounds

return {
    fusion = Fusion,
    controls = {
        View = UILabs.Choose({ "Event Page", "Event View", "Pickup Toast", "Settings Row" }, 1),
        Ducks = UILabs.Slider(34, 0, 60, 1)
    },
    story = function(props)
        local scope = scoped(Fusion, State, Components)
        local muted = scope:Value(false)

        scope:New "Frame" {
            Size = UDim2.fromScale(1, 1),
            BackgroundTransparency = 1,
            Parent = props.target,

            [Children] = scope:Computed(function(use, scope: typeof(scope))
                local view = use(props.controls.View)
                local ducks = use(props.controls.Ducks)

                if view == "Event Page" then
                    -- Stand-in for EventView's right page: its real background is a
                    -- ViewportGui, which previews can't use.
                    local deviceScale = scope:DeviceScale()
                    return {
                        Backdrop = scope:New "Frame" {
                            Size = UDim2.fromScale(1, 1),
                            BackgroundColor3 = Colors.Black,
                            BackgroundTransparency = 0.15,

                            [Children] = scope:New "Frame" {
                                Size = UDim2.fromScale(1, 1),
                                BackgroundTransparency = 0.6,

                                [Children] = scope:New "UIGradient" {
                                    Color = GRADIENT,
                                    Transparency = NumberSequence.new(1, 0),
                                    Rotation = 90
                                }
                            }
                        },
                        -- Authored at 1920x1009 and scaled down, so the unscaled size is
                        -- the viewport divided by the scale
                        Page = scope:Block({
                            Size = scope:Computed(function(use)
                                local scale = use(deviceScale)
                                return UDim2.fromScale(1 / scale, 1 / scale)
                            end),
                            AutomaticSize = Enum.AutomaticSize.None,
                            HorizontalAlignment = Enum.HorizontalAlignment.Right,
                            Padding = UDim.new(0, 24),

                            [Children] = {
                                scope:New "UIScale" {
                                    Scale = deviceScale
                                },
                                scope:New "UIPadding" {
                                    PaddingTop = UDim.new(0, 64),
                                    PaddingBottom = UDim.new(0, 48),
                                    PaddingLeft = UDim.new(0, 48),
                                    PaddingRight = UDim.new(0, 48)
                                },
                                Header = scope:Block({
                                    Size = UDim2.fromScale(1, 0),
                                    AutomaticSize = Enum.AutomaticSize.Y,
                                    HorizontalAlignment = Enum.HorizontalAlignment.Right,
                                    Padding = UDim.new(0, -2),

                                    [Children] = {
                                        scope:FlowLabel({
                                            Text = "Creator Spotlight",
                                            TextSize = 36,
                                            TextGradient = GRADIENT,
                                            TextXAlignment = Enum.TextXAlignment.Right,
                                            HorizontalAlignment = Enum.HorizontalAlignment.Right,
                                            FontFace = Font.fromId(12187371840, Enum.FontWeight.ExtraBold),
                                            LineJoinMode = Enum.LineJoinMode.Miter
                                        }),
                                        scope:StyledTextLabel({
                                            AutomaticSize = Enum.AutomaticSize.XY,
                                            Text = "Duckiez",
                                            TextSize = 64,
                                            TextXAlignment = Enum.TextXAlignment.Right,
                                            LayoutOrder = 10
                                        })
                                    }
                                }),
                                Content = scope:Block({
                                    Size = UDim2.fromScale(1, 0),
                                    AutomaticSize = Enum.AutomaticSize.None,
                                    HorizontalAlignment = Enum.HorizontalAlignment.Right,
                                    LayoutOrder = 10,

                                    [Children] = {
                                        scope:New "UIFlexItem" {
                                            FlexMode = Enum.UIFlexMode.Fill
                                        },
                                        scope:New "UISizeConstraint" {
                                            MaxSize = Vector2.new(880, math.huge)
                                        },
                                        scope:DuckiezContent({
                                            Gradient = GRADIENT,
                                            Ducks = ducks,
                                            ClaimedTiers = { [1] = true },
                                            Muted = muted
                                        })
                                    }
                                })
                            }
                        })
                    }
                elseif view == "Event View" then
                    -- The real EventView shell (navigation, CreatorSpotlight layout and
                    -- its backgrounds) with Duckiez in the Content slot. EventView picks
                    -- content modules by name from its Content folder, so the shell is
                    -- composed here the same way.
                    local selectedEvent = scope:Value(EVENT_ID)
                    local spotlightStates = scope:EventProcessor({
                        EventId = selectedEvent
                    })
                    -- Duckiez overrides on the existing spotlight event: no stage, shop
                    -- or featured avatar yet
                    local eventStates = Utils.merge(spotlightStates, {
                        Info = scope:Computed(function(use)
                            return setmetatable({ CreatorName = "Duckiez" }, { __index = use(spotlightStates.Info) })
                        end),
                        Gradient = GRADIENT,
                        ActiveGradient = GRADIENT,
                        IsActive = true,
                        IsInactive = false,
                        TimerText = `Ends in {Utils.formatTime(Mock.DuckiezEndsIn, 2, "Short")}`,
                        Model = scope:Value(nil),
                        HasModel = false,
                        HasDescriptions = false,
                        HasFooter = false,
                        HasSubFooter = false
                    })

                    -- Background, as EventPage mounts it
                    scope:ViewportGui({
                        Transparency = 0,
                        LightInfluence = 0,
                        Distance = 20,
                        ZOffset = -10,

                        [Children] = scope:Computed(function(use, scope: typeof(scope))
                            local backgroundName = use(eventStates.Background) or "Default"
                            local moduleScript = EventBackgrounds:FindFirstChild(backgroundName)
                                or EventBackgrounds.Default
                            return require(moduleScript)(scope, {
                                EventStates = eventStates
                            })
                        end)
                    })

                    return scope:Block({
                        Size = UDim2.fromScale(1, 1),
                        AutomaticSize = Enum.AutomaticSize.None,

                        [Children] = scope:StyledBlock({
                            Size = UDim2.fromScale(1, 1),
                            AutomaticSize = Enum.AutomaticSize.None,
                            FillDirection = Enum.FillDirection.Horizontal,

                            Content = {
                                Left = scope:EventNavigation({
                                    SelectedEvent = selectedEvent,
                                    EventStates = eventStates
                                }),
                                scope:CreatorSpotlightLayout({
                                    EventStates = eventStates,
                                    Content = scope:DuckiezContent({
                                        Gradient = GRADIENT,
                                        Ducks = ducks,
                                        ClaimedTiers = { [1] = true },
                                        Muted = muted
                                    })
                                })
                            },
                            [Children] = {
                                scope:New "UIScale" {
                                    Scale = scope:DeviceScale()
                                },
                                scope:New "UIFlexItem" {
                                    FlexMode = Enum.UIFlexMode.Fill
                                }
                            }
                        })
                    })
                elseif view == "Pickup Toast" then
                    -- Pops on each pickup: the pinned-quest HUD row for the next
                    -- unclaimed tier.
                    local tier = 1
                    for index, info in Mock.DuckTiers do
                        tier = index
                        if ducks < info.Goal then
                            break
                        end
                    end
                    -- A pickup toast can't be unpinned, so the row's pin button is hidden
                    local questStates = Utils.merge(
                        scope:QuestDataProcessor({
                            Category = "CreatorSpotlight",
                            Quest = `Duckiez{tier}`,
                            Info = Mock.DuckQuestInfo(tier),
                            Data = Mock.DuckQuestData(tier, ducks)
                        }),
                        { PinDisabled = true }
                    )
                    return scope:BlackBlock({
                        Size = UDim2.fromOffset(360, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        Position = UDim2.new(0.5, 0, 0, 96),
                        AnchorPoint = Vector2.new(0.5, 0),
                        HorizontalAlignment = Enum.HorizontalAlignment.Center,
                        Gradient = GRADIENT,
                        Padding = UDim.new(0, 4),

                        Content = {
                            scope:New "UIPadding" {
                                PaddingTop = UDim.new(0, 12),
                                PaddingBottom = UDim.new(0, 8),
                                PaddingLeft = UDim.new(0, 8),
                                PaddingRight = UDim.new(0, 8)
                            },
                            scope:GlowTextLabel({
                                AutomaticSize = Enum.AutomaticSize.XY,
                                Text = "Duckie Found!",
                                TextSize = 28,
                                TextGradient = GRADIENT,
                                TextXAlignment = Enum.TextXAlignment.Center
                            }),
                            scope:PinnedQuest({
                                QuestStates = questStates,
                                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                OnUnpin = function() end,
                                LayoutOrder = 10
                            })
                        },
                        [Children] = scope:New "UIScale" {
                            Scale = scope:DeviceScale()
                        }
                    })
                else
                    -- Settings > Audio row (same component the Settings menu renders)
                    return scope:DarkGrayBlock({
                        Size = UDim2.fromOffset(720, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        Position = UDim2.fromScale(0.5, 0.5),
                        AnchorPoint = Vector2.new(0.5, 0.5),
                        Padding = UDim.new(0, 8),

                        Content = {
                            scope:New "UIPadding" {
                                PaddingTop = UDim.new(0, 12),
                                PaddingBottom = UDim.new(0, 12),
                                PaddingLeft = UDim.new(0, 12),
                                PaddingRight = UDim.new(0, 12)
                            },
                            scope:Setting({
                                Size = UDim2.new(1, 0, 0, 80),
                                SettingStates = {
                                    Name = "Mute Duck Quacks",
                                    Description = "Hidden duckies quack when you're close. Turn this on to silence them.",
                                    InputType = "Toggle",
                                    Value = muted
                                },
                                OnChange = function(value: boolean)
                                    muted:set(value)
                                end
                            })
                        },
                        [Children] = scope:New "UIScale" {
                            Scale = scope:DeviceScale()
                        }
                    })
                end
            end)
        }
        scope:TooltipController({})

        return function()
            scope:doCleanup()
        end
    end
}
