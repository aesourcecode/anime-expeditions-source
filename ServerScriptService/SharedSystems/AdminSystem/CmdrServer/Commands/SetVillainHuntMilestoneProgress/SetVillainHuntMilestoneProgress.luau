return {
    Name = "SetVillainHuntMilestoneProgress",
    Aliases = { "SetVillainHuntMilestoneProgress" },
    Description = "Set Villain Hunt Milestone Progress",
    Group = "Custom",
    Args = {
        {
            Type = "player",
            Name = "Player",
            Description = "Player"
        },

        {
            Type = "number",
            Name = "Progress",
            Description = "Milestone Progress"
        },

        {
            Type = "boolean",
            Name = "Change Claimed Milestones",
            Description = "Changed claim milestones accordingly"
        }
    }
}
