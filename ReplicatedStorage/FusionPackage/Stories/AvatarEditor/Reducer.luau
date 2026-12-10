local Reducer = {}

export type Item = {
    Asset: string,
    DisplayName: string?,
    SlotIds: { [string]: boolean },
    [any]: any
}

export type Snapshot = {
    Slots: { { Id: string, Label: string, [any]: any } },
    Inventory: { [string]: Item },
    Equipped: { [string]: string },
    PlayerName: string,
    [any]: any
}

local function findSlot(snapshot: Snapshot, slotId: string)
    for _, slot in snapshot.Slots do
        if slot.Id == slotId then
            return slot
        end
    end
    return nil
end

function Reducer.Equip(snapshot: Snapshot, slotId: string, itemId: string, busy: boolean?)
    if busy then
        return snapshot, "Preview · A request is pending.", false
    end

    local slot = findSlot(snapshot, slotId)
    local item = snapshot.Inventory[itemId]
    if not slot or not item or not item.SlotIds[slotId] then
        return snapshot, "Preview · This item cannot be equipped in that slot.", false
    end
    if snapshot.Equipped[slotId] == itemId then
        return snapshot, "Preview · This item is already equipped.", false
    end

    local nextSnapshot = table.clone(snapshot)
    nextSnapshot.Equipped = table.clone(snapshot.Equipped)
    if slot.MountIndex then
        for _, otherSlot in snapshot.Slots do
            if otherSlot.MountIndex and nextSnapshot.Equipped[otherSlot.Id] == itemId then
                nextSnapshot.Equipped[otherSlot.Id] = nil
            end
        end
    end
    nextSnapshot.Equipped[slotId] = itemId

    local displayName = item.DisplayName or item.Asset
    return nextSnapshot, `Preview · {displayName} equipped in {slot.Label}.`, true
end

function Reducer.Unequip(snapshot: Snapshot, slotId: string, busy: boolean?)
    if busy then
        return snapshot, "Preview · A request is pending.", false
    end

    local slot = findSlot(snapshot, slotId)
    if not slot or not snapshot.Equipped[slotId] then
        return snapshot, "Preview · This slot is already empty.", false
    end

    local nextSnapshot = table.clone(snapshot)
    nextSnapshot.Equipped = table.clone(snapshot.Equipped)
    nextSnapshot.Equipped[slotId] = nil

    return nextSnapshot, `Preview · {slot.Label} cleared.`, true
end

return Reducer
