return {
    Name = "AddProfileBanner",
    Aliases = { "AddProfileBanner" },
    Description = "Add Profile Banner",
    Group = "Custom",
    Args = {
        {
            Type = "player",
            Name = "Player",
            Description = "Receiver"
        },

        {
            Type = "profileBanner",
            Name = "Profile Banner Name",
            Description = "Profile Banner to add"
        }
    }
}
