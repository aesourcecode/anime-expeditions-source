local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local Block = require(Package.Components.Base.Block)
local CounterProcessor = require(Package.Components.Processors.Counter)
local Components = {
    Frame = require(Package.Components.Base.Frame),
    Image = require(Package.Components.Base.Image),
    Stroke = require(Package.Components.Base.Stroke),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    CounterProcessor = require(Package.Components.Processors.Counter)
}

export type Properties = Block.Properties & {
    CounterStates: CounterProcessor.State
}
local DefaultProperties: Properties = {
    FillDirection = Enum.FillDirection.Horizontal,
    HorizontalAlignment = Enum.HorizontalAlignment.Right,
    VerticalAlignment = Enum.VerticalAlignment.Center,
    Padding = UDim.new(0, 8)
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local counterStates = props.CounterStates

    return scope:StyledBlock(Utils.merge(props, {
        Content = {
            scope:New "UIPadding" {
                PaddingLeft = UDim.new(0, 8),
                PaddingRight = UDim.new(0, 12),
                PaddingTop = UDim.new(0, 6),
                PaddingBottom = UDim.new(0, 6)
            },
            scope:StyledTextLabel({
                AutomaticSize = Enum.AutomaticSize.XY,
                Text = scope:Output(string.format, "%d / %d", counterStates.Value, counterStates.MaxValue),
                TextSize = 24,
                StrokeThickness = 1.5,
                StrokeTransparency = 0.75,
                FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold),
                LayoutOrder = 10
            }),
            scope:StyledTextLabel({
                AutomaticSize = Enum.AutomaticSize.XY,
                Text = "•",
                TextSize = 24,
                StrokeThickness = 1.5,
                StrokeTransparency = 0.75,
                FontFace = Font.fromName("Montserrat", Enum.FontWeight.Medium),
                LayoutOrder = 10
            }),
            scope:Block({
                FillDirection = Enum.FillDirection.Horizontal,
                HorizontalAlignment = Enum.HorizontalAlignment.Right,
                VerticalAlignment = Enum.VerticalAlignment.Bottom,
                Padding = UDim.new(0, -4),
                LayoutOrder = 20,

                [Children] = {
                    scope:ForPairs(
                        scope:Output(table.create, counterStates.MaxValue, true),
                        function(use, scope: typeof(scope), index: number)
                            local isFilled = scope:IsGreaterThan(counterStates.Value, index - 1)

                            return index,
                                scope:Frame({
                                    Size = UDim2.fromOffset(28, 32),
                                    LayoutOrder = index,

                                    [Children] = {
                                        scope:New "UIScale" {
                                            Scale = 9 / 10
                                        },
                                        scope:Image({
                                            Size = UDim2.fromOffset(51, 56),
                                            Position = UDim2.fromScale(0.5, 0.5),
                                            AnchorPoint = Vector2.new(0.5, 0.5),
                                            Image = scope:Switch(isFilled)({
                                                Default = "rbxassetid://88636016697822",
                                                [true] = "rbxassetid://133934216679882"
                                            }),
                                            ImageTransparency = scope:Switch(isFilled)({
                                                Default = 0.5,
                                                [true] = 0
                                            })
                                        })
                                    }
                                })
                        end
                    )
                }
            })
        },
        Styling = {
            scope:Frame({
                Size = UDim2.new(1, 32, 1, 0),
                Position = UDim2.fromScale(1, 0),
                AnchorPoint = Vector2.xAxis,
                BackgroundTransparency = 0.25,
                BackgroundColor3 = Colors.Black,

                [Children] = {
                    scope:New "UIGradient" {
                        Transparency = NumberSequence.new(1, 0)
                    },
                    scope:New "UICorner" {
                        TopRightRadius = UDim.new(1, 0),
                        BottomRightRadius = UDim.new(1, 0)
                    }
                }
            }),
            scope:Stroke({
                Thickness = 2,
                Inset = 2,
                Transparency = 0.5,
                TopRightRadius = UDim.new(1, 0),
                BottomRightRadius = UDim.new(1, 0),

                [Children] = scope:New "UIGradient" {
                    Transparency = NumberSequence.new(1, 0)
                }
            })
        }
    }))
end
