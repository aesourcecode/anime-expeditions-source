local StarterGui = game:GetService("StarterGui")

local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local StyledBlock = require(Package.Components.Base.StyledBlock)
local Components = {
    Slot = require(Package.Components.Base.Slot),
    Frame = require(Package.Components.Base.Frame),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    DarkGrayButton = require(Package.Components.Base.Button.DarkGrayButton),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    ShadowTextLabel = require(Package.Components.Base.StyledTextLabel.Shadow),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    BlackBlock = require(Package.Components.Base.StyledBlock.Black),
    ThemedBlock = require(Package.Components.Base.StyledBlock.Themed),
    Menu = require(Package.Components.Base.Menu),
    Image = require(Package.Components.Base.Image),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    VirtualScroller = require(Package.Components.Base.VirtualScroller),
    ScreenFooter = require(Package.Components.Base.ScreenFooter),
    MenuHeader = require(Package.Components.Base.Menu.Header),
    ModelDisplay = require(Package.Components.Base.ModelDisplay),
    ViewportGui = require(Package.Components.Base.ViewportGui),
    DirectionalSpecks = require(Package.Components.Effects.DirectionalSpecks),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    GradientShine = require(Package.Components.Effects.GradientShine),
    Shine = require(Package.Components.Effects.Shine),
    ScreenRays = require(Package.Components.Decals.ScreenRays),
    FlowLabel = require(Package.Components.Labels.FlowLabel),
    StyledIconLabel = require(Package.Components.Labels.StyledIconLabel),
    ShinyIconLabel = require(Package.Components.Labels.StyledIconLabel.Shiny),
    LimitedIconLabel = require(Package.Components.Labels.StyledIconLabel.Limited),
    SkyBackground = require(Package.Components.Menu.MapSelection.Background),
    MapButton = require(Package.Components.Menu.MapSelection.MapButton),
    RewardPreview = require(Package.Components.Menu.MapSelection.RewardPreview),
    EntryMenu = require(Package.Components.Menu.MapSelection.EntryMenu),
    TournamentLeaderboard = require(Package.Components.Menu.Tournament.Leaderboard),
    Header = require(Package.Components.Prompts.Dialogue.Header),
    QueueDataProcessor = require(Package.Components.Processors.QueueData),
    TournamentProcessor = require(Package.Components.Processors.Tournament),
    UnitProcessor = require(Package.Components.Processors.Asset.Unit),
    ModeButton = require(Package.Components.Menu.TowerOfGod.ModeButton)
}

