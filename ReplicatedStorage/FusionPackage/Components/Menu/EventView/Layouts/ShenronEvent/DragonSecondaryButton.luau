local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope
local peek = Fusion.peek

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

export type Properties = {
    Text: Fusion.UsedAs<string>,
    Tag: Fusion.UsedAs<string>?,
    TextSize: Fusion.UsedAs<number>?,
    LineHeight: Fusion.UsedAs<number>?,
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
    HideDecalCenter: boolean?,
    [any]: any
}
local DefaultProperties: Properties = {
    Size = UDim2.fromOffset(160, 56),
    AnchorPoint = Vector2.zero,
    DisableScaling = true,
    TextSize = 32,
    ImageColor3 = Colors.DragonSecondaryOrange,
    FontFace = Font.fromId(12187375422, Enum.FontWeight.Bold),
    LineHeight = 0.65
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- Styling
    local button = scope:Value()
    local effectParent = scope:Value()

    local imageColor = scope:Computed(function(use)
        if use(props.Gradient) then
            return Colors.White
        end
        if use(props.Disabled) then
            return Colors.LightGray:Lerp(Colors.Gray, 0.75)
        end
        return use(props.ImageColor3)
    end)
    local highlightColor = scope:Output(Utils.overlay, imageColor, Colors.White, 1)
    local shadowColor = scope:Output(Utils.overlay, imageColor, Colors.Black, 0.25)
    local fillGradient = scope:Computed(function(use)
        local imageColor = use(imageColor)
        local shadowColor = use(shadowColor)

        return ColorSequence.new({
            ColorSequenceKeypoint.new(0, imageColor),
            ColorSequenceKeypoint.new(0.5, imageColor),
            ColorSequenceKeypoint.new(0.51, shadowColor),
            ColorSequenceKeypoint.new(1, imageColor)
        })
    end)

    local buttonStates = scope:ButtonStates(button, 60, 1)
    local hasIcon = scope:IsValid(props.Icon)
    local hasText = scope:IsValid(props.Text)
    local hasTag = scope:IsValid(props.Tag)

    -- Functions
    local function shine()
        scope:ShineSwipe({
            Size = UDim2.fromScale(1, 1),
            BackgroundTransparency = 1,
            Image = "rbxassetid://75480066819656",
            ImageTransparency = 0.5,
            ImageColor3 = highlightColor,
            ScaleType = Enum.ScaleType.Slice,
            SliceCenter = Rect.new(368 / 2 - 128, 116 / 2, 368 / 2 + 128, 116 / 2),
            Lifetime = 1,
            Rotation = -90,
            ZIndex = 5,
            Parent = effectParent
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
        Interactable = scope:Computed(function(use)
            local isDisabled = use(props.Disabled)
            if isDisabled then
                return false
            end
            local isInteractable = use(props.Interactable)
            if isInteractable ~= nil then
                return isInteractable
            end
            return true
        end),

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

                Content = {
                    props.Content,

                    scope:New "UIPadding" {
                        PaddingLeft = UDim.new(0, 12),
                        PaddingRight = UDim.new(0, 12)
                    },
                    Icon = scope:Computed(function(use, scope: typeof(scope))
                        if not use(hasIcon) then
                            return
                        end

                        local iconTransparency = scope:Switch(props.Disabled)({
                            Default = 0,
                            [true] = 0.5
                        })

                        return scope:Icon_26px({
                            Icon = props.Icon,
                            ImageTransparency = scope:Lerp(iconTransparency, 0, buttonStates.Spring),
                            MirrorXAxis = props.IconMirrorXAxis,
                            MirrorYAxis = props.IconMirrorXAxis
                        })
                    end),
                    Text = scope:Computed(function(use, scope: typeof(scope))
                        if not use(hasText) then
                            return
                        end

                        return scope:StyledTextLabel({
                            Size = UDim2.fromScale(1, 0),
                            AutomaticSize = Enum.AutomaticSize.Y,
                            Text = props.Text,
                            TextSize = props.TextSize,
                            TextColor3 = Colors.Black,
                            TextTransparency = props.TextTransparency,
                            TextWrapped = true,
                            StrokeThickness = 0,
                            FontFace = props.FontFace,
                            LineHeight = props.LineHeight,
                            LayoutOrder = 10
                        })
                    end)
                },
                Styling = {
                    props.Styling,

                    Fill = effectParent:set(scope:Image({
                        Size = UDim2.fromScale(1, 1),
                        Image = "rbxassetid://75480066819656",
                        ImageGradient = fillGradient,
                        ImageTransparency = props.ImageTransparency,
                        GradientRotation = 90,
                        ScaleType = Enum.ScaleType.Slice,
                        SliceCenter = Rect.new(368 / 2 - 128, 116 / 2, 368 / 2 + 128, 116 / 2)
                    })),
                    Decal = scope:Image({
                        Size = UDim2.fromScale(1, 1),
                        Image = "rbxassetid://90925920453829",
                        ImageColor3 = highlightColor,
                        ImageTransparency = scope:Switch(props.Disabled)({
                            Default = 0,
                            [true] = 0.5
                        }),
                        GradientTransparency = if props.HideDecalCenter
                            then NumberSequence.new({
                                NumberSequenceKeypoint.new(0, 0),
                                NumberSequenceKeypoint.new(0.15, 1),
                                NumberSequenceKeypoint.new(0.85, 1),
                                NumberSequenceKeypoint.new(1, 0)
                            })
                            else nil,
                        GradientRotation = 90,
                        ScaleType = Enum.ScaleType.Slice,
                        SliceCenter = Rect.new(368 / 2 - 128, 116 / 2, 368 / 2 + 128, 116 / 2),
                        ZIndex = 10
                    })
                },
                Overlay = {
                    props.Overlay,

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
