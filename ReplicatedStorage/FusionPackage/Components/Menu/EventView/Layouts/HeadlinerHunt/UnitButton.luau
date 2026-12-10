local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local peek = Fusion.peek
local innerScope = Fusion.innerScope

local ButtonBase = require(Package.Components.Base.Button)
local Components = {
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    NotificationIcon = require(Package.Components.Icons.Notification),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    ButtonBase = require(Package.Components.Base.Button),
    Stroke = require(Package.Components.Base.Stroke),
    HoverStroke = require(Package.Components.Base.Stroke.Hover),
    ModelDisplay = require(Package.Components.Base.ModelDisplay),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    Noise = require(Package.Components.Patterns.Noise),
    GradientShine = require(Package.Components.Effects.GradientShine),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    ShineSwipe = require(Package.Components.Effects.ShineSwipe),
    UnitProcessor = require(Package.Components.Processors.Asset.Unit)
}

type Properties = ButtonBase.Properties & {
    Unit: Fusion.UsedAs<string>?,
    TextSize: Fusion.UsedAs<number>?,
    DisplayName: Fusion.UsedAs<string>?,
    Locked: Fusion.UsedAs<boolean>?,
    TextTransparency: Fusion.UsedAs<number>?,
    CameraDistance: Fusion.UsedAs<number>?,
    Label: Fusion.UsedAs<string>?,
    CornerRadius: Fusion.UsedAs<UDim>?,
    Gradient: Fusion.UsedAs<ColorSequence>?,
    Claimable: Fusion.UsedAs<boolean>?,
    Completed: Fusion.UsedAs<boolean>?,
    OnSelected: (unitName: string) -> ()
}
local DefaultProperties: Properties = {
    DisableScaling = true,
    CornerRadius = UDim.new(0, 8)
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local unitStates = scope:UnitProcessor({
        Asset = props.Unit
    })

    -- Styling
    local button = scope:Value()
    local buttonStates = scope:ButtonStates(button)
    local gradient = scope:Fallback(props.Gradient, unitStates.Gradient)
    local brightGradient = scope:Output(Utils.overlay, gradient)
    local buttonStyling = scope:Value()

    local function shine()
        scope:ShineSwipe({
            Size = UDim2.fromScale(1, 1),
            BackgroundTransparency = 0.25,
            Gradient = brightGradient,
            Lifetime = 1,
            Rotation = -90,
            ZIndex = 4,
            CornerRadius = props.CornerRadius,
            Parent = buttonStyling
        })
    end
    table.insert(
        scope,
        scope:Observer(buttonStates.Pressing):onChange(function()
            if peek(buttonStates.Pressing) then
                shine()
            end
        end)
    )

    return button:set(scope:ButtonBase(Utils.merge(props, {
        Content = scope:StyledBlock({
            Size = scope:Lerp(UDim2.fromScale(1, 1), UDim2.new(1, 12, 1, 12), buttonStates.Spring),
            Position = UDim2.fromScale(0.5, 0.5),
            AnchorPoint = Vector2.new(0.5, 0.5),
            AutomaticSize = Enum.AutomaticSize.None,
            VerticalAlignment = Enum.VerticalAlignment.Bottom,
            Padding = UDim.new(0, -2),

            Content = {
                scope:New "UIPadding" {
                    PaddingLeft = UDim.new(0, 8),
                    PaddingRight = UDim.new(0, 8),
                    PaddingBottom = UDim.new(0, 8)
                },
                scope:StyledTextLabel({
                    Size = UDim2.fromScale(1, 0),
                    AutomaticSize = Enum.AutomaticSize.Y,
                    Text = props.Label or "NEW UNIT",
                    TextSize = 18,
                    TextColor3 = Colors.Black,
                    TextTransparency = 0.25,
                    StrokeTransparency = 1,
                    TextWrapped = true,
                    FontFace = Font.fromName("Montserrat", Enum.FontWeight.Heavy)
                }),
                scope:StyledTextLabel({
                    Size = UDim2.fromScale(1, 0),
                    AutomaticSize = Enum.AutomaticSize.Y,
                    Text = scope:Fallback(props.DisplayName, unitStates.Name),
                    TextSize = props.TextSize or 22,
                    TextTransparency = scope:Fallback(
                        props.TextTransparency,
                        scope:Lerp(0.5, 0, buttonStates.HoverSelectionSpring)
                    ),
                    TextWrapped = true,
                    FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold)
                })
            },
            Styling = buttonStyling:set(scope:New "Frame" {
                Size = UDim2.fromScale(1, 1),
                BackgroundColor3 = Colors.Black,

                [Children] = {
                    scope:New "UICorner" {
                        CornerRadius = props.CornerRadius
                    },

                    scope:New "Frame" {
                        Size = UDim2.fromScale(1, 1),
                        BackgroundTransparency = scope:Lerp(0.5, 0, buttonStates.HoverSelectionSpring),
                        ClipsDescendants = true,

                        [Children] = {
                            scope:New "UICorner" {
                                CornerRadius = props.CornerRadius
                            },
                            scope:New "UIGradient" {
                                Color = scope:ScrollingGradient({
                                    ColorSequence = gradient,
                                    Keypoints = 3
                                }),
                                Transparency = NumberSequence.new(0.75, 0),
                                Rotation = 90
                            },
                            scope:ModelDisplay({
                                Size = UDim2.fromScale(2, 2),
                                SizeConstraint = Enum.SizeConstraint.RelativeXX,
                                ImageTransparency = scope:Lerp(0.5, 0, buttonStates.HoverSelectionSpring),
                                Model = unitStates.Model,
                                ModelOffset = unitStates.ViewportOffset,
                                CameraOffset = Vector3.new(0, 0.5, 0),
                                CameraDistance = scope:Fallback(
                                    props.CameraDistance,
                                    scope:Lerp(8, 7.5, buttonStates.HoverSelectionSpring)
                                ),
                                CameraRotation = scope:Spring(
                                    scope:Lerp(0, math.pi / 8, buttonStates.HoverSelectionSpring),
                                    12
                                )
                            })
                        }
                    },
                    scope:Noise({
                        ImageTransparency = 0.9,

                        [Children] = scope:New "UICorner" {
                            CornerRadius = props.CornerRadius
                        }
                    }),

                    scope:Stroke({
                        Thickness = 3,
                        Inset = 3,
                        Color = scope:Lerp(Colors.Gray, Colors.White, buttonStates.HoverSelectionSpring),
                        CornerRadius = props.CornerRadius,

                        [Children] = scope:New "UIGradient" {
                            Color = scope:ScrollingGradient({
                                ColorSequence = gradient,
                                Keypoints = 3
                            }),
                            Rotation = 90
                        }
                    }),
                    scope:Stroke({
                        Thickness = 2,
                        CornerRadius = props.CornerRadius
                    }),
                    Selection = scope:Computed(function(use, scope: typeof(scope))
                        if use(props.Selected) then
                            return scope:Stroke({
                                Thickness = 2,
                                Inset = -2,
                                Color = Colors.White,
                                Transparency = 0.5,
                                CornerRadius = props.CornerRadius
                            })
                        end
                    end),
                    scope:HoverStroke({
                        Hovering = buttonStates.Hovering,
                        CornerRadius = props.CornerRadius
                    })
                }
            }),
            Overlay = {
                Completed = scope:Computed(function(use, scope: typeof(scope))
                    if use(props.Completed) or use(props.Locked) then
                        return scope:New "Frame" {
                            Size = UDim2.fromScale(1, 1),
                            BackgroundColor3 = Colors.Black,
                            BackgroundTransparency = 0.5,

                            [Children] = {
                                scope:New "UICorner" {
                                    CornerRadius = props.CornerRadius
                                },
                                Check = scope:New "ImageLabel" {
                                    Size = UDim2.fromOffset(48, 48),
                                    Position = UDim2.fromScale(0.5, 0.5),
                                    AnchorPoint = Vector2.new(0.5, 0.5),
                                    BackgroundTransparency = 1,
                                    Image = scope:Computed(function(use)
                                        return if use(props.Locked)
                                            then Images.Icons_26px.Locked
                                            else "rbxassetid://122479601917688"
                                    end),
                                    ImageTransparency = 0.5
                                }
                            }
                        }
                    end
                end),
                Claimable = scope:Computed(function(use, scope: typeof(scope))
                    if use(props.Claimable) then
                        return scope:NotificationIcon({})
                    end
                end)
            }
        })
    })))
end
