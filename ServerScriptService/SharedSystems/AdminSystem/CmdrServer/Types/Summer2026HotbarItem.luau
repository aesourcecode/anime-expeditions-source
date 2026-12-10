return function(registry)
    local list = {
        "Fish1",
        "Fish2",
        "Fish3",
        "Fish4",
        "Fish5",
        "Fish6",
        "Fish7",
        "EquipmentTome",
        "ExpeditionTome",
        "SummerSharktoothConch",
        "SinbadFragment"
    }

    table.sort(list)

    registry:RegisterType("summer2026HotbarItem", registry.Cmdr.Util.MakeEnumType("summer2026HotbarItem", list))
end
