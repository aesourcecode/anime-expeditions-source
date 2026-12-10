local Act = {}

Act.ProgressionIndex = 4

local Modifier1 = "Explosive"
local Modifier2 = "Reinforced"
local Modifier3 = nil --Shield

Act.Waves = {
    [1] = {
        { Type = "Basic 1", Count = 2, Modifiers = {} },
        { Type = "Basic 2", Count = 2, Modifiers = { Modifier1 } },
        { Type = "Basic 1", Count = 3, Modifiers = {} },
        { Type = "Basic 2", Count = 3, Modifiers = {} },
        { Type = "Basic 1", Count = 3, Modifiers = {} },
        { Type = "Basic 2", Count = 3, Modifiers = {} }
    },

    [2] = {
        { Type = "Basic 1", Count = 2, Modifiers = {} },
        { Type = "Basic 2", Count = 2, Modifiers = { Modifier1 } },
        { Type = "Basic 1", Count = 3, Modifiers = {} },
        { Type = "Basic 2", Count = 2, Modifiers = {} },
        { Type = "Basic 1", Count = 3, Modifiers = {} },
        { Type = "Basic 2", Count = 4, Modifiers = {} }
    },

    [3] = {
        { Type = "Basic 1", Count = 2, Modifiers = {} },
        { Type = "Basic 2", Count = 3, Modifiers = { Modifier1 } },
        { Type = "Basic 1", Count = 2, Modifiers = {} },
        { Type = "Elite 2", Count = 1, Modifiers = {} },
        { Type = "Basic 2", Count = 2, Modifiers = {} },
        { Type = "Basic 1", Count = 3, Modifiers = {} },
        { Type = "Basic 2", Count = 4, Modifiers = {} }
    },

    [4] = {
        { Type = "Basic 1", Count = 3, Modifiers = {} },
        { Type = "Basic 2", Count = 3, Modifiers = {} },
        { Type = "Basic 1", Count = 2, Modifiers = {} },
        { Type = "Basic 2", Count = 2, Modifiers = {} },
        { Type = "Basic 1", Count = 4, Modifiers = {} },
        { Type = "Basic 2", Count = 3, Modifiers = { Modifier1 } }
    },

    [5] = {
        { Type = "Basic 1", Count = 3, Modifiers = {} },
        { Type = "Basic 2", Count = 3, Modifiers = {} },
        { Type = "Basic 1", Count = 2, Modifiers = { Modifier2 } },
        { Type = "Elite 2", Count = 1, Modifiers = {} },
        { Type = "Basic 2", Count = 2, Modifiers = {} },
        { Type = "Basic 1", Count = 4, Modifiers = {}, Shield = 3 },
        { Type = "Basic 2", Count = 3, Modifiers = { Modifier1 } }
    },

    [6] = {
        { Type = "Basic 2", Count = 3, Modifiers = {} },
        { Type = "Basic 1", Count = 3, Modifiers = {} },
        { Type = "Basic 2", Count = 3, Modifiers = {} },
        { Type = "Basic 1", Count = 2, Modifiers = {} },
        { Type = "Basic 1", Count = 4, Modifiers = {} },
        { Type = "Basic 2", Count = 3, Modifiers = { Modifier1 } }
    },

    [7] = {
        { Type = "Basic 1", Count = 4, Modifiers = {} },
        { Type = "Basic 2", Count = 3, Modifiers = {} },
        { Type = "Basic 1", Count = 2, Modifiers = {} },
        { Type = "Elite 2", Count = 1, Modifiers = {} },
        { Type = "Basic 2", Count = 3, Modifiers = { Modifier2 } },
        { Type = "Basic 1", Count = 3, Modifiers = {} },
        { Type = "Basic 2", Count = 3, Modifiers = { Modifier1 } }
    },

    [8] = {
        { Type = "Basic 2", Count = 3, Modifiers = {} },
        { Type = "Basic 1", Count = 3, Modifiers = {} },
        { Type = "Basic 2", Count = 3, Modifiers = {} },
        { Type = "Basic 1", Count = 3, Modifiers = {} },
        { Type = "Basic 2", Count = 2, Modifiers = {} },
        { Type = "Basic 1", Count = 3, Modifiers = {}, Shield = 3 },
        { Type = "Basic 2", Count = 2, Modifiers = { Modifier1 } }
    },

    [9] = {
        { Type = "Basic 1", Count = 3, Modifiers = {} },
        { Type = "Basic 2", Count = 3, Modifiers = { Modifier2 } },
        { Type = "Basic 1", Count = 4, Modifiers = {} },
        { Type = "Basic 2", Count = 4, Modifiers = {} },
        { Type = "Basic 1", Count = 4, Modifiers = {}, Shield = 3 },
        { Type = "Basic 2", Count = 2, Modifiers = { Modifier1 } }
    },

    [10] = {
        { Type = "Basic 2", Count = 3, Modifiers = {} },
        { Type = "Basic 1", Count = 3, Modifiers = {} },
        { Type = "Basic 2", Count = 4, Modifiers = {} },
        { Type = "Elite 2", Count = 2, Modifiers = {} },
        { Type = "Basic 1", Count = 2, Modifiers = {} },
        { Type = "Basic 1", Count = 4, Modifiers = {}, Shield = 3 },
        { Type = "Basic 2", Count = 2, Modifiers = { Modifier1 } }
    },

    [11] = {
        { Type = "Basic 1", Count = 4, Modifiers = {} },
        { Type = "Basic 2", Count = 3, Modifiers = {} },
        { Type = "Basic 1", Count = 4, Modifiers = { Modifier2 } },
        { Type = "Basic 2", Count = 4, Modifiers = {} },
        { Type = "Basic 1", Count = 2, Modifiers = {} },
        { Type = "Elite 2", Count = 2, Modifiers = {}, Shield = 3 },
        { Type = "Basic 2", Count = 2, Modifiers = { Modifier1 } }
    },

    [12] = {
        { Type = "Basic 2", Count = 4, Modifiers = {} },
        { Type = "Basic 1", Count = 3, Modifiers = {} },
        { Type = "Basic 2", Count = 3, Modifiers = {} },
        { Type = "Basic 1", Count = 4, Modifiers = {} },
        { Type = "Basic 2", Count = 3, Modifiers = {} },
        { Type = "Elite 2", Count = 1, Modifiers = {}, Shield = 3 },
        { Type = "Basic 1", Count = 3, Modifiers = { Modifier1 } }
    },

    [13] = {
        { Type = "Basic 1", Count = 4, Modifiers = {} },
        { Type = "Basic 2", Count = 3, Modifiers = {} },
        { Type = "Basic 1", Count = 3, Modifiers = {} },
        { Type = "Basic 2", Count = 4, Modifiers = { Modifier2 } },
        { Type = "Elite 2", Count = 1, Modifiers = {} },
        { Type = "Basic 1", Count = 3, Modifiers = {} },
        { Type = "Basic 2", Count = 3, Modifiers = {}, Shield = 3 },
        { Type = "Basic 1", Count = 4, Modifiers = { Modifier1 } }
    },

    [14] = {
        { Type = "Basic 2", Count = 4, Modifiers = {} },
        { Type = "Basic 1", Count = 3, Modifiers = { Modifier1 } },
        { Type = "Basic 2", Count = 4, Modifiers = {} },
        { Type = "Basic 1", Count = 3, Modifiers = { Modifier2 } },
        { Type = "Elite 2", Count = 1, Modifiers = {} },
        { Type = "Basic 2", Count = 3, Modifiers = {} },
        { Type = "Basic 1", Count = 4, Modifiers = {}, Shield = 3 },
        { Type = "Basic 2", Count = 4, Modifiers = { Modifier1 } }
    },

    [15] = {
        { Type = "Basic 1", Count = 4, Modifiers = {} },
        { Type = "Basic 2", Count = 4, Modifiers = { Modifier1 } },
        { Type = "Boss 4", Count = 1, Modifiers = { "RetaliationCounter" } },
        { Type = "Basic 2", Count = 4, Modifiers = { Modifier2 } },
        { Type = "Basic 1", Count = 4, Modifiers = { Modifier1 } },
        { Type = "Basic 2", Count = 2, Modifiers = {} },
        { Type = "Elite 2", Count = 1, Modifiers = {} },
        { Type = "Basic 1", Count = 3, Modifiers = {}, Shield = 3 },
        { Type = "Basic 2", Count = 4, Modifiers = { Modifier1 } }
    }
}

return Act
