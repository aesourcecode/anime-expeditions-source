return {
    Name = "AddEmote",
    Aliases = { "AddEmote" },
    Description = "Add Emote",
    Group = "Custom",
    Args = {
        {
            Type = "player",
            Name = "Player",
            Description = "Receiver"
        },

        {
            Type = "emote",
            Name = "Emote Name",
            Description = "Emote to add"
        }
    }
}
