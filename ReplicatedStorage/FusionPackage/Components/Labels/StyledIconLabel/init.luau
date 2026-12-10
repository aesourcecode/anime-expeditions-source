local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local Keys = require(Package.Keys)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local StyledBlock = require(Package.Components.Base.StyledBlock)
local StyledTextLabel = require(Package.Components.Base.StyledTextLabel)
local Components = {
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    ThemedBlock = require(Package.Components.Base.StyledBlock.Themed),
    Stroke = require(Package.Components.Base.Stroke),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient)
}

export type Properties = StyledBlock.Properties & StyledTextLabel.Properties & {
    StyledBlockConstructor: typeof(StyledBlock)?,
    Label: Fusion.UsedAs<string>?,
    Icon: Fusion.UsedAs<string>?,
    IconSize: Fusion.UsedAs<UDim2>?,
    Gradient: Fusion.UsedAs<ColorSequence>?,
    IconGradient: Fusion.UsedAs<ColorSequence>?,
    PaddingLeft: Fusion.UsedAs<UDim>?,
    PaddingRight: Fusion.UsedAs<UDim>?
}
local DefaultProperties = {
    Size = UDim2.fromOffset(0, 26),
    AutomaticSize = Enum.AutomaticSize.X,
    FillDirection = Enum.FillDirection.Horizontal,
    VerticalAlignment = Enum.VerticalAlignment.Center,
    Padding = UDim.new(0, 2),
    CornerRadius = UDim.new(1, 0),

    TextTransparency = 0,
    TextSize = 17,
    FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
    PaddingRight = UDim.new(0, 12),

    StyledBlockConstructor = Components.ThemedBlock,
    Theme = "DarkGray"
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    local StyledBlock = props.StyledBlockConstructor

    -- States
    local hasIcon = scope:IsValid(props.Icon)
    local hasLabel = scope:IsValid(props.Label)
    local hasText = scope:IsValid(props.Text)

    local paddingLeft = scope:Computed(function(use)
        local paddingLeft = use(props.PaddingLeft)
        if paddingLeft then
            return paddingLeft
        end

        local useRightPadding = not use(hasIcon) or not use(hasText)
        if useRightPadding then
            return use(props.PaddingRight)
        end
        return UDim.new(0, 4)
    end)

    return StyledBlock(
        scope,
        Utils.merge(props, {
            Content = {
                props.Content,

                scope:New "UIPadding" {
                    PaddingLeft = paddingLeft,
                    PaddingRight = props.PaddingRight
                },
                Icon = scope:Computed(function(use, scope: typeof(scope))
                    if use(hasIcon) then
                        return scope:Icon_26px({
                            Icon = props.Icon,
                            Size = props.IconSize,
                            ImageGradient = scope:Fallback(props.IconGradient, props.Gradient)
                        })
                    end
                end),
                Label = scope:Computed(function(use, scope: typeof(scope))
                    if use(hasLabel) then
                        return scope:StyledTextLabel(Utils.merge(props, {
                            Size = UDim2.new(),
                            AutomaticSize = Enum.AutomaticSize.XY,
                            Text = props.Label,
                            TextTransparency = scope:Lerp(0.25, 1, props.TextTransparency),
                            BackgroundTransparency = 1,
                            LayoutOrder = 10,

                            [Children] = {}
                        }))
                    end
                end),
                Text = scope:Computed(function(use, scope: typeof(scope))
                    if use(hasText) then
                        return scope:StyledTextLabel(Utils.merge(props, {
                            Size = UDim2.new(),
                            AutomaticSize = scope:Switch(props.AutomaticSize)({
                                Default = Enum.AutomaticSize.Y,
                                [Enum.AutomaticSize.XY] = Enum.AutomaticSize.XY,
                                [Enum.AutomaticSize.X] = Enum.AutomaticSize.XY
                            }),
                            BackgroundTransparency = 1,
                            LayoutOrder = 20,

                            [Keys.Tooltip] = false,

                            [Children] = {
                                scope:New "UIFlexItem" {
                                    FlexMode = scope:Switch(props.AutomaticSize)({
                                        Default = Enum.UIFlexMode.Fill,
                                        [Enum.AutomaticSize.XY] = Enum.UIFlexMode.None,
                                        [Enum.AutomaticSize.X] = Enum.UIFlexMode.None
                                    })
                                },
                                scope:New "UIPadding" {
                                    PaddingLeft = scope:Switch(hasLabel)({
                                        Default = UDim.new(),
                                        [true] = UDim.new(0, 6)
                                    })
                                }
                            }
                        }))
                    end
                end)
            }
        })
    )
end
