local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Constants = require(Package.Constants)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Keys = require(Package.Keys)
local State = require(Package.State)
local Utils = require(Package.Utils)
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope

local EquipStates = require(Package.Components.Base.AssetPreview.EquipStates)
local PrimaryButton = require(Package.Components.Base.PrimaryButton)
local Components = {
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    EquipStates = require(Package.Components.Base.AssetPreview.EquipStates)
}

export type Properties = PrimaryButton.Properties & EquipStates.Properties
local DefaultProperties = {
    Size = UDim2.fromOffset(0, 56),
    TextSize = 22,

    [Keys.TooltipPosition] = Vector2.new(0.5, 0)
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local equipStates = scope:EquipStates(props)
    local assetStates = equipStates.AssetStates
    local equippingStates = equipStates.EquippingStates
    local equippedStates = equipStates.EquippedStates

    local state = scope:Computed(function(use)
        if not use(assetStates.HasAsset) then
            local displayType = use(assetStates.DisplayType)
            if displayType then
                return `Select {displayType}`
            else
                return `No Selection`
            end
        end

        local requiredUnit = use(assetStates.RequiredUnit)
        local equippingUnit = use(equippingStates.Asset)
        if
            requiredUnit
            and equippingUnit
            and not Dependencies.Information:IsUnitAllowed(requiredUnit, equippingUnit)
        then
            return "Incorrect Unit"
        end

        if not use(assetStates.Equipped) then
            return "Equip"
        end

        local equippingUnitId = use(equippingStates.ID)
        local equippedId = use(assetStates.EquippedID)
        if equippingUnitId and equippingUnitId ~= equippedId then
            return "Equip"
        end
        return "Unequip"
    end)
    local displayState = scope:Computed(function(use)
        local state = use(state)
        if state == "Equip" then
            local requiredAssetType = use(equipStates.RequiredAssetType)
            local typeDisplayName = Constants.AssetTypeDisplayNames[requiredAssetType] or requiredAssetType
            return if typeDisplayName then `Equip to {typeDisplayName}` else "Equip"
        elseif state == "Unequip" then
            local requiredAssetType = use(equipStates.RequiredAssetType)
            local typeDisplayName = Constants.AssetTypeDisplayNames[requiredAssetType] or requiredAssetType
            return if typeDisplayName then `Unequip to {typeDisplayName}` else "Unequip"
        end
        return state
    end)

    return scope:PrimaryButton(Utils.merge(props, {
        Gradient = scope:Switch(state)({
            Default = Colors.Gradients.Green,
            Unequip = Colors.Gradients.Red
        }),
        Text = displayState,
        Disabled = scope:Fallback(
            props.Disabled,
            scope:Switch(state)({
                Default = true,
                Equip = false,
                Unequip = false
            })
        ),

        [OnEvent("Activated")] = equipStates.OnActivated
    }))
end
