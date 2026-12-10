local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Information = require(ReplicatedStorage.Shared.Information)
local Fixtures = require(script.Parent.Fixtures)

return function()
    local count = 0
    local function expect(condition: boolean, message: string)
        assert(condition, message)
        count += 1
    end

    local first = Fixtures.Create(Information, "Default")
    local second = Fixtures.Create(Information, "Default")
    expect(first ~= second, "Each mount receives a fresh fixture snapshot.")
    expect(first.Inventory ~= second.Inventory, "Fixture inventories must not be shared.")
    expect(first.Equipped ~= second.Equipped, "Fixture equipment must not be shared.")
    expect(first.Slots ~= second.Slots, "Fixture slot definitions must not be shared.")

    local itemCount = 0
    local sampleId
    for itemId, item in first.Inventory do
        local catalog = Information.AssetTypes[item.AssetType]
        expect(catalog and catalog.Info[item.Asset] ~= nil, "Every preview record uses an actual catalog asset.")
        expect(next(item.SlotIds) ~= nil, "Every preview record belongs to a supported slot.")
        itemCount += 1
        sampleId = itemId
    end
    expect(itemCount > 24, "The default fixture must exercise native grid scrolling.")

    if sampleId then
        first.Inventory[sampleId].SlotIds.TestMutation = true
        expect(second.Inventory[sampleId].SlotIds.TestMutation == nil, "Nested slot masks must be isolated.")
    end
    first.Slots[1].Label = "Changed in Test"
    expect(second.Slots[1].Label ~= "Changed in Test", "Nested slot definitions must be isolated.")

    local empty = Fixtures.Create(Information, "Empty")
    expect(next(empty.Inventory) == nil, "The Empty scenario has no inventory records.")
    expect(next(empty.Equipped) == nil, "The Empty scenario has no equipped records.")
    expect(#empty.Slots == #second.Slots, "Empty inventory retains the editor's slot navigation.")

    for slotId, itemId in second.Equipped do
        expect(second.Inventory[itemId].SlotIds[slotId] == true, "Default equipment matches its declared slot.")
    end

    return {
        Passed = count,
        Items = itemCount,
        Slots = #second.Slots
    }
end
