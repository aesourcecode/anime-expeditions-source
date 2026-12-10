local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Fusion = require("@packages/Fusion")
local Loadout = require(script.Parent.Loadout)
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

local Components = {
    UnitProcessor = require(Package.Components.Processors.Asset.Unit),
    UnitStatsProcessor = require(Package.Components.Processors.Asset.UnitStats)
}

export type Properties = {
    TeamData: Fusion.UsedAs<{}>,
    UnitData: Fusion.UsedAs<{}>,
    EquipmentData: Fusion.UsedAs<{}>,
    UseSavedEquipment: Fusion.UsedAs<boolean>
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local units = scope:KeyOf(props.TeamData, "Units")
    local savedEquipment = scope:KeyOf(props.TeamData, "Equipment")
    local emptyEquipment = scope:KeyOf(props.TeamData, "EmptyEquipment")
    local unitStates = {}
    local loadout = scope:Computed(function(use)
        local slots = use(units) or {}
        local inventory = use(props.UnitData) or {}
        local records = {}
        for slot = 1, 6 do
            local id = Loadout.ReadSlot(slots, slot)
            if id then
                records[id] = use(inventory[id])
            end
        end
        local saved = use(savedEquipment) or {}
        local equipmentInventory = use(props.EquipmentData) or {}
        local ownedEquipment = {}
        if use(props.UseSavedEquipment) then
            for slot = 1, 6 do
                for _, id in Loadout.ReadSlot(saved, slot) or {} do
                    ownedEquipment[id] = use(equipmentInventory[id])
                end
            end
        end
        local equipment, missing = Loadout.TeamEquipment(
            slots,
            records,
            saved,
            use(props.UseSavedEquipment),
            ownedEquipment,
            use(emptyEquipment)
        )
        return { Equipment = equipment, Missing = missing }
    end)
    local teamEquipment = scope:KeyOf(loadout, "Equipment")

    -- Six stable slots. Empty positions never construct asset/stat processors.
    for index = 1, 6 do
        local unitId = scope:Computed(function(use)
            return Loadout.ReadSlot(use(units), index)
        end)
        local unitData = scope:KeyOf(props.UnitData, unitId)
        local hasUnit = scope:Computed(function(use)
            local data = use(unitData)
            return type(data) == "table" and type(data.Asset) == "string"
        end)
        local processed = scope:Computed(function(use, scope: typeof(scope))
            if not use(hasUnit) then
                return nil
            end

            local equipment = scope:Fallback(scope:KeyOf(teamEquipment, tostring(index)), {})
            local equipmentRecords = scope:Computed(function(use)
                local inventory = use(props.EquipmentData) or {}
                local result = {}
                for slot, id in use(equipment) do
                    local record = use(inventory[id])
                    if record then
                        result[slot] = record
                    end
                end
                return result
            end)
            local previewData = scope:Computed(function(use)
                local data = use(unitData)
                if not data then
                    return nil
                end
                local result = table.clone(data)
                result.Equipment = use(equipment)
                result.EquipmentData = use(equipmentRecords)
                return result
            end)
            local unit = scope:UnitProcessor({
                ID = unitId,
                Data = previewData
            })
            local stats = scope:UnitStatsProcessor({
                Data = previewData,
                Upgrade = unit.MaxUpgrade
            })

            -- One calculation replaces a full stat-processor graph for every upgrade.
            local totalCost = scope:Computed(function(use)
                local upgrades = use(unit.UpgradeInfo) or {}
                local parameters = use(stats.StatParameters)
                local result = 0
                for upgrade = 0, use(unit.MaxUpgrade) or 0 do
                    local calculated = Actions.GetCalculatedStatsFromData(upgrades[upgrade] or {}, parameters)
                    result += Loadout.Finite(calculated.Cost)
                end
                return result
            end)
            local equippedCount = scope:Computed(function(use)
                local records = use(equipmentRecords)
                local result = 0
                for slot in use(unit.EquipmentSlotTypes) or {} do
                    if records[tostring(slot)] then
                        result += 1
                    end
                end
                return result
            end)

            return Utils.merge(Utils.merge(unit, stats), {
                PortraitStates = unit,
                TotalCost = totalCost,
                EquipmentIDs = equipment,
                EquipmentRecords = equipmentRecords,
                EquippedCount = equippedCount
            })
        end)
        unitStates[index] = {
            ID = unitId,
            HasUnit = hasUnit,
            States = processed
        }
    end

    -- Aggregate all figures together and keep unavailable units out of totals.
    local summary = scope:Computed(function(use)
        local result = { Units = 0, Missing = 0, Equipment = 0, Slots = 0, DPS = 0, Cost = 0 }
        for _, slot in unitStates do
            local unit = use(slot.States)
            if unit then
                result.Units += 1
                result.DPS += Loadout.Finite(use(unit.DPS))
                result.Cost += Loadout.Finite(use(unit.TotalCost))
                result.Equipment += use(unit.EquippedCount)
                result.Slots += #(use(unit.EquipmentSlotTypes) or {})
            elseif use(slot.ID) then
                result.Missing += 1
            end
        end
        return result
    end)

    return {
        Units = unitStates,
        Summary = summary,
        MissingSavedEquipment = scope:KeyOf(loadout, "Missing")
    }
end
