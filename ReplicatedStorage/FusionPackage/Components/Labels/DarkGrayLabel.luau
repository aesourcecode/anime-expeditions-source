local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local DarkGrayBlock = require(Package.Components.Base.StyledBlock.DarkGray)
local StyledTextLabel = require(Package.Components.Base.StyledTextLabel)
local Components = {
    Stroke = require(Package.Components.Base.Stroke),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    SplitTextLabel = require(Package.Components.Base.SplitTextLabel),
    Block = require(Package.Components.Base.Block),
    DarkGrayBlock = require(Package.Components.Base.StyledBlock.DarkGray),
    Icon_26px = require(Package.Components.Icons.Icon_26px)
}

export type Properties = DarkGrayBlock.Properties & StyledTextLabel.Properties & {
    Label: Fusion.UsedAs<string>?,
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
    Size = UDim2.fromScale(1, 0),
    AutomaticSize = Enum.AutomaticSize.Y,
    FillDirection = Enum.FillDirection.Horizontal,
    VerticalAlignment = Enum.VerticalAlignment.Center,
    Padding = UDim.new(0, 8),
    CornerRadius = UDim.new(0, 6),

    TextSize = 18,
    FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold),
    TextXAlignment = Enum.TextXAlignment.Right,
    TextWrapped = true,

    PaddingTop = UDim.new(0, 8),
    PaddingBottom = UDim.new(0, 8),
    PaddingLeft = UDim.new(0, 12),
    PaddingRight = UDim.new(0, 12)
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    local hasLabel = scope:IsValid(props.Label)
    local hasText = scope:IsValid(props.Text)
    local hasIcon = scope:IsValid(props.Icon)

    return scope:DarkGrayBlock(Utils.merge(props, {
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
                        ImageGradient = props.IconGradient,
                        LayoutOrder = -10
                    })
                end
            end),
            Label = scope:Computed(function(use, scope: typeof(scope))
                if use(hasLabel) then
                    return scope:StyledTextLabel({
                        AutomaticSize = scope:Switch(hasText)({
                            Default = Enum.AutomaticSize.XY,
                            [false] = Enum.AutomaticSize.Y
                        }),
                        Text = props.Label,
                        TextSize = 18,
                        TextTransparency = 0.25,
                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
                        TextXAlignment = scope:Switch(hasText)({
                            Default = Enum.TextXAlignment.Left,
                            [false] = props.TextXAlignment
                        }),

                        [Children] = scope:New "UIFlexItem" {
                            FlexMode = scope:Switch(hasText)({
                                Default = Enum.UIFlexMode.None,
                                [false] = Enum.UIFlexMode.Fill
                            })
                        }
                    })
                end
            end),
            Text = scope:Computed(function(use, scope: typeof(scope))
                if use(hasText) then
                    return scope:SplitTextLabel(Utils.merge(props, {
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        Text = props.Text,
                        TextWrapped = true,
                        BackgroundTransparency = 1,
                        LayoutOrder = 10,

                        [Children] = scope:New "UIFlexItem" {
                            FlexMode = Enum.UIFlexMode.Fill
                        }
                    }))
                end
            end)
        }
    }))
end
