local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

local StyledTextLabel = require(Package.Components.Base.StyledTextLabel)
local ThemedBlock = require(Package.Components.Base.StyledBlock.Themed)
local Components = {
    Image = require(Package.Components.Base.Image),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    ThemedBlock = require(Package.Components.Base.StyledBlock.Themed),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    DragonPrimaryText = require(Package.Components.Menu.EventView.Layouts.ShenronEvent.DragonPrimaryText),
    DragonHighlight1Text = require(Package.Components.Menu.EventView.Layouts.ShenronEvent.DragonHighlight1Text),
    DragonHighlight2Text = require(Package.Components.Menu.EventView.Layouts.ShenronEvent.DragonHighlight2Text)
}

type TextLabelProperties = StyledTextLabel.Properties & {
    Component: keyof<typeof(Components)>
}
export type Properties = ThemedBlock.Properties & {
    TextLabels: { TextLabelProperties },
    SecondaryColor3: Fusion.UsedAs<Color3>?
}

local DefaultProperties: Properties = {
    Size = UDim2.fromOffset(480, 0),
    AutomaticSize = Enum.AutomaticSize.Y,
    FillDirection = Enum.FillDirection.Horizontal,
    HorizontalAlignment = Enum.HorizontalAlignment.Left,
    VerticalAlignment = Enum.VerticalAlignment.Center,
    Padding = UDim.new(0, 8),
    Wraps = true,

    TextSize = 28,
    TextTransparency = 0,
    StrokeThickness = 3,
    StrokeColor = Color3.fromHex("#FCDC33"),
    FontFace = Font.fromId(12187375422, Enum.FontWeight.Bold),
    Theme = "Ink"
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    local textLabels = scope:Fallback(props.TextLabels, {})

    return scope:ThemedBlock(Utils.merge(props, {
        Content = {
            props.Content,

            scope:New "UIPadding" {
                PaddingLeft = UDim.new(0, 12),
                PaddingRight = UDim.new(0, 12),
                PaddingTop = UDim.new(0, 16),
                PaddingBottom = UDim.new(0, 16)
            },
            TextLabels = scope:ForPairs(textLabels, function(
                use,
                scope: typeof(scope),
                index: number,
                textProps: TextLabelProperties
            )
                local Component = Components[textProps.Component] or Components.StyledTextLabel
                local textSize = textProps.TextSize or props.TextSize

                return index,
                    Component(
                        scope,
                        Utils.merge(
                            {
                                Size = scope:Computed(function(use)
                                    local textSize = use(textSize)
                                    return UDim2.fromOffset(0, textSize * 0.65)
                                end),
                                AutomaticSize = Enum.AutomaticSize.X,
                                TextSize = textSize,
                                TextYAlignment = Enum.TextYAlignment.Center,
                                LayoutOrder = index
                            } :: StyledTextLabel.Properties,
                            textProps
                        )
                    )
            end)
        }
    }))
end
