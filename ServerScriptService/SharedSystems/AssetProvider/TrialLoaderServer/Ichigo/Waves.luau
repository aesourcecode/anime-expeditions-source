local Act = {}

Act.Waves = {
    [1] = {
        { Type = "Basic 1", Count = 5, Modifiers = { "Immunity", "Tank", "Sprinter" }, Speed = 3.5 },
        { Type = "Basic 2", Count = 4, Modifiers = { "Tank" } },
        { Type = "Basic 1", Count = 2, Modifiers = { "Immunity", "Tank", "Sprinter" } }
    },

    [2] = {
        { Type = "Basic 2", Count = 5, Modifiers = { "Immunity", "Tank", "Sprinter" }, Speed = 3.5 },
        { Type = "Basic 1", Count = 5, Modifiers = {} },
        { Type = "Basic 2", Count = 5, Modifiers = { "Sprinter" } },
        { Type = "Basic 1", Count = 5, Modifiers = {} }
    },

    [3] = {
        { Type = "Basic 1", Count = 5, Modifiers = { "Tank" } },
        { Type = "Basic 2", Count = 4, Modifiers = { "Immunity" } },
        { Type = "Basic 1", Count = 4, Modifiers = { "Tank" } }
    },

    [4] = {
        { Type = "Basic 2", Count = 5, Modifiers = {} },
        { Type = "Basic 1", Count = 4, Modifiers = { "Immunity" } },
        { Type = "Basic 2", Count = 5, Modifiers = { "Sprinter" } }
    },

    [5] = {
        { Type = "Basic 1", Count = 2, Modifiers = {} },
        { Type = "Basic 2", Count = 5, Modifiers = { "Immunity", "Tank", "Sprinter" }, Speed = 3.5 },
        { Type = "Basic 1", Count = 5, Modifiers = { "Sprinter" } },
        { Type = "Basic 2", Count = 5, Modifiers = { "Tank" } }
    },

    [6] = {
        { Type = "Basic 2", Count = 5, Modifiers = { "Immunity", "Tank", "Sprinter" }, Speed = 3.5 },
        { Type = "Basic 1", Count = 5, Modifiers = {} },
        { Type = "Basic 2", Count = 5, Modifiers = { "Tank" } }
    },

    [7] = {
        { Type = "Basic 1", Count = 5, Modifiers = {} },
        { Type = "Basic 2", Count = 5, Modifiers = { "Immunity", "Tank", "Sprinter" }, Speed = 3.5 },
        { Type = "Basic 1", Count = 5, Modifiers = {} }
    },

    [8] = {
        { Type = "Basic 2", Count = 5, Modifiers = { "Immunity", "Tank" } },
        { Type = "Basic 1", Count = 2, Modifiers = { "Sprinter" } },
        { Type = "Basic 2", Count = 4, Modifiers = { "Tank" } },
        { Type = "Basic 2", Count = 2, Modifiers = {} }
    },

    [9] = {
        { Type = "Basic 1", Count = 4, Modifiers = { "Immunity", "Tank", "Sprinter" }, Speed = 3.5 },
        { Type = "Basic 2", Count = 5, Modifiers = {} },
        { Type = "Basic 1", Count = 5, Modifiers = { "Tank" } },
        { Type = "Basic 2", Count = 5, Modifiers = { "Sprinter" } }
    },

    [10] = {
        { Type = "Basic 1", Count = 5, Modifiers = { "Immunity", "Tank", "Sprinter" }, Speed = 3.5 },
        { Type = "Basic 2", Count = 5, Modifiers = {} },
        { Type = "Basic 1", Count = 5, Modifiers = { "Tank" } },
        { Type = "Basic 2", Count = 5, Modifiers = { "Sprinter" } }
    },

    [11] = {
        { Type = "Basic 1", Count = 5, Modifiers = { "Sprinter" } },
        { Type = "Basic 2", Count = 4, Modifiers = {} },
        { Type = "Basic 1", Count = 4, Modifiers = { "Tank" } },
        { Type = "Basic 2", Count = 4, Modifiers = { "Sprinter" } }
    },

    [12] = {
        { Type = "Basic 1", Count = 4, Modifiers = { "Immunity", "Tank" } },
        { Type = "Basic 2", Count = 5, Modifiers = {} },
        { Type = "Basic 1", Count = 5, Modifiers = { "Tank" } },
        { Type = "Basic 2", Count = 5, Modifiers = { "Sprinter" } }
    },

    [13] = {
        { Type = "Basic 1", Count = 5, Modifiers = { "Immunity", "Tank", "Sprinter" }, Speed = 3.5 },
        { Type = "Basic 2", Count = 5, Modifiers = {} },
        { Type = "Basic 1", Count = 5, Modifiers = { "Tank" } },
        { Type = "Basic 2", Count = 5, Modifiers = { "Sprinter" } }
    },

    [14] = {
        { Type = "Basic 1", Count = 2, Modifiers = { "Immunity", "Tank" } },
        { Type = "Basic 2", Count = 5, Modifiers = {} },
        { Type = "Basic 1", Count = 5, Modifiers = { "Tank" } },
        { Type = "Basic 2", Count = 5, Modifiers = { "Sprinter" } }
    },

    [15] = {
        { Type = "Basic 2", Count = 5, Modifiers = {} },
        { Type = "Basic 1", Count = 5, Modifiers = { "Immunity", "Tank", "Sprinter" }, Speed = 3.5 },
        { Type = "Basic 2", Count = 5, Modifiers = {} },
        { Type = "Boss 3", Count = 1, Modifiers = {} },
        { Type = "Basic 1", Count = 5, Modifiers = { "Tank" } },
        { Type = "Basic 1", Count = 5, Modifiers = { "Sprinter" } }
    }
}

return Act