type Properties = StyledBlock.Properties & {
    Page: Fusion.UsedAs<string>?,
    SelectedMap: Fusion.Value<string>?,
    Gamemode: Fusion.UsedAs<string>?,
    UIScale: Fusion.UsedAs<number>?,

    OnClose: (() -> ())?,
    [any]: any
}
local DefaultProperties: Properties = {
    Size = UDim2.fromScale(1, 1),
    AutomaticSize = Enum.AutomaticSize.None,
    Gamemode = "TowerOfGod",
    Theme = "Outlined",
    Page = "Entry",
    Active = true
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local menuStates = {
        SelectedPage = scope:Value(peek(props.Page) or DefaultProperties.Page),
        SelectedFloor = scope:Value(),
        SelectedMode = scope:Value("Normal"),
        SelectedSeason = scope:Value()
    }
    local hasSelectedFloor = scope:IsValid(menuStates.SelectedFloor)
    local tournamentStates = scope:TournamentProcessor({
        TournamentId = scope:Switch(menuStates.SelectedMode)({
            Default = "TowerOfGod",
            Traitless = "TowerOfGod_Traitless"
        })
    })
    local mapStates = scope:QueueDataProcessor({
        Gamemode = props.Gamemode,
        Floor = menuStates.SelectedFloor,
        Mode = menuStates.SelectedMode,
        TournamentId = scope:Switch(menuStates.SelectedMode)({
            Default = "TowerOfGod",
            Traitless = "TowerOfGod_Traitless"
        })
    })

    local pageConstructor = scope:ChildOf(script, menuStates.SelectedPage)
    menuStates.SelectedSeason:set(peek(tournamentStates.CurrentSeason))

    -- If mode swapped while entry menu open, constrain to highest floor unlocked
    scope:Observer(menuStates.SelectedMode):onChange(function()
        local selectedFloor = peek(menuStates.SelectedFloor)
        if not selectedFloor then
            return
        end

        local clearedFloor = peek(tournamentStates.HighestScore) or 0
        local currentFloor = clearedFloor + 1
        if selectedFloor > currentFloor then
            menuStates.SelectedFloor:set(currentFloor)
        end
    end)

    -- Styling
    local intro = scope:Intro(6)
    local deviceScale = scope:Fallback(props.UIScale, scope:DeviceScale())

    local gradient = mapStates.GamemodeGradient
    local skyGradient = scope:Computed(function(use)
        local gradient = use(gradient)
        local keypoint = gradient.Keypoints[3] or gradient.Keypoints[2]
        return ColorSequence.new(keypoint.Value:Lerp(Colors.Black, 0.5))
    end)

    Actions.ToggleTopBar(false)
    StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Chat, false)

    table.insert(scope, function()
        Actions.ToggleTopBar(true)
        StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Chat, true)
    end)

    scope:Observer(menuStates.SelectedPage):onChange(function()
        intro:setPosition(0)
    end)

    scope:ViewportGui({
        Transparency = 0,
        LightInfluence = 0,
        Distance = 5,
        ZOffset = -10,

        [Children] = {
            scope:Block({
                Size = UDim2.fromScale(1, 1),
                AutomaticSize = Enum.AutomaticSize.None,

                [Children] = {
                    scope:StyledBlock({
                        Size = UDim2.fromScale(1, 1),
                        AutomaticSize = Enum.AutomaticSize.None,

                        Styling = {
                            scope:New "UIPadding" {
                                PaddingLeft = scope:InsetPadding("Left", UDim.new(0, 368), false)
                            },
                            scope:SkyBackground({
                                Gradient = skyGradient
                            }),
                            scope:Frame({
                                Size = UDim2.fromScale(1, 1),
                                BackgroundTransparency = 0.5,
                                BackgroundColor3 = Colors.Black,
                                ZIndex = 10,

                                [Children] = scope:New "UIGradient" {
                                    Transparency = NumberSequence.new(1, 0),
                                    Rotation = 90
                                }
                            }),
                            scope:Image({
                                Size = UDim2.fromScale(1, 1),
                                Image = Images.VignetteOverlay,
                                ImageColor3 = Colors.Black,
                                ZIndex = 10
                            })
                        },
                        [Children] = {
                            scope:New "UIFlexItem" {
                                FlexMode = Enum.UIFlexMode.Fill,
                                ItemLineAlignment = Enum.ItemLineAlignment.Stretch
                            },
                            scope:New "UIScale" {
                                Scale = deviceScale
                            }
                        }
                    })
                }
            })
        }
    })

    return scope:Block(Utils.merge(props, {
        [Children] = {
            props[Children],

            scope:StyledBlock(Utils.merge(props, {
                Size = UDim2.fromScale(1, 1),
                AutomaticSize = Enum.AutomaticSize.None,
                FillDirection = Enum.FillDirection.Horizontal,
                Active = false,

                Content = {
                    props.Content,

                    Modes = scope:ThemedBlock({
                        Size = UDim2.fromScale(0, 1),
                        AutomaticSize = Enum.AutomaticSize.X,
                        Padding = UDim.new(0, 12),
                        Theme = "DarkGray",
                        StrokeTransparency = 0.5,
                        LineJoinMode = Enum.LineJoinMode.Miter,
                        CornerRadius = UDim.new(),

                        Content = {
                            scope:New "UIPadding" {
                                PaddingRight = UDim.new(0, 16),
                                PaddingLeft = scope:InsetPadding("Left", UDim.new(0, 16), true),
                                PaddingTop = scope:InsetPadding("Top", UDim.new(0, 16), true),
                                PaddingBottom = scope:InsetPadding("Bottom", UDim.new(0, 16), true)
                            },
                            Header = scope:Frame({
                                Size = UDim2.fromScale(1, 0),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                ZIndex = 10,

                                [Children] = scope:Header({
                                    Text = mapStates.GamemodeDisplayName,
                                    Gradient = gradient
                                })
                            }),
                            scope:ThemedBlock({
                                Size = UDim2.fromScale(0, 1),
                                AutomaticSize = Enum.AutomaticSize.X,
                                Padding = UDim.new(0, 12),
                                Theme = "Black",
                                LayoutOrder = 10,

                                Content = {
                                    scope:New "UIPadding" {
                                        PaddingRight = UDim.new(0, 12),
                                        PaddingLeft = UDim.new(0, 12),
                                        PaddingTop = UDim.new(0, 12),
                                        PaddingBottom = UDim.new(0, 12)
                                    },
                                    scope:ForPairs(
                                        { "Normal", "Traitless" },
                                        function(use, scope: typeof(scope), index: number, mode: string)
                                            return index,
                                                scope:ModeButton({
                                                    Size = UDim2.new(0, 320, 0, 200),
                                                    Mode = mode,
                                                    Selected = scope:IsEqual(menuStates.SelectedMode, mode),
                                                    LayoutOrder = index,

                                                    [OnEvent("Activated")] = function()
                                                        menuStates.SelectedMode:set(mode)
                                                    end

                                                    -- [Children] = scope:New "UIFlexItem"
                                                    -- { FlexMode = Enum.UIFlexMode.Fill,
                                                    -- },
                                                })
                                        end
                                    )
                                },
                                [Children] = scope:New "UIFlexItem" {
                                    FlexMode = Enum.UIFlexMode.Fill
                                }
                            }),
                            Footer = scope:Block({
                                AutomaticSize = Enum.AutomaticSize.Y,
                                FillDirection = Enum.FillDirection.Horizontal,
                                Padding = UDim.new(0, 12),
                                LayoutOrder = 100,

                                [Children] = {
                                    scope:New "UIFlexItem" {
                                        ItemLineAlignment = Enum.ItemLineAlignment.Stretch
                                    },
                                    scope:PrimaryButton({
                                        Size = UDim2.fromOffset(0, 72),
                                        Color = Colors.Gray,
                                        Text = "Back",
                                        TextSize = 24,

                                        [OnEvent("Activated")] = props.OnClose,

                                        [Children] = scope:New "UIFlexItem" {
                                            FlexMode = Enum.UIFlexMode.Custom,
                                            GrowRatio = 5
                                        }
                                    })
                                }
                            })
                        }
                    }),
                    Page = scope:StyledBlock({
                        Size = UDim2.fromScale(1, 1),
                        AutomaticSize = Enum.AutomaticSize.None,
                        LayoutOrder = 10,

                        Content = {
                            Pages = scope:ThemedBlock({
                                Size = UDim2.fromScale(1, 0),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                FillDirection = Enum.FillDirection.Horizontal,
                                HorizontalFlex = Enum.UIFlexAlignment.Fill,
                                Padding = UDim.new(0, 12),
                                Theme = "Black",
                                StrokeTransparency = 0.5,
                                LineJoinMode = Enum.LineJoinMode.Miter,
                                CornerRadius = UDim.new(),
                                ZIndex = 10,

                                Content = {
                                    scope:New "UIPadding" {
                                        PaddingLeft = UDim.new(0, 64),
                                        PaddingRight = scope:InsetPadding("Right", UDim.new(0, 64), true),
                                        PaddingTop = scope:InsetPadding("Top", UDim.new(0, 16), true),
                                        PaddingBottom = scope:InsetPadding("Bottom", UDim.new(0, 16), true)
                                    },
                                    scope:ForPairs(
                                        { "Entry", "Rewards", "Leaderboard" },
                                        function(use, scope: typeof(scope), index: number, page: string)
                                            local isSelected = scope:IsEqual(menuStates.SelectedPage, page)
                                            return index,
                                                scope:DarkGrayButton({
                                                    Size = UDim2.new(1, 0, 0, 56),
                                                    Text = page,
                                                    TextSize = 22,
                                                    Icon = scope:Switch(page)({
                                                        Default = Images.Icons_26px.DualSwords,
                                                        Leaderboard = Images.Icons_26px.Trophy,
                                                        Rewards = Images.Icons_26px.Gift
                                                    }),
                                                    Gradient = gradient,
                                                    Selected = isSelected,
                                                    Outlined = isSelected,
                                                    LayoutOrder = index,

                                                    [OnEvent("Activated")] = function()
                                                        menuStates.SelectedPage:set(page)
                                                    end,

                                                    [Children] = scope:New "UISizeConstraint" {
                                                        MaxSize = Vector2.new(240, math.huge)
                                                    }
                                                })
                                        end
                                    )
                                }
                            }),
                            PageContent = scope:Construct(
                                pageConstructor,
                                Utils.merge(props, {
                                    MenuStates = menuStates,
                                    TournamentStates = tournamentStates,
                                    Gradient = gradient,
                                    Intro = intro,
                                    UIScale = deviceScale,
                                    LayoutOrder = 10
                                })
                            )
                        },
                        Styling = {
                            scope:DirectionalSpecks({
                                Gradient = gradient,
                                Direction = -Vector2.yAxis,
                                Count = 24,
                                ClipsDescendants = true,
                                ZIndex = 100
                            })
                        },
                        Overlay = {
                            Transition = scope:New "Frame" {
                                Size = UDim2.fromScale(1, 1),
                                BackgroundColor3 = Colors.Black,
                                BackgroundTransparency = intro,
                                ZIndex = 1000
                            }
                        },
                        [Children] = scope:New "UIFlexItem" {
                            FlexMode = Enum.UIFlexMode.Fill
                        }
                    })
                },
                Overlay = {
                    Menu = scope:New "Frame" {
                        Size = UDim2.fromScale(1, 1),
                        BackgroundTransparency = scope:Spring(
                            scope:Computed(function(use, scope: typeof(scope))
                                return if use(hasSelectedFloor) then 0.35 else 1
                            end),
                            12
                        ),
                        BackgroundColor3 = Colors.Black,
                        ZIndex = 10000,

                        [Children] = {
                            scope:Computed(function(use, scope: typeof(scope))
                                if use(hasSelectedFloor) then
                                    return scope:EntryMenu(Utils.merge(props, {
                                        Size = UDim2.fromOffset(1200, 720),
                                        MapStates = mapStates,
                                        DeviceScale = 1,
                                        OnClose = function()
                                            menuStates.SelectedFloor:set(nil)
                                        end
                                    }))
                                end
                            end)
                        }
                    }
                },
                [Children] = {
                    scope:New "UIScale" {
                        Scale = deviceScale
                    },
                    scope:New "UIFlexItem" {
                        FlexMode = Enum.UIFlexMode.Fill
                    }
                }
            }))
        }
    }))
end
