local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local ButtonBase = require(Package.Components.Base.Button)
local MapProcessor = require(Package.Components.Processors.Map)
local Components = {
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    Stroke = require(Package.Components.Base.Stroke),
    HoverStroke = require(Package.Components.Base.Stroke.Hover),
    ButtonBase = require(Package.Components.Base.Button),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    FlowLabel = require(Package.Components.Labels.FlowLabel),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    SoftGlow = require(Package.Components.Decals.SoftGlow),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    MapProcessor = require(Package.Components.Processors.Map)
}

type Properties = ButtonBase.Properties & MapProcessor.Properties & {
    MapStates: MapProcessor.State?,
    CornerRadius: Fusion.UsedAs<UDim>?
}
local DefaultProperties: Properties = {
    Size = UDim2.new(1, 0, 0, 150),
    CornerRadius = UDim.new(0, 8),
    DisableScaling = true
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local button = scope:Value()
    local _intro = scope:Intro(12)
    local buttonStates = scope:ButtonStates(button)
    local mapStates: MapProcessor.State = props.MapStates or scope:MapProcessor(props)

    -- Styling
    local gradient = mapStates.GamemodeGradient

    return button:set(scope:ButtonBase(Utils.merge(
        props,
        {
            Content = {

                scope:StyledBlock({
                    Size = scope:Lerp(UDim2.fromScale(1, 1), UDim2.new(1, 8, 1, 12), buttonStates.Spring),
                    AutomaticSize = Enum.AutomaticSize.None,
                    Position = UDim2.fromScale(0.5, 0.5),
                    AnchorPoint = Vector2.new(0.5, 0.5),

                    Content = {
                        scope:New "UIPadding" {
                            PaddingLeft = UDim.new(0, 18),
                            PaddingRight = UDim.new(0, 18),
                            PaddingTop = UDim.new(0, 12),
                            PaddingBottom = UDim.new(0, 12)
                        },
                        Gamemode = scope:StyledTextLabel({
                            Size = UDim2.fromScale(1, 0),
                            AutomaticSize = Enum.AutomaticSize.Y,
                            Text = scope:Output(string.format, "%s Map", mapStates.GamemodeDisplayName),
                            TextSize = 20,
                            TextTransparency = 0.25,
                            TextWrapped = true,
                            FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold),
                            TextXAlignment = Enum.TextXAlignment.Left,
                            LayoutOrder = 10
                        }),
                        MapName = scope:GlowTextLabel({
                            AutomaticSize = Enum.AutomaticSize.XY,
                            Text = mapStates.DisplayName,
                            TextSize = 28,
                            TextGradient = gradient,
                            GradientRotation = 90
                        })
                    },
                    Styling = {
                        Fill = scope:New "Frame" {
                            Size = UDim2.fromScale(1, 1),
                            BackgroundTransparency = 0,
                            BackgroundColor3 = Colors.Black,

                            [Children] = {
                                scope:New "UICorner" {
                                    CornerRadius = props.CornerRadius
                                },
                                MapPreview = scope:New "ImageLabel" {
                                    Size = UDim2.fromScale(1, 1),
                                    BackgroundTransparency = 1,
                                    Image = scope:Fallback(mapStates.PreviewImage, ""),
                                    ImageTransparency = scope:Lerp(0.5, 0, buttonStates.HoverSpring),
                                    ScaleType = Enum.ScaleType.Crop,

                                    [Children] = {
                                        scope:New "UICorner" {
                                            CornerRadius = props.CornerRadius
                                        },
                                        scope:New "UIGradient" {
                                            Transparency = NumberSequence.new(0, 1),
                                            Rotation = 90
                                        }
                                    }
                                },
                                Selection = scope:Computed(function(use, scope: typeof(scope))
                                    if use(props.Selected) then
                                        return scope:Stroke({
                                            Thickness = 2,
                                            Inset = -2,
                                            Color = Colors.White,
                                            Transparency = 0.25,
                                            CornerRadius = props.CornerRadius
                                        })
                                    end
                                end),
                                scope:HoverStroke({
                                    Hovering = buttonStates.Hovering,
                                    CornerRadius = props.CornerRadius
                                }),
                                InnerStroke = scope:Stroke({
                                    Thickness = 2,
                                    Inset = 2,
                                    Color = Colors.DarkGray,
                                    Transparency = scope:Switch(buttonStates.Selected)({
                                        Default = scope:Lerp(0.5, 0.25, buttonStates.HoverSpring),
                                        [true] = scope:Lerp(0.25, 0, buttonStates.HoverSpring)
                                    }),
                                    CornerRadius = props.CornerRadius,
                                    ZIndex = 10,

                                    [Children] = {
                                        scope:New "UIGradient" {
                                            Color = gradient,
                                            Rotation = 90
                                        }
                                    }
                                }),
                                scope:Stroke({
                                    Thickness = 3,
                                    Color = Colors.Black,
                                    CornerRadius = props.CornerRadius,
                                    ZIndex = -10
                                })
                            }
                        }
                    }
                })
            }
        } :: Properties
    )))
end
