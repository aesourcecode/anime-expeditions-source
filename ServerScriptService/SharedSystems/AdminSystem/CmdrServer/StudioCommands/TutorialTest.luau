return {
    Name = "TutorialTest",
    Aliases = { "TutorialTest" },
    Description = "Studio only: play the tutorial on your own profile. start = tutorial match, lobby = summon room, quests = pinned quests (tier step 30-33), end = restore your data.",
    Group = "Custom",
    Args = {
        {
            Type = "tutorialTestAction",
            Name = "Action"
        },
        {
            Type = "integer",
            Name = "Quest Step",
            Description = "For quests: 30 = first quest, 31-33 = later tiers.",
            Optional = true
        }
    }
}
