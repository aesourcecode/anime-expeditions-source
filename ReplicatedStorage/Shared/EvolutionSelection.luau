local Selection = {}

function Selection.GetRequirements(requirements, getAssetType)
    local slots, materials, expanded = {}, {}, {}
    for _, requirement in requirements do
        if getAssetType(requirement.Asset) == "Unit" then
            for _ = 1, requirement.Amount or 1 do
                local slot = {
                    Asset = requirement.Asset,
                    Amount = 1,
                    RequiredData = requirement.RequiredData,
                    UnitSlot = #slots + 1
                }
                table.insert(slots, slot)
                table.insert(expanded, slot)
            end
        else
            table.insert(materials, requirement)
            table.insert(expanded, requirement)
        end
    end
    return slots, materials, expanded
end

local function hasRequiredData(unit, requiredData)
    for key, value in requiredData or {} do
        if unit[key] ~= value then
            return false
        end
    end
    return true
end

function Selection.IsAvailable(unit, requiredAsset, requiredData)
    return unit ~= nil
        and unit.Asset == requiredAsset
        and not unit.Locked
        and not unit.ForceLocked
        and not unit.Favorited
        and not unit.Equipped
        and not unit.InTrainingGrounds
        and hasRequiredData(unit, requiredData)
end

function Selection.CanSelect(inventory, slots, selected, slotIndex, id, readUnit)
    local slot = slots[slotIndex]
    if type(id) ~= "string" or not slot then
        return false
    end
    local unit = if readUnit then readUnit(inventory[id]) else inventory[id]
    if not Selection.IsAvailable(unit, slot.Asset, slot.RequiredData) then
        return false
    end

    for index, selectedId in selected do
        if index ~= slotIndex and selectedId == id then
            return false
        end
    end
    return true
end

function Selection.GetCandidates(inventory, slots, selected, slotIndex, readUnit)
    local output = {}
    local slot = slots[slotIndex]
    if not slot then
        return output
    end

    local used = {}
    for index, id in selected do
        if index ~= slotIndex then
            used[id] = true
        end
    end
    for id, unit in inventory do
        local unit = if readUnit then readUnit(unit) else unit
        if not used[id] and Selection.IsAvailable(unit, slot.Asset, slot.RequiredData) then
            output[id] = unit
        end
    end
    return output
end

function Selection.Validate(inventory, slots, selected, primaryIndex, readUnit)
    if type(selected) ~= "table" then
        return false, false
    end

    local selectedCount = 0
    for index, id in selected do
        if type(index) ~= "number" or index % 1 ~= 0 or index < 1 or index > #slots or type(id) ~= "string" then
            return false, false
        end
        selectedCount += 1
    end

    local used = {}
    local shiny = false
    local valid = #slots > 0 and selectedCount == #slots
    for index, slot in slots do
        local id = selected[index]
        local unit = id and inventory[id]
        if readUnit then
            unit = readUnit(unit)
        end
        local available = if index == primaryIndex
            then unit ~= nil and unit.Asset == slot.Asset and not unit.InTrainingGrounds and hasRequiredData(
                unit,
                slot.RequiredData
            )
            else Selection.IsAvailable(unit, slot.Asset, slot.RequiredData)
        if not id or used[id] or not available then
            valid = false
            continue
        end
        used[id] = true
        shiny = shiny or unit.Shiny == true
    end
    return valid, shiny
end

return Selection
