local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local AssetDataProcessor = require(Package.Components.Processors.Asset.AssetData)
local Components = {
    ConfirmationPrompt = require(Package.Components.Prompts.Confirmation),
    UnitSelectionPrompt = require(Package.Components.Prompts.UnitSelection),
    AssetDataProcessor = require(Package.Components.Processors.Asset.AssetData)
}

export type Properties = AssetDataProcessor.Properties & {
    AssetStates: AssetDataProcessor.State,
    EquippingUnitID: Fusion.UsedAs<string>?,
    EquippingSlotIndex: Fusion.UsedAs<number>?,
    Gradient: Fusion.UsedAs<ColorSequence>?,

    OnEquip: (assetId: string, equippingId: string?, slotIndex: number?) -> (),
    OnUnequip: (assetId: string) -> ()
}

local function processor(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- States
    local assetStates: AssetDataProcessor.State = props.AssetStates or scope:AssetDataProcessor(props)
    local equippingStates = scope:AssetDataProcessor({ ID = props.EquippingUnitID, AssetType = "Unit" })
    local equippedStates = scope:AssetDataProcessor({ ID = assetStates.EquippedID, AssetType = "Unit" })

    local requiredAssetType = scope:TKeyOf(
        Dependencies.Information.AssetTypes,
        { assetStates.Type, "RequiredAssetType" },
        scope:TKeyOf(Dependencies.Information.AssetTypes, { assetStates.SubType, "RequiredAssetType" })
    )
    local shouldEquipUnit = scope:IsEqual(requiredAssetType, "Unit")

    -- Functions
    local function equip(...)
        if props.OnEquip then
            props.OnEquip(...)
        else
            Actions.EquipAsset(peek(assetStates.Type), ...)
        end
    end
    local function unequip(...)
        if props.OnUnequip then
            props.OnUnequip(...)
        else
            Actions.UnequipAsset(peek(assetStates.Type), ...)
        end
    end

    local function promptUnitSelection(): string?
        local thread = coroutine.running()
        local displayType = peek(assetStates.DisplayType)
        local requiredUnit = peek(assetStates.RequiredUnit)
        local assetFilter = requiredUnit
        if type(requiredUnit) == "table" then
            assetFilter = {}
            for _, unitName in requiredUnit do
                assetFilter[unitName] = true
            end
        end

        scope:UnitSelectionPrompt({
            Title = `Equip {displayType}`,
            Gradient = props.Gradient,
            Filters = { Asset = assetFilter },

            OnSelect = function(unitId: string)
                coroutine.resume(thread, unitId)
            end,
            OnClose = function()
                coroutine.resume(thread)
            end
        })
        return coroutine.yield(thread)
    end
    local function confirmUnequip()
        local equippedName = Utils.transparency(Utils.weight(peek(equippedStates.Name), "ExtraBold"), 0)
        local displayType = string.lower(peek(assetStates.DisplayType))
        local thread = coroutine.running()

        scope:ConfirmationPrompt({
            Title = "Unequip Confirmation",
            Text = `Are you sure you would like to unequip this {displayType} from {equippedName}?`,
            DeclineText = "Unequip",
            Icon = Images.Icons_26px.Change,
            UnitID = equippedStates.ID,
            StackOrder = 2,

            OnDecline = function()
                coroutine.resume(thread, true)
            end,
            OnCancel = function()
                coroutine.resume(thread)
            end
        })
        return coroutine.yield(thread)
    end
    local function onEquip()
        local equippingId = peek(equippingStates.ID)
        local assetId = peek(assetStates.ID)
        if equippingId then
            local isEquipped = peek(assetStates.Equipped)
            local equippedUnitId = peek(assetStates.EquippedID)

            if isEquipped and equippedUnitId ~= equippingId then
                local isConfirmed = confirmUnequip()
                if not isConfirmed then
                    return
                end
            end

            local slotIndex = peek(props.EquippingSlotIndex)
            equip(assetId, equippingId, slotIndex)
        elseif peek(shouldEquipUnit) then
            local equippingId = promptUnitSelection()
            if equippingId then
                equip(assetId, equippingId)
            end
        else
            equip(assetId)
        end
    end
    local function onUnequip()
        local assetId = peek(assetStates.ID)
        local equippedId = peek(assetStates.EquippedID)
        local equippingId = peek(equippingStates.ID)

        if equippedId ~= equippingId then
            local isConfirmed = confirmUnequip()
            if not isConfirmed then
                return
            end
        end
        unequip(assetId)
    end

    local function onActivated()
        local equippingUnitId = peek(equippingStates.ID)
        local equippedUnitId = peek(assetStates.EquippedID)

        if peek(assetStates.Equipped) and (not equippingUnitId or equippedUnitId == equippingUnitId) then
            onUnequip()
        else
            onEquip()
        end
    end

    return {
        AssetStates = assetStates,
        EquippingStates = equippingStates,
        EquippedStates = equippedStates,
        ShouldEquipUnit = shouldEquipUnit,
        RequiredAssetType = requiredAssetType,

        OnEquip = onEquip,
        OnUnequip = onUnequip,
        OnActivated = onActivated
    }
end
export type State = typeof(processor())
return processor
