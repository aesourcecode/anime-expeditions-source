return {
    Dialogue = function()
        local dialogue = {
            "Every choice casts a shadow. Enter the invasion, and see which enemies answer yours.",
            "The crows have gathered. If you seek the truth behind this invasion, step forward.",
            "Power is never given freely. Face the factions ahead, and prove what you’re willing to endure.",
            "Four paths stand before you, each darker than the last. Choose carefully before entering.",
            "The battlefield changes with every faction you awaken. Are you prepared for what follows?",
            "Relics, shadows, and enemies await within. Enter only if your resolve is firm.",
            "The invasion has already begun. All that remains is deciding how much darkness you can face.",
            "If you chase the crow’s secret, you must first survive the storm surrounding it."
        }
        return dialogue[math.random(1, #dialogue)]
    end,

    Choices = {
        {
            Choice = "View Event",
            Actions = {
                {
                    Action = "ViewEvent",
                    Arguments = { "VillainInvasion" }
                }
            }
        }
    }
}
