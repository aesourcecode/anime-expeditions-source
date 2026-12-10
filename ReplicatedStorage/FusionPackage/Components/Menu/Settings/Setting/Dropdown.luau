local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local Block = require(Package.Components.Base.Block)
local SettingProcessor = require(Package.Components.Processors.Setting)
local Components = {
    Block = require(Package.Components.Base.Block),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    DropdownActionsPrompt = require(Package.Components.Prompts.DropdownWindow.Actions)
}

type Properties = Block.Properties & {
    SettingStates: SettingProcessor.State,
    Size: Fusion.UsedAs<UDim2>?,
    AutomaticSize: Fusion.UsedAs<Enum.AutomaticSize>?,
    ButtonSize: Fusion.UsedAs<UDim2>?,
    Value: Fusion.UsedAs<string>?,
    CornerRadius: Fusion.UsedAs<UDim>?,
    FlexMode: Fusion.UsedAs<Enum.UIFlexMode>,
    Disabled: Fusion.UsedAs<boolean>?,
    OnChange: (newValue: string) -> nil
}
local DefaultProperties: Properties = {
    Size = UDim2.new(0.6, 0, 0, 48),
    AutomaticSize = Enum.AutomaticSize.None,
    VerticalAlignment = Enum.VerticalAlignment.Center,
    HorizontalAlignment = Enum.HorizontalAlignment.Center,
    TextSize = 22
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)
    local settingStates = props.SettingStates or props
    local displayName = scope:Switch(settingStates.Value)(settingStates.DisplayNames or {}, settingStates.Value)

    local function promptDropdown()
        local options = peek(settingStates.Options) or {}
        if not next(options) then
            return
        end

        local displayNames = peek(settingStates.DisplayNames) or {}
        local actions = {}

        for _, option in options do
            local displayName = displayNames[option] or option

            table.insert(actions, {
                Text = displayName,
                Color = Colors.Gray,
                OnActivated = function()
                    props.OnChange(option)
                end
            })
        end

        return scope:DropdownActionsPrompt({
            Actions = actions
        })
    end

    return scope:Block(Utils.merge(props, {
        [Children] = {
            scope:New "UIFlexItem" {
                FlexMode = props.FlexMode
            },
            scope:PrimaryButton({
                Size = UDim2.fromScale(1, 1),
                Text = displayName,
                TextSize = props.TextSize,
                Gradient = Colors.Gradients.DarkGrey,
                Disabled = props.Disabled,

                [OnEvent("Activated")] = promptDropdown
            })
        }
    }))
end
