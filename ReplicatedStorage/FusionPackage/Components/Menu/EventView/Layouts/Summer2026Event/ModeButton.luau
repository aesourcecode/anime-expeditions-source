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
    DarkTag = require(Package.Components.Labels.DarkTag),
    ShineDecal = require(Package.Components.Decals.ShineDecal),
    ShineSwipe = require(Package.Components.Effects.ShineSwipe),
    UnitProcessor = require(Package.Components.Processors.Asset.Unit),
    ItemProcessor = require(Package.Components.Processors.Asset.Item)
}

type Properties = ButtonBase.Properties & {
    Mode: Fusion.UsedAs<string>?,
    HorizontalAlignment: Fusion.UsedAs<Enum.HorizontalAlignment>?,
    EventStates: EventProcessor.State
}
local DefaultProperties: Properties = {
    Size = UDim2.fromScale(0.5, 0.5),
    Position = UDim2.new(),
    AnchorPoint = Vector2.zero,
    DisableScaling = true,
    CornerRadius = Constants.CornerRadius.Block,
    HorizontalAlignment = Enum.HorizontalAlignment.Right
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local eventStates: EventProcessor.State = props.EventStates
    local description = scope:Switch(props.Mode)({
        Event = "Infinite & Fishing Gamemode!", --"Random Unit Gamemode & Fishing!",
        Portal = "Tiered & Secret Portals!"
    })
    local unitStates = scope:UnitProcessor({
        Asset = scope:Switch(props.Mode)({
            Event = "GokuSS1EVO",
            Portal = "HimmelTheHero"
        }),
        Skin = scope:Switch(props.Mode)({
            Event = "SummerGokuSkin",
            Portal = "SummerHimmelSkin"
        })
    })

    -- Styling
    local _intro = scope:Intro(6)
    local button = scope:Value()
    local styling = scope:Value()
    local buttonStates = scope:ButtonStates(button, 30, 1)

    local gradient = scope:Switch(props.Mode)({
        Event = Colors.Gradients.SummerYellowBlue,
        Portal = Colors.Gradients.SummerBlue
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
                                            Text = scope:Output(string.format, "%s Mode", props.Mode),
                                            TextSize = 40,
                                            TextGradient = gradient,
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
                                    Size = UDim2.new(1, 0, 0, 22),
                                    Text = description,
                                    TextSize = 22,
                                    TextXAlignment = scope:Switch(props.HorizontalAlignment)({
                                        [Enum.HorizontalAlignment.Left] = Enum.TextXAlignment.Left,
                                        [Enum.HorizontalAlignment.Center] = Enum.TextXAlignment.Center,
                                        [Enum.HorizontalAlignment.Right] = Enum.TextXAlignment.Right
                                    }),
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
                        scope:New "UICorner" {
                            CornerRadius = Constants.CornerRadius.Block
                        },
                        Gradient = scope:New "Frame" {
                            Size = UDim2.fromScale(1, 1),
                            BackgroundTransparency = scope:Lerp(0.5, 0.25, buttonStates.HoverSpring),
                            ZIndex = -100,

                            [Children] = {
                                scope:New "UICorner" {
                                    CornerRadius = Constants.CornerRadius.Block
                                },
                                scope:New "UIGradient" {
                                    Color = gradient,
                                    Transparency = NumberSequence.new(1, 0),
                                    Rotation = 90
                                }
                            }
                        },
                        scope:HoverStroke({
                            Hovering = buttonStates.Hovering,
                            CornerRadius = Constants.CornerRadius.Block
                        }),
                        scope:Stroke({
                            Thickness = 2,
                            CornerRadius = Constants.CornerRadius.Block,
                            ZIndex = 10
                        }),
                        scope:Stroke({
                            Thickness = 4,
                            Inset = 4,
                            Transparency = 0.75,
                            CornerRadius = Constants.CornerRadius.Block,
                            ZIndex = 10
                        }),
                        scope:ShineDecal({
                            Size = UDim2.fromScale(1, 1),

                            [Children] = {
                                scope:New "UICorner" {
                                    CornerRadius = Constants.CornerRadius.Block
                                },
                                scope:New "UIGradient" {
                                    Color = scope:Output(Utils.overlay, gradient),
                                    Transparency = NumberSequence.new(1, 0),
                                    Rotation = 90
                                }
                            }
                        }),
                        scope:ModelDisplay({
                            Size = scope:Lerp(UDim2.fromScale(1, 1), UDim2.fromScale(1, 1.2), buttonStates.HoverSpring),
                            Position = UDim2.fromScale(0.5, 1),
                            AnchorPoint = Vector2.new(0.5, 1),
                            Model = unitStates.Model,
                            ShadowTransparency = 0,
                            CameraDistance = scope:Lerp(10, 10, buttonStates.Spring),
                            CameraOffset = Vector3.new(0, 0.5, 0),
                            ZIndex = 10
                        }),
                        scope:ModelDisplay({
                            Size = UDim2.fromScale(1, 1),
                            Model = unitStates.Model,
                            CameraDistance = 5.5,
                            CameraOffset = Vector3.new(0.25, 0.75, 0),
                            ImageTransparency = 1,
                            ShadowTransparency = 0.75,
                            ZIndex = 5
                        })
                    }
                })
            }
        })
    })))
end
