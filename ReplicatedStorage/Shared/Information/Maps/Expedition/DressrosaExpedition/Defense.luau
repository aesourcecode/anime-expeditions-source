local Waves = {
    [1] = {
        { Type = "Basic 1", Count = 2, Modifiers = { "Regen1" } },
        { Type = "Basic 2", Count = 4, Modifiers = {} },
        { Type = "Basic 1", Count = 2, Modifiers = { "Reinforced" } },
        { Type = "Basic 2", Count = 4, Modifiers = {} }
    },

    [2] = {
        { Type = "Elite 1", Count = 1, Modifiers = {} },
        { Type = "Basic 2", Count = 3, Modifiers = {} },
        { Type = "Basic 1", Count = 2, Modifiers = { "Regen1" } },
        { Type = "Elite 2", Count = 2, Modifiers = {} },
        { Type = "Basic 2", Count = 4, Modifiers = {} },
        { Type = "Basic 1", Count = 2, Modifiers = { "Reinforced" } },
        { Type = "Basic 2", Count = 2, Modifiers = {}, Shield = 3 },
        { Type = "Elite 3", Count = 3, Modifiers = {} }
    },

    [3] = {
        { Type = "Basic 1", Count = 3, Modifiers = { "Regen1" } },
        { Type = "Basic 2", Count = 3, Modifiers = {} },
        { Type = "Basic 1", Count = 3, Modifiers = { "Reinforced" } },
        { Type = "Basic 2", Count = 4, Modifiers = {} }
    },

    [4] = {
        { Type = "Basic 2", Count = 4, Modifiers = {} },
        { Type = "Basic 1", Count = 3, Modifiers = { "Regen1" } },
        { Type = "Basic 2", Count = 3, Modifiers = { "Reinforced" } },
        { Type = "Basic 1", Count = 4, Modifiers = {} },
        { Type = "Elite 3", Count = 1, Modifiers = {} },
        { Type = "Basic 2", Count = 3, Modifiers = {}, Shield = 3 }
    },

    [5] = {
        { Type = "Basic 1", Count = 3, Modifiers = { "Regen1" } },
        { Type = "Basic 2", Count = 4, Modifiers = {} },
        { Type = "Basic 1", Count = 3, Modifiers = { "Reinforced" } },
        { Type = "Boss 5", Count = 1, Modifiers = {} },
        { Type = "Basic 2", Count = 4, Modifiers = {} },
        { Type = "Basic 1", Count = 3, Modifiers = {}, Shield = 3 }
    }
}

return Waves
