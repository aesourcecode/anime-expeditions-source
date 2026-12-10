local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local Bar = require(Package.Components.Base.Bar)
local Components = {
    Block = require(Package.Components.Base.Block),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    Bar = Bar
}

type LabelProperties = {
    Text: Fusion.UsedAs<string>?,
    TextSize: Fusion.UsedAs<number>?,
    TextColor3: Fusion.UsedAs<Color3>?,
    TextTransparency: Fusion.UsedAs<number>?,
    TextGradient: Fusion.UsedAs<ColorSequence>?,
    TextGradientRotation: Fusion.UsedAs<number>?,
    TextXAlignment: Fusion.UsedAs<Enum.TextXAlignment>?,
    FontFace: Fusion.UsedAs<Font>?
}
export type Properties = Bar.Properties & {
    Labels: Fusion.UsedAs<{
        [number]: LabelProperties
    }>,
    HorizontalPadding: Fusion.UsedAs<UDim>?,
    PaddingTop: Fusion.UsedAs<UDim>?,
    DirectChildren: Fusion.Child?
}
local DefaultProperties: Properties = {
    Size = UDim2.new(1, 0, 0, 16),
    HorizontalAlignment = Enum.HorizontalAlignment.Center,
    HorizontalFlex = Enum.UIFlexAlignment.SpaceBetween
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    local topPadding = scope:Computed(function(use)
        local labels = use(props.Labels) or {}
        local maxTextSize = 0

        for _, labelProps: LabelProperties in labels do
            local textSize = use(labelProps.TextSize) or 20
            maxTextSize = math.max(maxTextSize, textSize)
        end
        return UDim.new(0, maxTextSize * 0.3)
    end)

    return scope:Block(Utils.merge(props, {
        AutomaticSize = Enum.AutomaticSize.Y,

        [Children] = {
            props[Children],

            scope:New "UIPadding" {
                PaddingTop = topPadding
            },
            scope:Bar(Utils.merge(props, {
                [Children] = {
                    scope:Block({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        AnchorPoint = Vector2.new(0, 0.7),
                        FillDirection = Enum.FillDirection.Horizontal,
                        VerticalAlignment = Enum.VerticalAlignment.Center,
                        HorizontalAlignment = props.HorizontalAlignment,
                        HorizontalFlex = props.HorizontalFlex,
                        Padding = UDim.new(0, 8),

                        [Children] = {
                            props.Content,

                            scope:New "UIPadding" {
                                PaddingLeft = props.HorizontalPadding or UDim.new(0, 8),
                                PaddingRight = props.HorizontalPadding or UDim.new(0, 8)
                            },
                            scope:ForPairs(
                                props.Labels,
                                function(use, scope: typeof(scope), index: number, props: LabelProperties)
                                    return index,
                                        scope:StyledTextLabel({
                                            AutomaticSize = Enum.AutomaticSize.XY,
                                            Text = props.Text,
                                            TextSize = props.TextSize or 20,
                                            TextTransparency = props.TextTransparency,
                                            TextColor3 = props.TextColor3,
                                            TextGradient = props.TextGradient,
                                            TextGradientRotation = props.TextGradientRotation,
                                            TextXAlignment = props.TextXAlignment or Enum.TextXAlignment.Center,
                                            FontFace = props.FontFace
                                                or Font.fromName("Montserrat", Enum.FontWeight.ExtraBold),
                                            StrokeTransparency = props.StrokeTransparency,
                                            ZIndex = 5
                                        })
                                end
                            )
                        }
                    })
                }
            }))
        }
    }))
end
