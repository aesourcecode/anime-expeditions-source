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
    TextBox = require(Package.Components.Base.TextBox)
}

type Properties = Block.Properties & {
    SettingStates: SettingProcessor.State,
    Gradient: Fusion.UsedAs<ColorSequence>?,
    CornerRadius: Fusion.UsedAs<UDim>?,
    FlexMode: Fusion.UsedAs<Enum.UIFlexMode>,
    TextSize: Fusion.UsedAs<number>?,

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
    CornerRadius = UDim.new(0, 6)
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
                Size = UDim2.fromScale(0, 1),
                Text = settingStates.Value,
                TextSize = settingStates.TextSize,
                PlaceholderText = settingStates.PlaceholderText or scope:Computed(function(use, scope: typeof(scope))
                    local min = use(settingStates.Min)
                    local max = use(settingStates.Max)

                    if min and max then
                        return `{Utils.convertNumber(min)} - {Utils.convertNumber(max)}`
                    end
                    if min then
                        return `Min: {Utils.convertNumber(min)}`
                    end
                    if max then
                        return `Max: {Utils.convertNumber(max)}`
                    end
                    return ""
                end),
                TextXAlignment = Enum.TextXAlignment.Center,
                OnFocusLost = function(text: string)
                    local newValue = tonumber(text)
                    if not newValue or not math.isfinite(newValue) then
                        return peek(settingStates.Value)
                    end

                    local min = peek(settingStates.Min) or -math.huge
                    local max = peek(settingStates.Max) or math.huge
                    newValue = math.clamp(newValue, min, max)

                    local success = props.OnChange(newValue)
                    if not success then
                        return peek(settingStates.Value)
                    end
                    return newValue
                end,

                [Children] = scope:New "UIFlexItem" {
                    FlexMode = Enum.UIFlexMode.Fill
                }
            })
        }
    }))
end
