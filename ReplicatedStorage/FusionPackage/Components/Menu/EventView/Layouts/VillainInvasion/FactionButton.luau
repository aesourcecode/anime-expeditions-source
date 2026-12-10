local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local peek = Fusion.peek
local innerScope = Fusion.innerScope

local ButtonBase = require(Package.Components.Base.Button)
local EventProcessor = require(Package.Components.Processors.Event)
local Components = {
    ButtonBase = require(Package.Components.Base.Button),
    ModelDisplay = require(Package.Components.Base.ModelDisplay),
    Sizeless = require(Package.Components.Base.Sizeless),
    Stroke = require(Package.Components.Base.Stroke),
    HoverStroke = require(Package.Components.Base.Stroke.Hover),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    VirtualScroller = require(Package.Components.Base.VirtualScroller),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    ShadowTextLabel = require(Package.Components.Base.StyledTextLabel.Shadow),
    EnemyModifierIcon = require(Package.Components.Icons.EnemyModifier),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    FlowLabel = require(Package.Components.Labels.FlowLabel),
    SparkleDecal = require(Package.Components.Decals.Sparkle),
    CrowDecal = require(Package.Components.Decals.CrowDecal),
    ShineDecal = require(Package.Components.Decals.ShineDecal),
    Shine = require(Package.Components.Effects.Shine),
    DirectionalSpecks = require(Package.Components.Effects.DirectionalSpecks),
    Chain = require(Package.Components.Effects.ScrollingBase.Chain),
    ShineSwipeGradient = require(Package.Components.Effects.ShineSwipeGradient),
    ShineSwipe = require(Package.Components.Effects.ShineSwipe),
    UnitProcessor = require(Package.Components.Processors.Asset.Unit),
    FactionIcon = require(Package.Components.Menu.EventView.Layouts.VillainInvasion.FactionIcon)
}

