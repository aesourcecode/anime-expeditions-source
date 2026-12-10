local Loadout = {}

function Loadout.ReadSlot(slots, index)
    if type(slots) ~= "table" then
        return nil
    end
    return slots[tostring(index)] or slots[tonumber(index)]
end

function Loadout.CountUnits(units)
    local count = 0
    for index = 1, 6 do
        if Loadout.ReadSlot(units, index) then
            count += 1
        end
    end
    return count
end

function Loadout.MatchesHotbar(units, hotbar)
    if Loadout.CountUnits(units) == 0 then
        return false
    end
    for index = 1, 6 do
        if Loadout.ReadSlot(units, index) ~= Loadout.ReadSlot(hotbar, index) then
            return false
        end
    end
    return true
end

function Loadout.HasSavedEquipment(unitSlots, savedBySlot, emptyBySlot)
    for slot = 1, 6 do
        local saved = Loadout.ReadSlot(savedBySlot, slot)
        local empty = Loadout.ReadSlot(emptyBySlot, slot)
        if
            Loadout.ReadSlot(unitSlots, slot)
            and ((type(saved) == "table" and next(saved)) or (type(empty) == "table" and next(empty)))
        then
            return true
        end
    end
    return false
end

-- Loading a preset replaces saved slots and clears explicitly empty ones. Normalize
-- numeric fixture keys and string production keys without mutating either.
function Loadout.Equipment(current, saved, useSaved)
    local equipment = {}
    for index, id in current or {} do
        equipment[tostring(index)] = id
    end
    if useSaved then
        for index, id in saved or {} do
            equipment[tostring(index)] = id
        end
    end
    return equipment
end

function Loadout.TeamEquipment(unitSlots, unitRecords, savedBySlot, useSaved, ownedEquipment, emptyBySlot)
    local result = {}
    for slot = 1, 6 do
        local id = Loadout.ReadSlot(unitSlots, slot)
        local unit = id and unitRecords[id]
        if unit then
            result[tostring(slot)] = Loadout.Equipment(unit.Equipment, nil, false)
        end
    end
    if not useSaved then
        return result, false
    end

    for slot, equipment in result do
        for index, empty in Loadout.ReadSlot(emptyBySlot, slot) or {} do
            if empty == true then
                equipment[tostring(index)] = nil
            end
        end
    end

    local missingSaved = false
    -- Equipping saved equipment transfers it away from another unit in this lineup.
    for slot = 1, 6 do
        local target = result[tostring(slot)]
        local saved = Loadout.ReadSlot(savedBySlot, slot)
        if not target or not saved then
            continue
        end
        for equipmentSlot, id in saved do
            if ownedEquipment and not ownedEquipment[id] then
                missingSaved = true
                continue
            end
            for _, equipment in result do
                for previousSlot, previousId in equipment do
                    if previousId == id then
                        equipment[previousSlot] = nil
                    end
                end
            end
            target[tostring(equipmentSlot)] = id
        end
    end
    return result, missingSaved
end

function Loadout.Finite(value: unknown): number
    return if type(value) == "number" and math.isfinite(value) then value else 0
end

-- Saved-team edits use the same rules in the picker, story, and server.
local function validIndex(value, maximum)
    return type(value) == "number" and math.isfinite(value) and value % 1 == 0 and value >= 1 and value <= maximum
end

local function copyRows(rows)
    local result = {}
    for key, row in rows or {} do
        result[tostring(key)] = if type(row) == "table" then table.clone(row) else {}
    end
    return result
end

function Loadout.ResolveEquipment(team, units, equipment)
    return Loadout.TeamEquipment(team.Units, units, team.Equipment, true, equipment, team.EmptyEquipment)
end

function Loadout.EquipmentFits(unit, equipment, index, information)
    if type(unit) ~= "table" or type(equipment) ~= "table" then
        return false
    end
    local slotTypes = information.Equipment:GetSlotTypesFromName(unit.Asset)
    local info = information.Equipment:GetInfo(equipment.Asset)
    if not info or not slotTypes[index] then
        return false
    end
    return information.Equipment:IsEquipmentTypeAllowed(
        information.Equipment:GetEquipmentTypeFromInfo(info),
        slotTypes[index]
    ) and (not info.Unit or info.Unit == unit.Asset)
end

function Loadout.CanAssignUnit(team, units, slot, id, information, training)
    local unit = units[id]
    if type(unit) ~= "table" or not information.Units[unit.Asset] then
        return false, "That unit is no longer in your inventory."
    end
    if training and training[id] then
        return false, "That unit is in Training Grounds."
    end
    for otherSlot = 1, 6 do
        local otherId = Loadout.ReadSlot(team.Units, otherSlot)
        local other = otherId and units[otherId]
        if otherSlot ~= slot and other then
            if
                otherId == id
                or other.Asset == unit.Asset
                or information.Evolutions:AreRelatedUnits(unit.Asset, other.Asset, 2)
            then
                return false, `That unit is already in Slot {otherSlot}.`
            end
        end
    end
    return true
