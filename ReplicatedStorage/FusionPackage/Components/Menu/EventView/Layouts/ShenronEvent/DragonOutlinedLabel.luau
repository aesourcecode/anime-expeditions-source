local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local StyledBlock = require(Package.Components.Base.StyledBlock)
local StyledTextLabel = require(Package.Components.Base.StyledTextLabel)
local Components = {
    Frame = require(Package.Components.Base.Frame),
    Image = require(Package.Components.Base.Image),
    Stroke = require(Package.Components.Base.Stroke),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    SplitTextLabel = require(Package.Components.Base.SplitTextLabel),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    Icon_26px = require(Package.Components.Icons.Icon_26px)
}

export type Properties = StyledBlock.Properties & StyledTextLabel.Properties & {
    Text: Fusion.UsedAs<any>?,
    Icon: Fusion.UsedAs<string>?,
    IconGradient: Fusion.UsedAs<ColorSequence>?,
    PaddingTop: Fusion.UsedAs<UDim>?,
    PaddingBottom: Fusion.UsedAs<UDim>?,
    PaddingLeft: Fusion.UsedAs<UDim>?,
    PaddingRight: Fusion.UsedAs<UDim>?,
    [any]: any
}
local DefaultProperties: Properties = {
    AutomaticSize = Enum.AutomaticSize.XY,
    FillDirection = Enum.FillDirection.Horizontal,
    VerticalAlignment = Enum.VerticalAlignment.Center,
    Padding = UDim.new(0, 8),
    CornerRadius = UDim.new(0, 6),

    BackgroundTransparency = 0,
    BackgroundColor3 = Color3.fromRGB(255, 118, 20),

    TextSize = 28,
    FontFace = Font.fromId(12187375422, Enum.FontWeight.Bold),
    TextXAlignment = Enum.TextXAlignment.Right,
    TextColor3 = Colors.Black,

    PaddingTop = UDim.new(0, 2),
    PaddingBottom = UDim.new(0, 2),
    PaddingLeft = UDim.new(0, 12),
    PaddingRight = UDim.new(0, 12)
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    local _hasLabel = scope:IsValid(props.Label)
    local _hasText = scope:IsValid(props.Text)
    local hasIcon = scope:IsValid(props.Icon)

    local highlightColor = scope:Output(Utils.overlay, props.BackgroundColor3, Colors.White, 0.5)

    return scope:StyledBlock(Utils.merge(props, {
        BackgroundTransparency = 1,

        Content = {
            props.Content,

            scope:New "UIPadding" {
                PaddingTop = props.PaddingTop,
                PaddingBottom = props.PaddingBottom,
                PaddingLeft = props.PaddingLeft,
                PaddingRight = props.PaddingRight
            },
            Icon = scope:Computed(function(use, scope: typeof(scope))
                if use(hasIcon) then
                    return scope:Icon_26px({
                        Icon = props.Icon,
                        ImageColor3 = highlightColor,
                        LayoutOrder = -10
                    })
                end
            end),
            Text = scope:StyledTextLabel(Utils.merge(props, {
                BackgroundTransparency = 1,
                StrokeColor = highlightColor,

                [Children] = scope:New "UIFlexItem" {
                    FlexMode = scope:Switch(props.AutomaticSize)({
                        Default = Enum.UIFlexMode.None,
                        [Enum.AutomaticSize.Y] = Enum.UIFlexMode.Fill
                    })
                }
            }))
        },
        Styling = {
            props.Styling,

            scope:Frame({
                Size = UDim2.fromScale(1, 1),
                BackgroundColor3 = props.BackgroundColor3,
                BackgroundTransparency = props.BackgroundTransparency
            }),
            scope:Stroke({
                Thickness = 2,
                LineJoinMode = Enum.LineJoinMode.Miter
            }),
            Decal = scope:Image({
                Size = UDim2.new(1, 32, 1, 32),
                Position = UDim2.fromScale(0.5, 0.5),
                AnchorPoint = Vector2.new(0.5, 0.5),
                Rotation = 0,
                Image = "rbxassetid://75348014489735",
                ImageColor3 = highlightColor,
                ScaleType = Enum.ScaleType.Stretch,
                ZIndex = 10
            })
        }
    }))
end
