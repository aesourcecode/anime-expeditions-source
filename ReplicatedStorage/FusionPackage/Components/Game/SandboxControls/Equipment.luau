local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Keys = require(Package.Keys)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope

local Block = require(Package.Components.Base.Block)
local UnitProcessor = require(Package.Components.Processors.Asset.Unit)
local Components = {
    Block = require(Package.Components.Base.Block),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    EquipmentProcessor = require(Package.Components.Processors.Asset.Equipment),
    EditEquipmentPrompt = require(Package.Components.Game.SandboxControls.EditEquipmentPrompt),
    EquipmentTooltip = require(Package.Components.Tooltips.AssetTooltip.Equipment)
}

type Properties = Block.Properties & {
    Value: Fusion.UsedAs<{}?>,
    UnitStates: UnitProcessor.State,
    Gradient: Fusion.UsedAs<ColorSequence>?,
    SlotIndex: Fusion.UsedAs<number>?,
    OnChange: (newValue: {}) -> nil,
    [any]: any
}
local DefaultProperties: Properties = {
    Size = UDim2.fromOffset(56, 48),
    AutomaticSize = Enum.AutomaticSize.None,
    FillDirection = Enum.FillDirection.Horizontal,
    VerticalAlignment = Enum.VerticalAlignment.Center,
    HorizontalAlignment = Enum.HorizontalAlignment.Right,
    Padding = UDim.new(0, 12)
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    local unitStates: UnitProcessor.State = props.UnitStates
    local value = scope:Switch(props.Value)({
        Default = props.Value,
        None = {}
    })
    local equipmentStates = scope:EquipmentProcessor({
        Data = value
    })
    local hasEquipment = scope:IsValid(equipmentStates.Info)

    local function openPrompt()
        scope:EditEquipmentPrompt({
            Value = value,
            UnitStates = unitStates,
            SlotIndex = props.SlotIndex,
            OnChange = props.OnChange
        })
    end

    return scope:Block(Utils.merge(props, {
        [Children] = {
            scope:New "UIFlexItem" {
                FlexMode = props.FlexMode
            },
            scope:PrimaryButton({
                Size = UDim2.fromScale(1, 1),
                Gradient = Colors.Gradients.DarkGrey,
                Text = scope:Fallback(equipmentStates.Name, "Empty"),
                TextSize = 22,

                [OnEvent("Activated")] = openPrompt,

                [Keys.Tooltip] = scope:Computed(function(use, scope: typeof(scope))
                    if use(hasEquipment) then
                        return function(scope: Fusion.Scope)
                            local scope = innerScope(scope, Fusion, State, Components)

                            return scope:EquipmentTooltip({
                                EquipmentStates = equipmentStates
                            })
                        end
                    end
                end),

                [Children] = scope:New "UIFlexItem" {
                    FlexMode = Enum.UIFlexMode.Fill
                }
            })
        }
    }))
end
