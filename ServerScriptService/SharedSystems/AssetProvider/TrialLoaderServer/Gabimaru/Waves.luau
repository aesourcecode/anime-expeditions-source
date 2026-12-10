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
        { Type = "Basic 2", Count = 2, Modifiers = { "Burrowing" } },
        { Type = "Basic 1", Count = 3, Modifiers = {} },
        { Type = "Basic 2", Count = 1, Modifiers = { "Splitter" } }
    },

    [6] = {
        { Type = "Basic 2", Count = 2, Modifiers = { "Burrowing" } },
        { Type = "Basic 1", Count = 3, Modifiers = {} },
        { Type = "Basic 2", Count = 3, Modifiers = {} },
        { Type = "Elite 1", Count = 1, Modifiers = {} }
    },

    [7] = {
        { Type = "Basic 1", Count = 2, Modifiers = {} },
        { Type = "Basic 2", Count = 2, Modifiers = { "Burrowing" } },
        { Type = "Elite 2", Count = 1, Modifiers = {} },
        { Type = "Elite 3", Count = 1, Modifiers = {} },
        { Type = "Basic 1", Count = 4, Modifiers = {} }
    },

    [8] = {
        { Type = "Basic 2", Count = 3, Modifiers = { "Burrowing" } },
        { Type = "Basic 1", Count = 2, Modifiers = {} },
        { Type = "Basic 2", Count = 4, Modifiers = {} },
        { Type = "Basic 2", Count = 2, Modifiers = { "Splitter" } }
    },

    [9] = {
        { Type = "Basic 1", Count = 2, Modifiers = { "Burrowing" } },
        { Type = "Basic 2", Count = 3, Modifiers = {} },
        { Type = "Basic 1", Count = 3, Modifiers = {} },
        { Type = "Basic 2", Count = 3, Modifiers = {} }
    },

    [10] = {
        { Type = "Elite 2", Count = 2, Modifiers = {} },
        { Type = "Basic 2", Count = 3, Modifiers = {} },
        { Type = "Basic 1", Count = 2, Modifiers = { "Burrowing" } },
        { Type = "Basic 2", Count = 3, Modifiers = {} },
        { Type = "Basic 1", Count = 3, Modifiers = {} },
        { Type = "Elite 3", Count = 1, Modifiers = {} },
        { Type = "Basic 1", Count = 3, Modifiers = { "Splitter" } }
    },

    [11] = {
        { Type = "Basic 1", Count = 2, Modifiers = { "Burrowing" } },
        { Type = "Basic 2", Count = 4, Modifiers = {} },
        { Type = "Basic 1", Count = 2, Modifiers = { "Explosive" } },
        { Type = "Basic 2", Count = 4, Modifiers = {} }
    },

    [12] = {
        { Type = "Elite 1", Count = 1, Modifiers = {} },
        { Type = "Basic 2", Count = 3, Modifiers = {} },
        { Type = "Basic 1", Count = 2, Modifiers = { "Burrowing" } },
        { Type = "Elite 2", Count = 2, Modifiers = {} },
        { Type = "Basic 2", Count = 4, Modifiers = {} },
        { Type = "Basic 1", Count = 2, Modifiers = { "Explosive" } },
        { Type = "Basic 2", Count = 2, Modifiers = { "Splitter" } },
        { Type = "Elite 3", Count = 3, Modifiers = {} }
    },

    [13] = {
        { Type = "Basic 1", Count = 3, Modifiers = { "Burrowing" } },
        { Type = "Basic 2", Count = 3, Modifiers = {} },
        { Type = "Basic 1", Count = 3, Modifiers = { "Explosive" } },
        { Type = "Basic 2", Count = 4, Modifiers = {} }
    },

    [14] = {
        { Type = "Basic 2", Count = 4, Modifiers = {} },
        { Type = "Basic 1", Count = 3, Modifiers = { "Burrowing" } },
        { Type = "Basic 2", Count = 3, Modifiers = { "Explosive" } },
        { Type = "Basic 1", Count = 4, Modifiers = {} },
        { Type = "Elite 3", Count = 1, Modifiers = {} },
        { Type = "Basic 2", Count = 3, Modifiers = { "Splitter" } }
    },

    [15] = {
        { Type = "Basic 1", Count = 3, Modifiers = { "Burrowing" } },
        { Type = "Basic 2", Count = 4, Modifiers = {} },
        { Type = "Basic 1", Count = 3, Modifiers = { "Explosive" } },
        { Type = "Boss 5", Count = 1, Modifiers = {} },
        { Type = "Basic 2", Count = 4, Modifiers = {} },
        { Type = "Basic 1", Count = 3, Modifiers = { "Splitter" } }
    }
}

return Act
