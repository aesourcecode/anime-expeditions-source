local Collection = {}

function Collection.Filter(inventory, slotId, searchText, sortBy, equippedId)
    local records = {}
    local query = string.lower(searchText or "")

    for id, item in inventory do
        if not item.SlotIds or not item.SlotIds[slotId] then
            continue
        end
        if item.Amount ~= nil and item.Amount <= 0 then
            continue
        end

        local name = item.DisplayName or item.Asset or id
        if query ~= "" and not string.find(string.lower(name), query, 1, true) then
            continue
        end
        table.insert(records, id)
    end

    table.sort(records, function(left, right)
        if left == right then
            return false
        end
        if left == equippedId then
            return true
        elseif right == equippedId then
            return false
        end

        local a, b = inventory[left], inventory[right]
        if sortBy == "Rarity" and (a.RarityOrder or 0) ~= (b.RarityOrder or 0) then
            return (a.RarityOrder or 0) > (b.RarityOrder or 0)
        end
        local aName = string.lower(a.DisplayName or a.Asset or left)
        local bName = string.lower(b.DisplayName or b.Asset or right)
        return if aName == bName then left < right else aName < bName
    end)
    return records
end

function Collection.CanEquip(inventory, equipped, slotId, itemId, busy)
    local item = itemId and inventory[itemId]
    return not busy
        and item ~= nil
        and item.SlotIds ~= nil
        and item.SlotIds[slotId] == true
        and (item.Amount == nil or item.Amount > 0)
        and equipped[slotId] ~= itemId
end

return Collection
