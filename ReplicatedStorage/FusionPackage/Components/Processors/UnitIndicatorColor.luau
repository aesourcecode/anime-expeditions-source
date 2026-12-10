local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Package = script:FindFirstAncestor("FusionPackage")

local Appearance = require(ReplicatedStorage.Shared.UnitIndicatorAppearance)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)

export type Properties = {
    UnitData: Fusion.UsedAs<{}?>,
    EquipmentData: Fusion.UsedAs<{}?>?,
    InventoryData: Fusion.UsedAs<{}?>?
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = Fusion.innerScope(scope, Fusion, State)
    local customColor = scope:KeyOf(props.UnitData, "AOEColor")
    local equipmentData = scope:Fallback(props.EquipmentData, scope:KeyOf(props.UnitData, "EquipmentData"))
    local equipmentIds = scope:KeyOf(props.UnitData, "Equipment")

    return scope:Computed(function(use)
        local selected = use(customColor)
        if type(selected) == "string" and selected ~= "" then
            return selected
        end

        local equipped = use(equipmentData)
        local resolved = {}
        if type(equipped) == "table" then
            -- Runtime / trial equipment is authoritative, even when explicitly empty.
            for slot, record in equipped do
                record = use(record)
                if type(record) ~= "table" then
                    continue
                end

                resolved[slot] = { Asset = use(record.Asset) }
            end
        else
            -- Resolve only this unit's equipped entries, not the full inventory tree.
            local ids = use(equipmentIds)
            local inventory = use(props.InventoryData or Dependencies.EquipmentData)
            for slot, id in ids or {} do
                id = use(id)
                local record = inventory and use(inventory[id])
                if type(record) ~= "table" then
                    continue
                end

                resolved[slot] = { Asset = use(record.Asset) }
            end
        end
        return Appearance.GetAOEColor(selected, resolved)
    end)
end