type Properties = ButtonBase.Properties & {
    Faction: Fusion.UsedAs<string>?,
    Selected: Fusion.UsedAs<boolean>?,
    EventStates: EventProcessor.State,
    HorizontalAlignment: Fusion.UsedAs<Enum.HorizontalAlignment>?,
    VerticalAlignment: Fusion.UsedAs<Enum.VerticalAlignment>?
}
local DefaultProperties: Properties = {
    Size = UDim2.fromScale(0.5, 0.5),
    Position = UDim2.new(),
    AnchorPoint = Vector2.zero,
    DisableScaling = true,

    HorizontalAlignment = Enum.HorizontalAlignment.Right,
    VerticalAlignment = Enum.VerticalAlignment.Bottom
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local eventStates: EventProcessor.State = props.EventStates

    local gamemodeInfo = Dependencies.Information.Maps.MapData.VillainInvasion.VillainInvasion.Information
    local enemyModifiers = scope:KeyOf(gamemodeInfo, "Factions", props.Faction, "EnemyModifiers")

    local description = scope:Switch(props.Faction)({
        Tartaros = "Elites and bosses will periodically kill a nearby basic enemy, triggering 5 seconds of regeneration.",
        Sword = "Enemies killed without an active DoT effect respawn at base, up to 2 times.",
        Death = "Elites occasionally grant other enemies a permanent speed buff, removable with Slow effects.",
        Dawn = "Enemies spawned from Cloners and Summoners have 99% reduced HP, but gain 3 shield."
    })
    local featuredUnit = scope:Switch(props.Faction)({
        Tartaros = "Zeref",
        Sword = "Grimmjow",
        Death = "Judar",
        Dawn = "Itachi"
    })
    local unitStates = scope:UnitProcessor({
        Asset = featuredUnit
    })

    -- Styling
    local _intro = scope:Intro(6)
    local button = scope:Value()
    local styling = scope:Value()
    local buttonStates = scope:ButtonStates(button, 30, 1)

    local transparency = scope:Switch(props.Selected)({
        Default = 0.5,
        [true] = 0
    })
    local gradient = scope:Switch(props.Selected)({
        Default = Colors.Gradients.Grey,
        [true] = scope:Switch(props.Faction)({
            Tartaros = Colors.Gradients.Green,
            Sword = Colors.Gradients.BrightBlue,
            Death = Colors.Gradients.BrightPurple,
            Dawn = Colors.Gradients.Light
        })
    })

    -- Functions
    local function shine()
        scope:ShineSwipe({
            Size = UDim2.fromScale(1, 1),
            BackgroundTransparency = 0.5,
            Gradient = gradient,
            Lifetime = 1,
            Rotation = -90,
            ZIndex = 5,
            Parent = styling
        })
    end
    scope:Observer(buttonStates.Hovering):onChange(function()
        if not peek(buttonStates.Hovering) then
            return
        end
        shine()
    end)
    scope:Observer(buttonStates.Pressing):onChange(function()
        if not peek(buttonStates.Pressing) then
            return
        end
        shine()
    end)

    return button:set(scope:ButtonBase(Utils.merge(props, {
        Content = scope:StyledBlock({
            Size = UDim2.fromScale(1, 1),
            AutomaticSize = Enum.AutomaticSize.None,

            Content = {
                props.Content,

                scope:New "Frame" {
                    Size = UDim2.fromScale(1, 1),
                    BackgroundTransparency = 1,

                    [Children] = {
                        scope:Block({
                            Size = UDim2.fromScale(1, 1),
                            AutomaticSize = Enum.AutomaticSize.None,
                            Position = UDim2.fromScale(0.5, 1),
                            AnchorPoint = Vector2.new(0.5, 1),
                            Rotation = scope:Lerp(0, -6, buttonStates.HoverSpring),
                            HorizontalAlignment = props.HorizontalAlignment,
                            VerticalAlignment = Enum.VerticalAlignment.Bottom,
                            Padding = UDim.new(0, 6),

                            [Children] = {
                                scope:New "UIScale" {
                                    Scale = scope:Switch(buttonStates.Hovering)({
                                        [false] = 1,
                                        [true] = 1.2
                                    })
                                },
                                scope:New "UIPadding" {
                                    PaddingLeft = scope:Switch(props.HorizontalAlignment)({
                                        [Enum.HorizontalAlignment.Left] = UDim.new(0, 32),
                                        [Enum.HorizontalAlignment.Right] = UDim.new(0, 96)
                                    }),
                                    PaddingRight = scope:Switch(props.HorizontalAlignment)({
                                        [Enum.HorizontalAlignment.Left] = UDim.new(0, 96),
                                        [Enum.HorizontalAlignment.Right] = UDim.new(0, 32)
                                    }),
                                    PaddingTop = UDim.new(0, 8),
                                    PaddingBottom = UDim.new(0, 32)
                                },
                                scope:Block({
                                    Size = UDim2.fromScale(1, 0),
                                    AutomaticSize = Enum.AutomaticSize.Y,
                                    FillDirection = Enum.FillDirection.Horizontal,
                                    HorizontalAlignment = props.HorizontalAlignment,

                                    [Children] = {
                                        scope:StyledBlock({
                                            AutomaticSize = Enum.AutomaticSize.XY,
                                            FillDirection = Enum.FillDirection.Horizontal,
                                            HorizontalAlignment = props.HorizontalAlignment,
                                            VerticalAlignment = Enum.VerticalAlignment.Center,
                                            Padding = UDim.new(0, 8),

                                            Content = {
                                                scope:New "UIPadding" {
                                                    PaddingLeft = UDim.new(0, 32),
                                                    PaddingRight = UDim.new(0, 32),
                                                    PaddingTop = UDim.new(0, 4),
                                                    PaddingBottom = UDim.new(0, 4)
                                                },
                                                scope:GlowTextLabel({
                                                    AutomaticSize = Enum.AutomaticSize.XY,
                                                    Text = props.Faction,
                                                    TextSize = 40,
                                                    TextGradient = gradient,
                                                    GradientRotation = 90
                                                })
                                                -- Selected = scope:Computed(function(use,
                                                -- scope: typeof(scope)) if
                                                -- use(props.Selected) then return
                                                -- scope:Icon_26px { Size =
                                                -- UDim2.fromOffset(32, 32), Icon =
                                                -- Images.Icons_26px.Check, ImageGradient =
                                                -- gradient, GradientRotation = 90,
                                                -- LayoutOrder =
                                                -- scope:Switch(props.HorizontalAlignment)
                                                -- { [Enum.HorizontalAlignment.Left] =
                                                -- -10, [Enum.HorizontalAlignment.Right] =
                                                -- 10, }, } end end),
                                            },
                                            Styling = {
                                                scope:New "Frame" {
                                                    Size = UDim2.fromScale(1, 1),
                                                    BackgroundColor3 = Colors.Black,
                                                    BackgroundTransparency = scope:Lerp(
                                                        0.25,
                                                        0,
                                                        buttonStates.HoverSpring
                                                    ),

                                                    [Children] = scope:New "UIGradient" {
                                                        Transparency = NumberSequence.new({
                                                            NumberSequenceKeypoint.new(0, 1),
                                                            NumberSequenceKeypoint.new(0.2, 0),
                                                            NumberSequenceKeypoint.new(0.8, 0),
                                                            NumberSequenceKeypoint.new(1, 1)
                                                        })
                                                    }
                                                }
                                            }
                                        }),
                                        scope:ForPairs(
                                            scope:StableKeys(enemyModifiers),
                                            function(use, scope: typeof(scope), index: number)
                                                local enemyModifier = scope:KeyOf(enemyModifiers, index)

                                                return index,
                                                    scope:EnemyModifierIcon({
                                                        Modifier = enemyModifier,
                                                        HasTooltip = true,
                                                        LayoutOrder = scope:Switch(props.HorizontalAlignment)({
                                                            [Enum.HorizontalAlignment.Left] = index,
                                                            [Enum.HorizontalAlignment.Right] = -index
                                                        })
                                                    })
                                            end
                                        )
                                    }
                                }),
                                scope:ShadowTextLabel({
                                    Size = UDim2.fromScale(1, 0),
                                    AutomaticSize = Enum.AutomaticSize.Y,
                                    Text = description,
                                    TextSize = 22,
                                    TextTransparency = transparency,
                                    TextXAlignment = scope:Switch(props.HorizontalAlignment)({
                                        [Enum.HorizontalAlignment.Left] = Enum.TextXAlignment.Left,
                                        [Enum.HorizontalAlignment.Right] = Enum.TextXAlignment.Right
                                    }),
                                    TextWrapped = true,
                                    FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold)
                                })
                            }
                        })
                    }
                }
            },
            Styling = {
                props.Styling,

                styling:set(scope:New "Frame" {
                    Size = scope:Lerp(UDim2.fromScale(1, 1), UDim2.new(1, 32, 1, 32), buttonStates.Spring),
                    Position = UDim2.fromScale(0.5, 0.5),
                    AnchorPoint = Vector2.new(0.5, 0.5),
                    BackgroundColor3 = Colors.Black,

                    [Children] = {
                        scope:New "Frame" {
                            Size = UDim2.fromScale(1, 1),
                            BackgroundTransparency = scope:Lerp(0.5, 0.25, buttonStates.HoverSpring),
                            ZIndex = -100,

                            [Children] = scope:New "UIGradient" {
                                Color = gradient,
                                Transparency = NumberSequence.new(1, 0),
                                Rotation = 90
                            }
                        },
                        scope:HoverStroke({
                            Hovering = buttonStates.Hovering
                        }),
                        scope:Stroke({
                            Thickness = 2,
                            LineJoinMode = Enum.LineJoinMode.Miter,
                            ZIndex = 10
                        }),
                        scope:Stroke({
                            Thickness = 4,
                            Inset = 4,
                            Transparency = 0.75,
                            LineJoinMode = Enum.LineJoinMode.Miter,
                            ZIndex = 10
                        }),
                        scope:ShineDecal({
                            Size = UDim2.fromScale(1, 1),

                            [Children] = scope:New "UIGradient" {
                                Color = scope:Output(Utils.overlay, gradient),
                                Transparency = NumberSequence.new(1, 0),
                                Rotation = 90
                            }
                        }),
                        scope:ModelDisplay({
                            Size = scope:Lerp(UDim2.fromScale(1, 1), UDim2.fromScale(1, 1.2), buttonStates.HoverSpring),
                            Position = UDim2.fromScale(0.5, 1),
                            AnchorPoint = Vector2.new(0.5, 1),
                            Rotation = scope:Lerp(0, -3, buttonStates.HoverSpring),
                            Model = unitStates.Model,
                            ImageTransparency = transparency,
                            ShadowTransparency = 0,
                            CameraDistance = scope:Lerp(7, 7, buttonStates.Spring),
                            CameraOffset = Vector3.new(0, 1.25, 0),
                            ZIndex = 10
                        }),
                        scope:ModelDisplay({
                            Size = UDim2.fromScale(1, 1),
                            Rotation = scope:Lerp(0, -3, buttonStates.HoverSpring),
                            Model = unitStates.Model,
                            CameraDistance = 5.5,
                            CameraOffset = Vector3.new(-0.25, 0.75, 0),
                            ImageTransparency = 1,
                            ShadowTransparency = 0.75,
                            ZIndex = 5
                        }),
                        scope:FactionIcon({
                            Size = UDim2.fromOffset(100, 100),
                            Position = scope:Switch(props.HorizontalAlignment)({
                                [Enum.HorizontalAlignment.Left] = UDim2.new(0, 16, 0, 16),
                                [Enum.HorizontalAlignment.Right] = UDim2.new(1, -16, 0, 16)
                            }),
                            AnchorPoint = scope:Switch(props.HorizontalAlignment)({
                                [Enum.HorizontalAlignment.Left] = Vector2.zero,
                                [Enum.HorizontalAlignment.Right] = Vector2.xAxis
                            }),
                            Faction = props.Faction,
                            ImageColor3 = scope:Switch(props.Selected)({
                                Default = Colors.DarkerGray,
                                [true] = Colors.White
                            }),
                            ImageGradient = scope:Switch(props.Selected)({
                                Default = Colors.Gradients.White,
                                [true] = gradient
                            })
                        })
                    }
                })
            }
        })
    })))
end
