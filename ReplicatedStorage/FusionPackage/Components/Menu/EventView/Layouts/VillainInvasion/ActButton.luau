local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Constants = require(Package.Constants)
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
    Stroke = require(Package.Components.Base.Stroke),
    HoverStroke = require(Package.Components.Base.Stroke.Hover),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    ShadowTextLabel = require(Package.Components.Base.StyledTextLabel.Shadow),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    AssetIcon = require(Package.Components.Icons.AssetIcon),
    EnemyModifierIcon = require(Package.Components.Icons.EnemyModifier),
    DarkTag = require(Package.Components.Labels.DarkTag),
    ShineDecal = require(Package.Components.Decals.ShineDecal),
    ShineSwipe = require(Package.Components.Effects.ShineSwipe),
    UnitProcessor = require(Package.Components.Processors.Asset.Unit),
    ItemProcessor = require(Package.Components.Processors.Asset.Item),
    MapProcessor = require(Package.Components.Processors.Map),
    FactionIcon = require(Package.Components.Menu.EventView.Layouts.VillainInvasion.FactionIcon)
}

type Properties = ButtonBase.Properties & {
    ActName: Fusion.UsedAs<string>?,
    HorizontalAlignment: Fusion.UsedAs<Enum.HorizontalAlignment>?,
    EventStates: EventProcessor.State
}
local DefaultProperties: Properties = {
    Size = UDim2.fromOffset(480, 480),
    Position = UDim2.new(),
    AnchorPoint = Vector2.zero,
    DisableScaling = true,
    CornerRadius = Constants.CornerRadius.Menu,

    HorizontalAlignment = Enum.HorizontalAlignment.Center
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local eventStates: EventProcessor.State = props.EventStates
    local faction = scope:Switch(props.ActName)({
        Crow = "Dawn",
        ["Act 1"] = "Death",
        ["Act 2"] = "Tartaros",
        ["Act 3"] = "Sword"
    })
    local mapStates = scope:MapProcessor({
        Gamemode = eventStates.EventId,
        MapName = eventStates.EventId,
        ActName = props.ActName,
        Factions = scope:Computed(function(use)
            local faction = use(faction)
            return { faction }
        end)
    })

    local featuredUnit = scope:Switch(faction)({
        Dawn = "Itachi",
        Death = "Judar",
        Tartaros = "Zeref",
        Sword = "Grimmjow"
    })
    local description = scope:Switch(faction)({
        Tartaros = "Elites and bosses kill nearby enemies, gaining 5 seconds of regeneration.",
        Sword = "Enemies killed without a DoT effect respawn at base, up to 2 times.",
        Death = "Elites grant others a permanent speed buff, removable with Slow effects.",
        Dawn = "Enemies spawned from Cloners and Summoners have 1% HP, but gain 3 shield."
    })
    local unitStates = scope:UnitProcessor({
        Asset = featuredUnit
    })

    local relicStates = scope:ItemProcessor({
        Asset = "CrowRelic"
    })
    local requiredRelics = scope:KeyOf(mapStates.ActInfo, "RequiredAssets", 1, "Amount")
    local hasInsufficient = scope:IsLessThan(relicStates.OwnedAmount, requiredRelics)

    -- Styling
    local _intro = scope:Intro(6)
    local button = scope:Value()
    local styling = scope:Value()
    local buttonStates = scope:ButtonStates(button, 30, 1)
    local isDisabled = scope:Or(hasInsufficient, scope:Not(mapStates.Unlocked))

    local gradient = scope:Switch(isDisabled)({
        [true] = Colors.Gradients.DarkGrey,
        [false] = eventStates.Gradient
    })
    local factionGradient = scope:Switch(faction)({
        Tartaros = Colors.Gradients.Green,
        Sword = Colors.Gradients.BrightBlue,
        Death = Colors.Gradients.BrightPurple,
        Dawn = Colors.Gradients.Light
    })
    local transparency = scope:Switch(isDisabled)({
        [false] = 0,
        [true] = 0.5
    })

    -- Functions
    local function shine()
        scope:ShineSwipe({
            Size = UDim2.fromScale(1, 1),
            BackgroundTransparency = 0,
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
        Interactable = scope:Not(isDisabled),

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
                                        [Enum.HorizontalAlignment.Center] = UDim.new(0, 32),
                                        [Enum.HorizontalAlignment.Right] = UDim.new(0, 96)
                                    }),
                                    PaddingRight = scope:Switch(props.HorizontalAlignment)({
                                        [Enum.HorizontalAlignment.Left] = UDim.new(0, 96),
                                        [Enum.HorizontalAlignment.Center] = UDim.new(0, 32),
                                        [Enum.HorizontalAlignment.Right] = UDim.new(0, 32)
                                    }),
                                    PaddingTop = UDim.new(0, 8),
                                    PaddingBottom = UDim.new(0, 32)
                                },
                                scope:StyledBlock({
                                    AutomaticSize = Enum.AutomaticSize.XY,
                                    HorizontalAlignment = props.HorizontalAlignment,

                                    Content = {
                                        scope:New "UIPadding" {
                                            PaddingLeft = UDim.new(0, 32),
                                            PaddingRight = UDim.new(0, 32),
                                            PaddingTop = UDim.new(0, 4),
                                            PaddingBottom = UDim.new(0, 4)
                                        },
                                        scope:GlowTextLabel({
                                            AutomaticSize = Enum.AutomaticSize.XY,
                                            Text = scope:Output(string.format, "%s - %s", mapStates.ActName, faction),
                                            TextSize = 40,
                                            TextGradient = factionGradient,
                                            GradientRotation = 90
                                        })
                                    },
                                    Styling = {
                                        scope:New "Frame" {
                                            Size = UDim2.fromScale(1, 1),
                                            BackgroundColor3 = Colors.Black,
                                            BackgroundTransparency = scope:Lerp(0.25, 0, buttonStates.HoverSpring),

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
                                scope:ShadowTextLabel({
                                    Size = UDim2.fromScale(1, 0),
                                    AutomaticSize = Enum.AutomaticSize.Y,
                                    Text = description,
                                    TextSize = 22,
                                    TextWrapped = true,
                                    TextTransparency = transparency,
                                    TextXAlignment = scope:Switch(props.HorizontalAlignment)({
                                        [Enum.HorizontalAlignment.Left] = Enum.TextXAlignment.Left,
                                        [Enum.HorizontalAlignment.Center] = Enum.TextXAlignment.Center,
                                        [Enum.HorizontalAlignment.Right] = Enum.TextXAlignment.Right
                                    }),
                                    FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
                                    LayoutOrder = 10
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
                        scope:FactionIcon({
                            Size = UDim2.fromOffset(100, 100),
                            Position = scope:Switch(props.HorizontalAlignment)({
                                Default = UDim2.new(1, -16, 0, 16),
                                [Enum.HorizontalAlignment.Left] = UDim2.new(0, 16, 0, 16)
                            }),
                            AnchorPoint = scope:Switch(props.HorizontalAlignment)({
                                Default = Vector2.xAxis,
                                [Enum.HorizontalAlignment.Left] = Vector2.zero
                            }),
                            Faction = faction,
                            ImageColor3 = Colors.White,
                            ImageGradient = factionGradient,
                            ZIndex = 1000
                        }),
                        Gradient = scope:New "Frame" {
                            Size = UDim2.fromScale(1, 1),
                            BackgroundTransparency = scope:Lerp(0, 0, buttonStates.HoverSpring),
                            ZIndex = -100,

                            [Children] = scope:New "UIGradient" {
                                Color = gradient,
                                Transparency = NumberSequence.new(1, 0),
                                Rotation = 90
                            }
                        },
                        scope:HoverStroke({
                            Inset = -4,
                            Hovering = buttonStates.Hovering,
                            CornerRadius = props.CornerRadius
                        }),
                        scope:Stroke({
                            Thickness = 4,
                            CornerRadius = props.CornerRadius,
                            ZIndex = 10
                        }),
                        scope:Stroke({
                            Thickness = 6,
                            Inset = 6,
                            Transparency = 0.75,
                            CornerRadius = props.CornerRadius,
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
                            Size = scope:Lerp(
                                UDim2.fromScale(1, 1),
                                UDim2.fromScale(1.1, 1.3),
                                buttonStates.HoverSpring
                            ),
                            Position = UDim2.fromScale(0.5, 1),
                            AnchorPoint = Vector2.new(0.5, 1),
                            Rotation = scope:Computed(function(use)
                                local rotation = use(props.Rotation) or 0
                                local spring = use(buttonStates.Spring)
                                return math.lerp(0, -rotation, spring)
                            end),
                            Model = unitStates.Model,
                            ImageTransparency = transparency,
                            ShadowTransparency = 0,
                            CameraDistance = scope:Lerp(9, 9, buttonStates.Spring),
                            CameraOffset = Vector3.new(0, 0.5, 0),
                            ZIndex = 10
                        }),
                        scope:ModelDisplay({
                            Size = UDim2.fromScale(1, 1),
                            Model = unitStates.Model,
                            CameraDistance = 5.5,
                            CameraOffset = Vector3.new(-0.25, 0.75, 0),
                            ImageTransparency = 1,
                            ShadowTransparency = 0.75,
                            ZIndex = 5
                        })
                    }
                })
            },
            Overlay = {
                props.Overlay,

                Disabled = scope:Computed(function(use, scope: typeof(scope))
                    if not use(isDisabled) then
                        return
                    end

                    return scope:Block({
                        Size = UDim2.fromScale(1, 1),
                        AutomaticSize = Enum.AutomaticSize.None,
                        BackgroundTransparency = 0.5,
                        BackgroundColor3 = Colors.Black,
                        HorizontalAlignment = Enum.HorizontalAlignment.Center,
                        VerticalAlignment = Enum.VerticalAlignment.Center,
                        Padding = UDim.new(0, 8),
                        ZIndex = 100,

                        [Children] = {
                            scope:New "UIPadding" {
                                PaddingLeft = UDim.new(0, 16),
                                PaddingRight = UDim.new(0, 16)
                            },

                            Locked = scope:Computed(function(use, scope: typeof(scope))
                                if use(mapStates.Unlocked) then
                                    return
                                end

                                return {
                                    scope:ShadowTextLabel({
                                        AutomaticSize = Enum.AutomaticSize.XY,
                                        Text = "Act Locked",
                                        TextSize = 40,
                                        TextGradient = eventStates.Gradient,
                                        GradientRotation = 90,
                                        LayoutOrder = 10
                                    }),
                                    scope:ShadowTextLabel({
                                        Size = UDim2.fromScale(1, 0),
                                        AutomaticSize = Enum.AutomaticSize.Y,
                                        Text = "Complete the previous act to unlock!",
                                        TextSize = 22,
                                        TextTransparency = 0.25,
                                        TextWrapped = true,
                                        TextXAlignment = scope:Switch(props.HorizontalAlignment)({
                                            [Enum.HorizontalAlignment.Left] = Enum.TextXAlignment.Left,
                                            [Enum.HorizontalAlignment.Center] = Enum.TextXAlignment.Center,
                                            [Enum.HorizontalAlignment.Right] = Enum.TextXAlignment.Right
                                        }),
                                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
                                        LayoutOrder = 10
                                    })
                                }
                            end),
                            InsufficientCrowRelics = scope:Computed(function(use, scope: typeof(scope))
                                if not use(mapStates.Unlocked) or not use(hasInsufficient) then
                                    return
                                end

                                return {
                                    scope:AssetIcon({
                                        Size = UDim2.fromOffset(160, 160),
                                        Asset = relicStates.Asset,
                                        Amount = requiredRelics,
                                        HasTooltip = true
                                    }),
                                    scope:ShadowTextLabel({
                                        Size = UDim2.fromScale(1, 0),
                                        AutomaticSize = Enum.AutomaticSize.Y,
                                        Text = scope:Computed(function(use, scope: typeof(scope))
                                            local name = use(relicStates.Name)
                                            local requiredRelics = use(requiredRelics) or 1
                                            local formattedAmount =
                                                Utils.transparency(Utils.weight(requiredRelics, "Heavy"), 0)
                                            return `Requires {formattedAmount} {name}s to enter!`
                                        end),
                                        TextSize = 22,
                                        TextTransparency = 0.25,
                                        TextWrapped = true,
                                        TextXAlignment = scope:Switch(props.HorizontalAlignment)({
                                            [Enum.HorizontalAlignment.Left] = Enum.TextXAlignment.Left,
                                            [Enum.HorizontalAlignment.Center] = Enum.TextXAlignment.Center,
                                            [Enum.HorizontalAlignment.Right] = Enum.TextXAlignment.Right
                                        }),
                                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
                                        LayoutOrder = 10
                                    }),
                                    scope:ShadowTextLabel({
                                        Size = UDim2.fromScale(1, 0),
                                        AutomaticSize = Enum.AutomaticSize.Y,
                                        Text = scope:Computed(function(use, scope: typeof(scope))
                                            local name = use(relicStates.Name)
                                            return `Obtain {name}s by clearing previous acts!`
                                        end),
                                        TextSize = 22,
                                        TextTransparency = 0.25,
                                        TextWrapped = true,
                                        TextXAlignment = scope:Switch(props.HorizontalAlignment)({
                                            [Enum.HorizontalAlignment.Left] = Enum.TextXAlignment.Left,
                                            [Enum.HorizontalAlignment.Center] = Enum.TextXAlignment.Center,
                                            [Enum.HorizontalAlignment.Right] = Enum.TextXAlignment.Right
                                        }),
                                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
                                        LayoutOrder = 20
                                    }),
                                    scope:DarkTag({
                                        Text = scope:Computed(function(use, scope: typeof(scope))
                                            local requiredRelics = use(requiredRelics) or 1
                                            local owned = use(relicStates.OwnedAmount)
                                            return `{owned} / {requiredRelics}x Owned`
                                        end),
                                        TextSize = 20,
                                        VerticalPadding = UDim.new(0, 6),
                                        HorizontalPadding = UDim.new(0, 12),
                                        LayoutOrder = 50
                                    })
                                }
                            end)
                        }
                    })
                end)
            }
        })
    })))
end
