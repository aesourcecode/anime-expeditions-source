--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    InventoryOrder: the order an Inventory list is shown in. No Roblox API.
      InventoryOrder.MODES                  "Default" (the list's own order), "NameUp", "NameDown"
      InventoryOrder.valid(value) -> mode   a saved value, or "Default" when it is not a mode
      InventoryOrder.next(mode) -> mode     the next mode, wrapping around
      InventoryOrder.label(mode) -> text    for the menu row that switches it
      InventoryOrder.key(name) -> string    two keys compare as a person reads the two names
      InventoryOrder.sorted(list, mode) -> list
    Names compare without case, and a run of digits by its value: "frame 9" is before "frame 10".
    Entries of one name keep the list's order. sorted returns the given list for "Default" and a NEW
    array otherwise: the list may be the stored inventory, whose order is saved.
]]

local InventoryOrder = {}

InventoryOrder.MODES = { "Default", "NameUp", "NameDown" }

local LABELS = {
    Default = "Sort: Default",
    NameUp = "Sort: A to Z",
    NameDown = "Sort: Z to A"
}

function InventoryOrder.valid(value)
    if table.find(InventoryOrder.MODES, value) then
        return value
    end
    return "Default"
end

function InventoryOrder.next(mode)
    local index = table.find(InventoryOrder.MODES, mode) or 0
    return InventoryOrder.MODES[index % #InventoryOrder.MODES + 1]
end

function InventoryOrder.label(mode)
    return LABELS[InventoryOrder.valid(mode)]
end

-- A number becomes its digit count, two characters wide, then its digits without leading
-- zeros: the longer number is the larger, and equal lengths compare digit by digit.
local function numberKey(digits)
    local value = string.match(digits, "^0*(%d+)$")
    return string.format("%02d", math.min(#value, 99)) .. value
end

function InventoryOrder.key(name)
    local lowered = string.lower(tostring(name or ""))
    return (string.gsub(lowered, "%d+", numberKey))
end

function InventoryOrder.sorted(list, mode)
    if mode ~= "NameUp" and mode ~= "NameDown" then
        return list
    end
    local records = table.create(#list)
    for index, entry in ipairs(list) do
        records[index] = { key = InventoryOrder.key(entry.name), index = index, entry = entry }
    end
    local descending = mode == "NameDown"
    table.sort(records, function(first, second)
        if first.key ~= second.key then
            if descending then
                return first.key > second.key
            end
            return first.key < second.key
        end
        return first.index < second.index
    end)
    local ordered = table.create(#list)
    for index, record in ipairs(records) do
        ordered[index] = record.entry
    end
    return ordered
end

return InventoryOrder
