return {
    Name = "SetNextEncounterNPC",
    Aliases = { "SetNextEncounterNPC" },
    Description = "Forces the next Encounter node to spawn a specific NPC",
    Group = "Custom",
    Args = {
        {
            Type = "encounternpc",
            Name = "UnitKey"
        }
    }
}
