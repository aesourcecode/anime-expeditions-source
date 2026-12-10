local Act = {}

local Modifier1 = "Veil"
local Modifier2 = "Sword"
local Modifier3 = "Explosive"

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
        { Type = "Basic 1", Count = 1, Modifiers = { Modifier1 } },
        { Type = "Basic 2", Count = 3, Modifiers = { Modifier2 } }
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
        { Type = "Basic 2", Count = 1, Modifiers = { Modifier1 } },
        { Type = "Basic 2", Count = 3, Modifiers = { Modifier3 } }
    },

    [9] = {
        { Type = "Basic 1", Count = 2, Modifiers = {} },
        { Type = "Basic 2", Count = 3, Modifiers = {} },
        { Type = "Basic 1", Count = 3, Modifiers = {} },
        { Type = "Basic 2", Count = 3, Modifiers = {} }
    },

    [10] = {
        { Type = "Basic 2", Count = 4, Modifiers = {} },
        { Type = "Basic 1", Count = 1, Modifiers = { Modifier2 } },
        { Type = "Basic 2", Count = 3, Modifiers = {} },
        { Type = "Basic 1", Count = 3, Modifiers = {} },
        { Type = "Elite 3", Count = 1, Modifiers = {} },
        { Type = "Basic 1", Count = 3, Modifiers = { Modifier3 } }
    },

    [11] = {
        { Type = "Basic 1", Count = 1, Modifiers = { Modifier1 } },
        { Type = "Basic 2", Count = 5, Modifiers = {} },
        { Type = "Basic 1", Count = 2, Modifiers = { Modifier2 } },
        { Type = "Basic 2", Count = 4, Modifiers = {} }
    },

    [12] = {
        { Type = "Basic 2", Count = 3, Modifiers = {} },
        { Type = "Basic 1", Count = 1, Modifiers = { Modifier1 } },
        { Type = "Basic 2", Count = 4, Modifiers = {} },
        { Type = "Basic 1", Count = 3, Modifiers = { Modifier2 } },
        { Type = "Elite 3", Count = 1, Modifiers = {} },
        { Type = "Basic 2", Count = 2, Modifiers = { Modifier3 } }
    },

    [13] = {
        { Type = "Basic 1", Count = 3, Modifiers = {} },
        { Type = "Basic 2", Count = 3, Modifiers = {} },
        { Type = "Basic 1", Count = 3, Modifiers = { Modifier2 } },
        { Type = "Basic 2", Count = 4, Modifiers = {} }
    },

    [14] = {
        { Type = "Basic 2", Count = 6, Modifiers = {} },
        { Type = "Basic 1", Count = 1, Modifiers = { Modifier1 } },
        { Type = "Basic 2", Count = 3, Modifiers = { Modifier2 } },
        { Type = "Basic 1", Count = 4, Modifiers = {} },
        { Type = "Elite 3", Count = 1, Modifiers = {} },
        { Type = "Basic 2", Count = 3, Modifiers = { Modifier3 } }
    },

    [15] = {
        { Type = "Basic 1", Count = 1, Modifiers = { Modifier1 } },
        { Type = "Basic 2", Count = 6, Modifiers = {} },
        { Type = "Basic 1", Count = 3, Modifiers = { Modifier2 } },
        { Type = "Boss 6", Count = 1, Modifiers = {} },
        { Type = "Basic 2", Count = 4, Modifiers = {} },
        { Type = "Basic 1", Count = 3, Modifiers = { Modifier3 } }
    }
}

return Act
