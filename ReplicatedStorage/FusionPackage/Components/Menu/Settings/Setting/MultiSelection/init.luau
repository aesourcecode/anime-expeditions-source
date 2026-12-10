local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope

local Block = require(Package.Components.Base.Block)
local SettingProcessor = require(Package.Components.Processors.Setting)
local Components = {
    Block = require(Package.Components.Base.Block),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    DropdownActionsPrompt = require(Package.Components.Prompts.DropdownWindow.Actions),
    SelectionPrompt = require(Package.Components.Menu.Settings.Setting.MultiSelection.SelectionPrompt)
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
    local selectionCount = scope:Length(settingStates.Value)
    local hasIcons = scope:IsFilled(settingStates.Icons)
    local hasValues = scope:IsFilled(settingStates.Value)

    local function promptSelection()
        return scope:SelectionPrompt(Utils.merge(props, {
            Title = settingStates.DisplayName,
            Selections = settingStates.Value,
            Values = settingStates.Values,

            OnConfirm = props.OnChange
        }))
    end

    return scope:Block(Utils.merge(props, {
        [Children] = {
            scope:New "UIFlexItem" {
                FlexMode = props.FlexMode
            },
            scope:PrimaryButton({
                Size = UDim2.fromScale(1, 1),
                Text = scope:Computed(function(use)
                    if use(hasIcons) then
                        return
                    end
                    local selectionCount = use(selectionCount)
                    return `{selectionCount} Selected`
                end),
                TextSize = props.TextSize,
                TextTransparency = 0.25,
                Gradient = Colors.Gradients.DarkGrey,
                Icon = Images.Icons_26px.More,
                Disabled = props.Disabled,

                [OnEvent("Activated")] = promptSelection,

                Content = {
                    Icons = scope:Computed(function(use, scope: typeof(scope))
                        if not use(hasIcons) or not use(hasValues) then
                            return
                        end

                        return scope:Block({
                            Size = UDim2.fromScale(1, 1),
                            AutomaticSize = Enum.AutomaticSize.None,
                            FillDirection = Enum.FillDirection.Horizontal,
                            HorizontalAlignment = Enum.HorizontalAlignment.Center,
                            VerticalAlignment = Enum.VerticalAlignment.Center,
                            LayoutOrder = -1000,

                            [Children] = {
                                scope:New "UIFlexItem" {
                                    FlexMode = Enum.UIFlexMode.Fill
                                },
                                scope:ForPairs(
                                    scope:StableKeys(settingStates.Value),
                                    function(use, scope: typeof(scope), index: number)
                                        local value = scope:KeyOf(settingStates.Value, index)

                                        return index,
                                            scope:Icon_26px({
                                                Size = settingStates.IconSize,
                                                Icon = scope:KeyOf(settingStates.Icons, value),
                                                ImageGradient = scope:KeyOf(settingStates.Gradients, value),
                                                LayoutOrder = index
                                            })
                                    end
                                )
                            }
                        })
                    end)
                }
            })
        }
    }))
end
