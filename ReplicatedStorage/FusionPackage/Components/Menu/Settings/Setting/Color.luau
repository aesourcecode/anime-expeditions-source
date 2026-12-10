local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Constants = require(Package.Constants)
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
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    Frame = require(Package.Components.Base.Frame),
    Block = require(Package.Components.Base.Block),
    Stroke = require(Package.Components.Base.Stroke),
    ColorPickerPrompt = require(Package.Components.Prompts.ColorPickerPrompt),
    HexTextBox = require(Package.Components.Prompts.ColorPickerPrompt.HexTextBox)
}

type Properties = Block.Properties & {
    SettingStates: SettingProcessor.State,
    Size: Fusion.UsedAs<UDim2>?,
    AutomaticSize: Fusion.UsedAs<Enum.AutomaticSize>?,
    ButtonSize: Fusion.UsedAs<UDim2>?,
    Value: Fusion.UsedAs<Color3>?,
    CornerRadius: Fusion.UsedAs<UDim>?,
    FlexMode: Fusion.UsedAs<Enum.UIFlexMode>,
    Disabled: Fusion.UsedAs<boolean>?,

    OnChange: (newValue: string) -> nil
}
local DefaultProperties: Properties = {
    Size = UDim2.new(0.6, 0, 0, 48),
    AutomaticSize = Enum.AutomaticSize.None,
    FillDirection = Enum.FillDirection.Horizontal,
    VerticalAlignment = Enum.VerticalAlignment.Center,
    HorizontalAlignment = Enum.HorizontalAlignment.Center,
    Padding = UDim.new(0, 12),
    TextSize = 22
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)
    local settingStates = props.SettingStates or props

    -- States
    local value = scope:Fallback(settingStates.Value, Colors.White)

    -- Functions
    local function promptColorPicker()
        return scope:ColorPickerPrompt({
            Color = settingStates.Value,
            OnConfirm = function(hexValue: string)
                props.OnChange(Color3.fromHex(`#{hexValue}`))
            end
        })
    end

    return scope:Block(Utils.merge(props, {
        [Children] = {
            scope:New "UIFlexItem" {
                FlexMode = props.FlexMode
            },
            scope:Frame({
                Size = UDim2.fromScale(1, 1),
                BackgroundColor3 = value,
                BackgroundTransparency = 0,

                [Children] = {
                    scope:New "UIAspectRatioConstraint" {},
                    scope:New "UICorner" {
                        CornerRadius = Constants.CornerRadius.PrimaryButton
                    },
                    scope:Stroke({
                        Thickness = 2,
                        Inset = 2,
                        Transparency = 0.5,
                        Color = Colors.White,
                        CornerRadius = Constants.CornerRadius.PrimaryButton
                    })
                }
            }),
            scope:HexTextBox({
                Size = UDim2.fromScale(0.4, 1),
                Value = value,
                OnChange = props.OnChange,
                LayoutOrder = 10,

                [Children] = {
                    scope:New "UIFlexItem" {
                        FlexMode = Enum.UIFlexMode.Fill
                    }
                }
            }),
            scope:PrimaryButton({
                Size = UDim2.fromScale(1, 1),
                Icon = Images.Icons_26px.Edit,
                Gradient = Colors.Gradients.Grey,
                Disabled = props.Disabled,
                LayoutOrder = 20,

                [OnEvent("Activated")] = promptColorPicker,

                [Children] = {
                    scope:New "UIAspectRatioConstraint" {
                        AspectRatio = 2
                    }
                }
            })
        }
    }))
end
