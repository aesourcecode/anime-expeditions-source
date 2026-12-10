local Act = {}

Act.Waves = {
    [1] = {
        { Type = "Basic 1", Count = 2, Modifiers = {} },
        { Type = "Basic 2", Count = 2, Modifiers = {} },
        { Type = "Basic 1", Count = 2, Modifiers = {} }
    },

    [2] = {
        { Type = "Basic 2", Count = 2, Modifiers = {} },
        { Type = "Basic 1", Count = 2, Modifiers = {} },
        { Type = "Basic 2", Count = 2, Modifiers = {} }
    },

    [3] = {
        { Type = "Basic 1", Count = 2, Modifiers = {} },
        { Type = "Basic 2", Count = 2, Modifiers = {} },
        { Type = "Basic 1", Count = 2, Modifiers = {} }
    },

    [4] = {
        { Type = "Basic 2", Count = 3, Modifiers = {} },
        { Type = "Basic 1", Count = 1, Modifiers = {} },
        { Type = "Basic 2", Count = 2, Modifiers = {} }
    },

    [5] = {
        { Type = "Basic 1", Count = 2, Modifiers = {} },
        { Type = "Basic 2", Count = 2, Modifiers = {} },
        { Type = "Basic 1", Count = 1, Modifiers = { "Commander" } },
        { Type = "Basic 2", Count = 3, Modifiers = { "Armored" } }
    },

    [6] = {
        { Type = "Basic 2", Count = 2, Modifiers = {} },
        { Type = "Basic 1", Count = 3, Modifiers = {} },
        { Type = "Basic 2", Count = 3, Modifiers = {} }
    },

    [7] = {
        { Type = "Basic 1", Count = 2, Modifiers = {} },
        { Type = "Basic 2", Count = 2, Modifiers = {} },
        { Type = "Elite 3", Count = 1, Modifiers = {} },
        { Type = "Basic 1", Count = 4, Modifiers = {} }
    },

    [8] = {
        { Type = "Basic 2", Count = 3, Modifiers = {} },
        { Type = "Basic 1", Count = 4, Modifiers = {} },
        { Type = "Basic 2", Count = 1, Modifiers = { "Commander" } },
        { Type = "Basic 2", Count = 3, Modifiers = { "Armored" } }
    },

    [9] = {
        { Type = "Basic 1", Count = 2, Modifiers = {} },
        { Type = "Basic 2", Count = 3, Modifiers = {} },
        { Type = "Basic 1", Count = 3, Modifiers = {} },
        { Type = "Basic 2", Count = 3, Modifiers = {} }
    },

    [10] = {
        { Type = "Basic 2", Count = 4, Modifiers = {} },
        { Type = "Basic 1", Count = 1, Modifiers = { "Commander" } },
        { Type = "Basic 2", Count = 3, Modifiers = {} },
        { Type = "Basic 1", Count = 3, Modifiers = {} },
        { Type = "Elite 3", Count = 1, Modifiers = {} },
        { Type = "Basic 1", Count = 3, Modifiers = { "Armored" } }
    },

    [11] = {
        { Type = "Basic 1", Count = 1, Modifiers = { "Commander" } },
        { Type = "Basic 2", Count = 5, Modifiers = {} },
        { Type = "Basic 1", Count = 2, Modifiers = { "Tank" } },
        { Type = "Basic 2", Count = 4, Modifiers = {} }
    },

    [12] = {
        { Type = "Basic 2", Count = 3, Modifiers = {} },
        { Type = "Basic 1", Count = 1, Modifiers = { "Commander" } },
        { Type = "Basic 2", Count = 4, Modifiers = {} },
        { Type = "Basic 1", Count = 3, Modifiers = { "Tank" } },
        { Type = "Elite 3", Count = 1, Modifiers = {} },
        { Type = "Basic 2", Count = 2, Modifiers = { "Armored" } }
    },

    [13] = {
        { Type = "Basic 1", Count = 3, Modifiers = {} },
        { Type = "Basic 2", Count = 3, Modifiers = {} },
        { Type = "Basic 1", Count = 3, Modifiers = { "Tank" } },
        { Type = "Basic 2", Count = 4, Modifiers = {} }
    },

    [14] = {
        { Type = "Basic 2", Count = 6, Modifiers = {} },
        { Type = "Basic 1", Count = 1, Modifiers = { "Commander" } },
        { Type = "Basic 2", Count = 3, Modifiers = { "Tank" } },
        { Type = "Basic 1", Count = 4, Modifiers = {} },
        { Type = "Elite 3", Count = 1, Modifiers = {} },
        { Type = "Basic 2", Count = 3, Modifiers = { "Armored" } }
    },

    [15] = {
        { Type = "Basic 1", Count = 1, Modifiers = { "Commander" } },
        { Type = "Basic 2", Count = 6, Modifiers = {} },
        { Type = "Basic 1", Count = 3, Modifiers = { "Tank" } },
        { Type = "Boss 5", Count = 1, Modifiers = {} },
        { Type = "Basic 2", Count = 4, Modifiers = {} },
        { Type = "Basic 1", Count = 3, Modifiers = { "Armored" } }
    }
}

return Act
