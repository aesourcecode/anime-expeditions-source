local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local Block = require(Package.Components.Base.Block)
local SettingProcessor = require(Package.Components.Processors.Setting)
local Components = {
    Block = require(Package.Components.Base.Block),
    SliderInput = require(Package.Components.Base.Slider),
    TextBox = require(Package.Components.Base.TextBox)
}

type Properties = Block.Properties & {
    SettingStates: SettingProcessor.State,
    Gradient: Fusion.UsedAs<ColorSequence>?,
    CornerRadius: Fusion.UsedAs<UDim>?,
    FlexMode: Fusion.UsedAs<Enum.UIFlexMode>,
    TextSize: Fusion.UsedAs<number>?,
    TextBoxSize: Fusion.UsedAs<UDim2>?,
    DragUpdates: Fusion.UsedAs<boolean>?,

    OnChange: (newValue: number) -> boolean,
    OnPreview: (newValue: number) -> boolean
}
local DefaultProperties: Properties = {
    Size = UDim2.new(0.5, 0, 0, 48),
    AutomaticSize = Enum.AutomaticSize.None,
    FillDirection = Enum.FillDirection.Horizontal,
    VerticalAlignment = Enum.VerticalAlignment.Center,
    HorizontalAlignment = Enum.HorizontalAlignment.Center,
    Padding = UDim.new(0, 16),
    LayoutOrder = 10,
    CornerRadius = UDim.new(0, 6),
    TextBoxSize = UDim2.new(0, 48, 1, 0)
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)
    local settingStates = props.SettingStates or props

    return scope:Block(Utils.merge(props, {
        [Children] = {
            props[Children],

            scope:New "UIFlexItem" {
                FlexMode = props.FlexMode
            },
            scope:TextBox({
                Size = props.TextBoxSize,
                Text = settingStates.Value,
                PlaceholderText = "",
                TextSize = settingStates.TextSize,
                TextXAlignment = Enum.TextXAlignment.Center,
                OnFocusLost = function(text: string)
                    local newValue = tonumber(text)
                    if not newValue or not math.isfinite(newValue) then
                        return peek(settingStates.Value)
                    end

                    local min = peek(settingStates.Min) or -math.huge
                    local max = peek(settingStates.Max) or math.huge
                    newValue = math.clamp(newValue, math.min(min, max), math.max(min, max))

                    local success = props.OnChange(newValue)
                    if not success then
                        return peek(settingStates.Value)
                    end
                    return newValue
                end
            }),
            scope:SliderInput({
                Value = settingStates.Value,
                Min = scope:Fallback(settingStates.Min, 0),
                Max = scope:Fallback(settingStates.Max, 2),
                Step = scope:Fallback(settingStates.Step, 0.1),
                Gradient = props.Gradient,
                OnChange = props.OnChange,
                OnDrag = function(newValue: number)
                    if not peek(settingStates.ClientPreview) then
                        return
                    end

                    props.OnPreview(newValue)
                end,
                DragUpdates = props.DragUpdates,

                [Children] = scope:New "UIFlexItem" {
                    FlexMode = Enum.UIFlexMode.Fill
                }
            })
        }
    }))
end
