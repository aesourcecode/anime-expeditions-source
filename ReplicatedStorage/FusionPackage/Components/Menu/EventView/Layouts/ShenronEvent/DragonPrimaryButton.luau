local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local Components = {
    Image = require(Package.Components.Base.Image),
    Stroke = require(Package.Components.Base.Stroke),
    HoverStroke = require(Package.Components.Base.Stroke.Hover),
    ButtonBase = require(Package.Components.Base.Button),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    WheelDesign = require(Package.Components.Decals.StarDecal),
    Checkered = require(Package.Components.Patterns.Checkered),
    ShineSwipe = require(Package.Components.Effects.ShineSwipe),
    GradientShine = require(Package.Components.Effects.GradientShine),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    SparkleRing = require(Package.Components.Effects.Flipbook.SparkleRing),
    DragonTag = require(Package.Components.Menu.EventView.Layouts.ShenronEvent.DragonTag)
}

type Properties = {
    Text: Fusion.UsedAs<string>,
    Tag: Fusion.UsedAs<string>?,
    TextSize: Fusion.UsedAs<number>?,
    Icon: Fusion.UsedAs<string>,
    Disabled: Fusion.UsedAs<boolean>?,
    Selected: Fusion.UsedAs<boolean>?,
    Color: Fusion.UsedAs<Color3>?,
    Gradient: Fusion.UsedAs<ColorSequence>?,
    GradientRotation: Fusion.UsedAs<number>?,
    Shiny: Fusion.UsedAs<boolean>?,
    FontFace: Fusion.UsedAs<Font>?,
    ScrollingGradient: boolean?,
    MirrorXAxis: boolean?,
    MirrorYAxis: boolean?,
    [any]: any
}
local DefaultProperties = {
    Size = UDim2.fromOffset(160, 48),
    AnchorPoint = Vector2.zero,
    DisableScaling = true,
    TextSize = 32,
    ImageColor3 = Colors.DragonBlue,
    FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold)
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- Styling
    local button = scope:Value()
    local _effectParent = scope:Value()

    local buttonStates = scope:ButtonStates(button)
    local hasIcon = scope:IsValid(props.Icon)
    local hasText = scope:IsValid(props.Text)
    local hasTag = scope:IsValid(props.Tag)

    local imageColor = scope:Computed(function(use)
        if use(props.Disabled) then
            return Colors.LightGray:Lerp(Colors.Gray, 0.5)
        end
        if use(props.Gradient) then
            return Colors.White
        end

        local imageColor = use(props.ImageColor3)
        if use(props.Selected) then
            return Utils.overlay(imageColor, Colors.Black, 0.35)
        end
        return imageColor
    end)
    local imageGradient = scope:Computed(function(use)
        if use(props.Disabled) then
            return Colors.Gradients.SolidWhite
        end
        return use(props.Gradient)
    end)
    local highlightColor = scope:Computed(function(use)
        if use(props.Gradient) and not use(props.Disabled) then
            return Colors.White
        end
        local imageColor = use(imageColor)
        return Utils.overlay(imageColor, Colors.Black)
    end)
    local highlightGradient = scope:Computed(function(use)
        if use(props.Disabled) then
            return Colors.Gradients.SolidWhite
        end
        local gradient = use(props.Gradient)
        return Utils.overlay(gradient, Colors.Black)
    end)

    return button:set(scope:ButtonBase(Utils.merge(props, {
        Interactable = scope:Not(props.Disabled),

        Content = {

            scope:StyledBlock({
                Size = scope:Lerp(UDim2.fromScale(1, 1), UDim2.new(1, 16, 1, 0), buttonStates.Spring),
                Position = UDim2.fromScale(0.5, 0.5),
                AnchorPoint = Vector2.new(0.5, 0.5),
                AutomaticSize = Enum.AutomaticSize.None,
                FillDirection = Enum.FillDirection.Horizontal,
                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                VerticalAlignment = Enum.VerticalAlignment.Center,
                Padding = UDim.new(0, 4),
                ZIndex = -10,

                Styling = {
                    props.Styling,

                    scope:Image({
                        Size = UDim2.fromScale(163 / 160, 69 / 56),
                        Position = UDim2.fromScale(0.5, 0.5),
                        AnchorPoint = Vector2.new(0.5, 0.5),
                        Rotation = scope:Switch(buttonStates.Selected)({
                            Default = 0,
                            [true] = -5
                        }),
                        Image = "rbxassetid://124438613297873",
                        ImageColor3 = imageColor,
                        ImageGradient = imageGradient,
                        ScaleType = Enum.ScaleType.Stretch
                    }),
                    Decal = scope:Image({
                        Size = scope:Lerp(
                            UDim2.fromScale(188 / 160, 95 / 56),
                            UDim2.new(188 / 160, 32, 95 / 56, 0),
                            buttonStates.Spring
                        ),
                        Position = UDim2.fromScale(0.5, 0.5),
                        AnchorPoint = Vector2.new(0.5, 0.5),
                        Rotation = scope:Switch(buttonStates.Selected)({
                            Default = 0,
                            [true] = 15
                        }),
                        Image = "rbxassetid://75348014489735",
                        ImageColor3 = highlightColor,
                        ImageGradient = highlightGradient,
                        GradientRotation = 90,
                        ScaleType = Enum.ScaleType.Stretch,
                        ZIndex = 10
                    })
                },
                Overlay = {
                    props.Overlay,

                    Text = scope:Computed(function(use, scope: typeof(scope))
                        if use(hasText) then
                            return scope:StyledTextLabel({
                                AutomaticSize = scope:Switch(hasIcon)({
                                    [false] = Enum.AutomaticSize.Y,
                                    [true] = Enum.AutomaticSize.XY
                                }),
                                Position = UDim2.fromScale(0.5, 0.5),
                                AnchorPoint = Vector2.new(0.5, 0.5),
                                Rotation = scope:Switch(buttonStates.Selected)({
                                    Default = 0,
                                    [true] = -5
                                }),
                                Text = props.Text,
                                TextSize = scope:Lerp(
                                    0,
                                    props.TextSize,
                                    scope:Switch(buttonStates.Selected)({
                                        Default = 1,
                                        [true] = 1.2
                                    })
                                ),
                                TextColor3 = scope:Computed(function(use)
                                    if use(props.Disabled) then
                                        return Colors.Gray
                                    end
                                    if use(buttonStates.Selected) then
                                        return Colors.DragonYellow
                                    end
                                    return Colors.White
                                end),
                                TextTransparency = props.TextTransparency,
                                FontFace = props.FontFace,
                                LayoutOrder = 10,

                                [Children] = scope:New "UIFlexItem" {
                                    FlexMode = scope:Switch(hasIcon)({
                                        [false] = Enum.UIFlexMode.Fill,
                                        [true] = Enum.UIFlexMode.None
                                    })
                                }
                            })
                        end
                    end),

                    Tag = scope:Computed(function(use, scope: typeof(scope))
                        if not use(hasTag) then
                            return
                        end

                        return scope:DragonTag({
                            Text = props.Tag,
                            Disabled = props.Disabled,
                            ZIndex = -10
                        })
                    end)
                }
            })
        }
    })))
end
