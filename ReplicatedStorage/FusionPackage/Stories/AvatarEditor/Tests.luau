local Reducer = require(script.Parent.Reducer)

return function()
    local count = 0
    local function expect(condition: boolean, message: string)
        assert(condition, message)
        count += 1
    end

    local snapshot = {
        Slots = {
            { Id = "Model", Label = "Model" },
            { Id = "Aura", Label = "Aura" },
            { Id = "Emote1", Label = "Emote 1" },
            { Id = "Emote2", Label = "Emote 2" },
            { Id = "FutureSlot", Label = "Future Slot" }
        },
        Inventory = {
            unit = { Asset = "unit", SlotIds = { Model = true, Aura = true } },
            otherUnit = { Asset = "otherUnit", SlotIds = { Model = true, Aura = true } },
            emote = { Asset = "emote", SlotIds = { Emote1 = true, Emote2 = true } },
            future = { Asset = "future", SlotIds = { FutureSlot = true } }
        },
        Equipped = { Model = "unit", Aura = "unit" },
        PlayerName = "Test"
    }

    local changed, _, accepted = Reducer.Equip(snapshot, "Model", "otherUnit")
    expect(accepted and changed.Equipped.Model == "otherUnit", "A compatible selection equips.")
    expect(changed.Equipped.Aura == "unit", "Changing the model preserves the independent aura slot.")
    expect(snapshot.Equipped.Model == "unit", "Equip must not mutate its input snapshot.")
    expect(changed.Inventory == snapshot.Inventory, "Equip preserves the inventory identity.")

    local rejected, _, rejectedAccepted = Reducer.Equip(snapshot, "Model", "emote")
    expect(not rejectedAccepted and rejected == snapshot, "Incompatible slot/item pairs are rejected.")
    local unknown = Reducer.Equip(snapshot, "Unknown", "unit")
    expect(unknown == snapshot, "Unknown slots are rejected.")
    local missing = Reducer.Equip(snapshot, "Model", "missing")
    expect(missing == snapshot, "Removed inventory records are rejected.")
    local busy = Reducer.Equip(snapshot, "Model", "otherUnit", true)
    expect(busy == snapshot, "A pending request prevents duplicate equip operations.")
    local same = Reducer.Equip(snapshot, "Model", "unit")
    expect(same == snapshot, "An already-equipped record is a no-op.")

    local empty = Reducer.Unequip(snapshot, "Model")
    expect(empty.Equipped.Model == nil, "Unequip clears the selected slot.")
    expect(empty.Equipped.Aura == "unit", "Unequip preserves other slots using the same item.")
    expect(snapshot.Equipped.Model == "unit", "Unequip must not mutate its input snapshot.")
    local blockedUnequip = Reducer.Unequip(snapshot, "Model", true)
    expect(blockedUnequip == snapshot, "A pending request prevents unequip operations.")
    local emptyAgain = Reducer.Unequip(empty, "Model")
    expect(emptyAgain == empty, "Unequipping an empty slot is a no-op.")

    local firstEmote = Reducer.Equip(snapshot, "Emote1", "emote")
    local secondEmote = Reducer.Equip(firstEmote, "Emote2", "emote")
    expect(
        secondEmote.Equipped.Emote1 == "emote" and secondEmote.Equipped.Emote2 == "emote",
        "The same emote may occupy multiple slots, matching the current server contract."
    )
    local future = Reducer.Equip(snapshot, "FutureSlot", "future")
    expect(future.Equipped.FutureSlot == "future", "New slot definitions need no reducer branches.")

    return { Passed = count }
end
