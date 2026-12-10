local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local peek = Fusion.peek
local innerScope = Fusion.innerScope

local Block = require(Package.Components.Base.Block)
local Components = {
    TextBox = require(Package.Components.Base.TextBox),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    Slider = require(Package.Components.Base.Slider)
}
type Properties = Block.Properties & {
    Min: Fusion.UsedAs<number>,
    Max: Fusion.UsedAs<number>,
    Value: Fusion.Value<number>?,
    Gradient: Fusion.UsedAs<ColorSequence>?,
    HideButtons: Fusion.UsedAs<boolean>?
}
local DefaultProperties: Properties = {
    Size = UDim2.new(1, 0, 0, 48),
    AutomaticSize = Enum.AutomaticSize.None,
    FillDirection = Enum.FillDirection.Horizontal,
    HorizontalAlignment = Enum.HorizontalAlignment.Center,
    VerticalAlignment = Enum.VerticalAlignment.Center,
    Padding = UDim.new(0, 8),
    Gradient = Colors.Gradients.BrightBlue
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local textInput = scope:Value()
    local value = props.Value or scope:Value(peek(props.Min) or 0)
    local isMaxed = scope:IsEqual(value, props.Max)

    scope:Observer(value):onBind(function()
        textInput:set(tostring(peek(value)))
    end)

    return scope:Block(Utils.merge(props, {
        [Children] = {
            props[Children],

            scope:TextBox({
                Size = UDim2.fromScale(1, 1),
                Text = textInput,
                PlaceholderText = props.Min,
                TextSize = 22,
                TextXAlignment = Enum.TextXAlignment.Center,

                OnFocusLost = function()
                    local finalTextInput = peek(textInput)
                    local newAmount = tonumber(finalTextInput)

                    if newAmount and math.isfinite(newAmount) then
                        local min, max = peek(props.Min), peek(props.Max)
                        local clampedValue = math.clamp(math.floor(newAmount), min, max)
                        value:set(clampedValue)
                        textInput:set(tostring(clampedValue))
                    else
                        textInput:set(tostring(peek(value)))
                    end
                end,

                [Children] = scope:New "UIAspectRatioConstraint" {
                    AspectRatio = 80 / 48
                }
            }),
            scope:Slider({
                Size = UDim2.fromScale(0, 28 / 48),
                Gradient = props.Gradient,
                Value = value,
                Min = props.Min,
                Max = props.Max,
                Step = 1,
                DragUpdates = true,
                OnChange = function(newAmount: number)
                    value:set(newAmount)
                end,
                LayoutOrder = 10,
                ZIndex = 1000,

                [Children] = {
                    scope:New "UIPadding" {
                        PaddingLeft = UDim.new(0, 16),
                        PaddingRight = UDim.new(0, 16)
                    },
                    scope:New "UIFlexItem" {
                        FlexMode = Enum.UIFlexMode.Fill
                    }
                }
            }),
            Buttons = scope:Computed(function(use, scope: typeof(scope))
                if not use(props.HideButtons) then
                    return {
                        scope:PrimaryButton({
                            Size = UDim2.fromScale(1, 1),
                            Icon = Images.Icons_26px.Minus,
                            Color = Colors.Gray,
                            LayoutOrder = 5,

                            [OnEvent("Activated")] = function()
                                local min = peek(props.Min)
                                local max = peek(props.Max)
                                value:set(math.clamp(peek(value) - 1, min, max))
                            end,

                            [Children] = scope:New "UIAspectRatioConstraint" {}
                        }),
                        scope:PrimaryButton({
                            Size = UDim2.fromOffset(48, 48),
                            Icon = Images.Icons_26px.Add,
                            Color = Colors.Gray,
                            LayoutOrder = 15,

                            [OnEvent("Activated")] = function()
                                local min = peek(props.Min)
                                local max = peek(props.Max)
                                value:set(math.clamp(peek(value) + 1, min, max))
                            end,

                            [Children] = scope:New "UIAspectRatioConstraint" {}
                        }),
                        scope:PrimaryButton({
                            Size = UDim2.fromOffset(80, 48),
                            Text = scope:Switch(isMaxed)({
                                [false] = "Max",
                                [true] = "Min"
                            }),
                            TextSize = 22,
                            Color = Colors.Gray,
                            LayoutOrder = 20,

                            [OnEvent("Activated")] = function()
                                if peek(isMaxed) then
                                    value:set(peek(props.Min))
                                else
                                    value:set(peek(props.Max))
                                end
                            end,

                            [Children] = scope:New "UIAspectRatioConstraint" {
                                AspectRatio = 80 / 48
                            }
                        })
                    }
                end
            end)
        }
    }))
end
