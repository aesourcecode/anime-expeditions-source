local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local peek = Fusion.peek
local innerScope = Fusion.innerScope

local Block = require(Package.Components.Base.Block)
local Components = {
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    KeyButton = require(Package.Components.Labels.Key.Button),
    InputBinding = require(Package.Components.Processors.InputBinding)
}

type Properties = Block.Properties & {
    Input: Fusion.UsedAs<string>?,
    Icon: Fusion.UsedAs<string>?,
    Text: Fusion.UsedAs<string>?
}
local DefaultProperties: Properties = {
    FillDirection = Enum.FillDirection.Horizontal,
    HorizontalAlignment = Enum.HorizontalAlignment.Center,
    VerticalAlignment = Enum.VerticalAlignment.Center,
    Padding = UDim.new(0, -8)
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    local input = props.Input
    local inputStates = scope:InputBinding(input)

    return scope:Block(Utils.merge(props, {
        [Children] = {
            props[Children],

            scope:KeyButton({
                Size = UDim2.fromOffset(56, 56),
                AutomaticSize = Enum.AutomaticSize.X,
                InputStates = inputStates,
                Icon = props.Icon,
                TextSize = 32,
                CornerRadius = UDim.new(0, 6),
                ZIndex = 10,

                [OnEvent("MouseButton1Down")] = function()
                    local input = peek(input)
                    Actions[`{input}InputAction`](true)
                end,
                [OnEvent("MouseButton1Up")] = function()
                    local input = peek(input)
                    Actions[`{input}InputAction`](false)
                end
            }),
            scope:StyledBlock({
                LayoutOrder = 10,

                Content = {
                    scope:New "UIPadding" {
                        PaddingTop = UDim.new(0, 6),
                        PaddingBottom = UDim.new(0, 6),
                        PaddingLeft = UDim.new(0, 24),
                        PaddingRight = UDim.new(0, 16)
                    },
                    scope:StyledTextLabel({
                        AutomaticSize = Enum.AutomaticSize.XY,
                        Text = scope:Fallback(props.Text, inputStates.ShortName),
                        TextSize = 28
                    })
                },
                Styling = {
                    scope:New "Frame" {
                        Size = UDim2.fromScale(1, 1),
                        BackgroundColor3 = Colors.Black,
                        BackgroundTransparency = 0,

                        [Children] = scope:New "UICorner" {
                            CornerRadius = UDim.new(0, 8)
                        }
                    }
                }
            })
        }
    }))
end