end

function Loadout.CanAssignEquipment(team, units, equipment, slot, index, id, information, resolved)
    local unit = units[Loadout.ReadSlot(team.Units, slot)]
    local item = equipment[id]
    if not Loadout.EquipmentFits(unit, item, index, information) then
        return false, "That equipment does not fit this slot."
    end
    local loadout = resolved or Loadout.ResolveEquipment(team, units, equipment)
    for otherSlot, items in loadout do
        for otherIndex, otherId in items do
            if tonumber(otherSlot) == slot and tonumber(otherIndex) == index then
                continue
            end
            if otherId == id then
                return false, `That equipment is already in Slot {otherSlot}.`
            end
            local other = equipment[otherId]
            if tonumber(otherSlot) == slot and other and other.Asset == item.Asset then
                return false, "This unit already has that equipment."
            end
        end
    end
    return true
end

function Loadout.StoreEquipment(team, slot, ids, unit, information)
    local key = tostring(slot)
    team.Equipment[key] = {}
    team.EmptyEquipment[key] = {}
    for index in information.Equipment:GetSlotTypesFromName(unit.Asset) do
        local id = Loadout.ReadSlot(ids, index)
        if id then
            team.Equipment[key][tostring(index)] = id
        else
            team.EmptyEquipment[key][tostring(index)] = true
        end
    end
end

function Loadout.ApplyEdit(team, units, equipment, edit, maximumSlots, information, training)
    if
        type(edit) ~= "table"
        or not validIndex(edit.Slot, maximumSlots)
        or (edit.Kind ~= "Unit" and edit.Kind ~= "Equipment")
        or (edit.ID ~= false and (type(edit.ID) ~= "string" or #edit.ID == 0 or #edit.ID > 128))
    then
        return nil, "That slot cannot be edited."
    end
    local oldId = Loadout.ReadSlot(team.Units, edit.Slot)
    if edit.UnitID ~= (oldId or false) then
        return nil, "This slot changed. Close this window and try again."
    end

    local result = table.clone(team)
    result.Units = table.clone(team.Units or {})
    result.Equipment = copyRows(team.Equipment)
    result.EmptyEquipment = copyRows(team.EmptyEquipment)
    local key = tostring(edit.Slot)

    if edit.Kind == "Unit" then
        if edit.ID == false then
            result.Units[key] = nil
            result.Units[edit.Slot] = nil
            result.Equipment[key] = nil
            result.EmptyEquipment[key] = nil
            return result
        end
        local allowed, reason = Loadout.CanAssignUnit(team, units, edit.Slot, edit.ID, information, training)
        if not allowed then
            return nil, reason
        end
        if edit.ID == oldId then
            return result
        end
        result.Units[edit.Slot] = nil
        result.Units[key] = edit.ID
        result.Equipment[key] = nil
        result.EmptyEquipment[key] = nil
        local unit = units[edit.ID]
        local ids = {}
        local used = Loadout.ResolveEquipment(team, units, equipment)
        used[key] = nil
        local names = {}
        for index in information.Equipment:GetSlotTypesFromName(unit.Asset) do
            local id = Loadout.ReadSlot(unit.Equipment, index)
            local item = id and equipment[id]
            local taken = false
            for _, otherItems in used do
                for _, otherId in otherItems do
                    taken = taken or otherId == id
                end
            end
            if
                item
                and not taken
                and not names[item.Asset]
                and Loadout.EquipmentFits(unit, item, index, information)
            then
                ids[tostring(index)] = id
                names[item.Asset] = true
            end
        end
        Loadout.StoreEquipment(result, edit.Slot, ids, unit, information)
        return result
    end

    local unit = oldId and units[oldId]
    if not unit or not validIndex(edit.EquipmentSlot, #information.Equipment:GetSlotTypesFromName(unit.Asset)) then
        return nil, "Choose a unit before editing its equipment."
    end
    if edit.ID ~= false then
        local allowed, reason =
            Loadout.CanAssignEquipment(team, units, equipment, edit.Slot, edit.EquipmentSlot, edit.ID, information)
        if not allowed then
            return nil, reason
        end
    end
    local resolved = Loadout.ResolveEquipment(team, units, equipment)
    local ids = table.clone(resolved[key] or {})
    ids[tostring(edit.EquipmentSlot)] = if edit.ID == false then nil else edit.ID
    Loadout.StoreEquipment(result, edit.Slot, ids, unit, information)
    return result
end

return Loadout
