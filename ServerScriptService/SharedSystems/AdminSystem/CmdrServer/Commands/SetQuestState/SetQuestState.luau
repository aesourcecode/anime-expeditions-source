return {
    Name = "SetQuestState",
    Aliases = { "SetQuestState" },
    Description = "Set Quest State",
    Group = "Custom",
    Args = {
        {
            Type = "player",
            Name = "Player",
            Description = "Receiver"
        },

        {
            Type = "questKey",
            Name = "Quest Key"
        },

        {
            Type = "questState",
            Name = "Quest State"
        }
    }
}
