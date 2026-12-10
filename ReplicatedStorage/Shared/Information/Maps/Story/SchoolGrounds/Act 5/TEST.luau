local Act = {}

Act.ProgressionIndex = 5

local summonerData = {
    SpawnInterval = 5,
    SpawnCap = 10,

    SummonEnemies = {
        { Type = "Basic 1", Modifiers = {}, Amount = 10 }
    }
}

Act.Waves = {
    [1] = {
        { Type = "Boss 5", Count = 1, Modifiers = { "Summoner" }, ModifiersData = { ["Summoner"] = summonerData } },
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
        { Type = "Basic 2", Count = 2, Modifiers = { "Sprinter" } },
        { Type = "Basic 1", Count = 3, Modifiers = {} },
        { Type = "Basic 2", Count = 1, Modifiers = {}, Shield = 3 }
    },

    [6] = {
        { Type = "Basic 2", Count = 2, Modifiers = { "Sprinter" } },
        { Type = "Basic 1", Count = 3, Modifiers = {} },
        { Type = "Basic 2", Count = 3, Modifiers = {} },
        { Type = "Elite 1", Count = 1, Modifiers = {} }
    },

    [7] = {
        { Type = "Basic 1", Count = 2, Modifiers = {} },
        { Type = "Basic 2", Count = 2, Modifiers = { "Sprinter" } },
        { Type = "Elite 2", Count = 1, Modifiers = {} },
        { Type = "Elite 3", Count = 1, Modifiers = {} },
        { Type = "Basic 1", Count = 4, Modifiers = {} }
    },

    [8] = {
        { Type = "Basic 2", Count = 3, Modifiers = { "Sprinter" } },
        { Type = "Basic 1", Count = 2, Modifiers = {} },
        { Type = "Basic 2", Count = 4, Modifiers = {} },
        { Type = "Basic 2", Count = 2, Modifiers = {}, Shield = 3 }
    },

    [9] = {
        { Type = "Basic 1", Count = 2, Modifiers = { "Sprinter" } },
        { Type = "Basic 2", Count = 3, Modifiers = {} },
        { Type = "Basic 1", Count = 3, Modifiers = {} },
        { Type = "Basic 2", Count = 3, Modifiers = {} }
    },

    [10] = {
        { Type = "Elite 2", Count = 2, Modifiers = {} },
        { Type = "Basic 2", Count = 3, Modifiers = {} },
        { Type = "Basic 1", Count = 2, Modifiers = { "Sprinter" } },
        { Type = "Basic 2", Count = 3, Modifiers = {} },
        { Type = "Basic 1", Count = 3, Modifiers = {} },
        { Type = "Elite 3", Count = 1, Modifiers = {} },
        { Type = "Basic 1", Count = 3, Modifiers = {}, Shield = 3 }
    },

    [11] = {
        { Type = "Basic 1", Count = 2, Modifiers = { "Sprinter" } },
        { Type = "Basic 2", Count = 4, Modifiers = {} },
        { Type = "Basic 1", Count = 2, Modifiers = { "Tank" } },
        { Type = "Basic 2", Count = 4, Modifiers = {} }
    },

    [12] = {
        { Type = "Elite 1", Count = 1, Modifiers = {} },
        { Type = "Basic 2", Count = 3, Modifiers = {} },
        { Type = "Basic 1", Count = 2, Modifiers = { "Sprinter" } },
        { Type = "Elite 2", Count = 2, Modifiers = {} },
        { Type = "Basic 2", Count = 4, Modifiers = {} },
        { Type = "Basic 1", Count = 2, Modifiers = { "Tank" } },
        { Type = "Basic 2", Count = 2, Modifiers = {}, Shield = 3 },
        { Type = "Elite 3", Count = 3, Modifiers = {} }
    },

    [13] = {
        { Type = "Basic 1", Count = 3, Modifiers = { "Sprinter" } },
        { Type = "Basic 2", Count = 3, Modifiers = {} },
        { Type = "Basic 1", Count = 3, Modifiers = { "Tank" } },
        { Type = "Basic 2", Count = 4, Modifiers = {} }
    },

    [14] = {
        { Type = "Basic 2", Count = 4, Modifiers = {} },
        { Type = "Basic 1", Count = 3, Modifiers = { "Sprinter" } },
        { Type = "Basic 2", Count = 3, Modifiers = { "Tank" } },
        { Type = "Basic 1", Count = 4, Modifiers = {} },
        { Type = "Elite 3", Count = 1, Modifiers = {} },
        { Type = "Basic 2", Count = 3, Modifiers = {}, Shield = 3 }
    },

    [15] = {
        { Type = "Basic 1", Count = 3, Modifiers = { "Sprinter" } },
        { Type = "Basic 2", Count = 4, Modifiers = {} },
        { Type = "Basic 1", Count = 3, Modifiers = { "Tank" } },
        { Type = "Boss 5", Count = 1, Modifiers = { "Summoner" } },
        { Type = "Basic 2", Count = 4, Modifiers = {} },
        { Type = "Basic 1", Count = 3, Modifiers = {}, Shield = 3 }
    }
}

return Act
