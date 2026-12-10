return {
    Name = "AddLobbyMusic",
    Aliases = { "AddLobbyMusic" },
    Description = "Add Lobby Music",
    Group = "Custom",
    Args = {
        {
            Type = "player",
            Name = "Player",
            Description = "Receiver"
        },

        {
            Type = "music",
            Name = "Music Name",
            Description = "Lobby Music to add"
        }
    }
}
