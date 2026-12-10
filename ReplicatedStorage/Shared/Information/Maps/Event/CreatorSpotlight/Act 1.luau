local Act = {}

Act.ProgressionIndex = 1

local Modifier1 = nil
local Modifier2 = nil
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
        { Type = "Elite 1", Count = 1, Modifiers = {} },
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
        { Type = "Elite 1", Count = 1, Modifiers = {} },
        { Type = "Basic 2", Count = 2, Modifiers = {} },
        { Type = "Basic 1", Count = 4, Modifiers = {} },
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
        { Type = "Elite 1", Count = 1, Modifiers = {} },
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
        { Type = "Basic 1", Count = 3, Modifiers = {} },
        { Type = "Basic 2", Count = 2, Modifiers = { Modifier1 } }
    },

    [9] = {
        { Type = "Basic 1", Count = 3, Modifiers = {} },
        { Type = "Basic 2", Count = 3, Modifiers = { Modifier2 } },
        { Type = "Basic 1", Count = 4, Modifiers = {} },
        { Type = "Basic 2", Count = 4, Modifiers = {} },
        { Type = "Basic 1", Count = 4, Modifiers = {} },
        { Type = "Basic 2", Count = 2, Modifiers = { Modifier1 } }
    },

    [10] = {
        { Type = "Basic 2", Count = 3, Modifiers = {} },
        { Type = "Basic 1", Count = 3, Modifiers = {} },
        { Type = "Basic 2", Count = 4, Modifiers = {} },
        { Type = "Elite 1", Count = 2, Modifiers = {} },
        { Type = "Basic 1", Count = 2, Modifiers = {} },
        { Type = "Basic 1", Count = 4, Modifiers = {} },
        { Type = "Basic 2", Count = 2, Modifiers = { Modifier1 } }
    },

    [11] = {
        { Type = "Basic 1", Count = 4, Modifiers = {} },
        { Type = "Basic 2", Count = 3, Modifiers = {} },
        { Type = "Basic 1", Count = 4, Modifiers = { Modifier2 } },
        { Type = "Basic 2", Count = 4, Modifiers = {} },
        { Type = "Basic 1", Count = 2, Modifiers = {} },
        { Type = "Elite 1", Count = 2, Modifiers = {} },
        { Type = "Basic 2", Count = 2, Modifiers = { Modifier1 } }
    },

    [12] = {
        { Type = "Basic 2", Count = 3, Modifiers = {} },
        { Type = "Basic 1", Count = 3, Modifiers = {} },
        { Type = "Basic 2", Count = 4, Modifiers = {} },
        { Type = "Elite 1", Count = 2, Modifiers = {} },
        { Type = "Basic 1", Count = 2, Modifiers = {} },
        { Type = "Basic 1", Count = 4, Modifiers = {} },
        { Type = "Basic 2", Count = 2, Modifiers = { Modifier1 } }
    },

    [13] = {
        { Type = "Basic 1", Count = 4, Modifiers = {} },
        { Type = "Basic 2", Count = 3, Modifiers = {} },
        { Type = "Basic 1", Count = 4, Modifiers = { Modifier2 } },
        { Type = "Basic 2", Count = 4, Modifiers = {} },
        { Type = "Basic 1", Count = 2, Modifiers = {} },
        { Type = "Elite 1", Count = 2, Modifiers = {} },
        { Type = "Basic 2", Count = 2, Modifiers = { Modifier1 } }
    },

    [14] = {
        { Type = "Basic 2", Count = 3, Modifiers = {} },
        { Type = "Basic 1", Count = 3, Modifiers = {} },
        { Type = "Basic 2", Count = 4, Modifiers = {} },
        { Type = "Elite 1", Count = 2, Modifiers = {} },
        { Type = "Basic 1", Count = 2, Modifiers = {} },
        { Type = "Basic 1", Count = 4, Modifiers = {} },
        { Type = "Basic 2", Count = 2, Modifiers = { Modifier1 } }
    },

    [15] = {
        { Type = "Basic 1", Count = 4, Modifiers = {} },
        { Type = "Basic 2", Count = 3, Modifiers = {} },
        { Type = "Basic 1", Count = 4, Modifiers = { Modifier2 } },
        { Type = "Basic 2", Count = 4, Modifiers = {} },
        { Type = "Basic 1", Count = 2, Modifiers = {} },
        { Type = "Elite 1", Count = 2, Modifiers = {} },
        { Type = "Basic 2", Count = 2, Modifiers = { Modifier1 } }
    },

    [16] = {
        { Type = "Basic 2", Count = 3, Modifiers = {} },
        { Type = "Basic 1", Count = 3, Modifiers = {} },
        { Type = "Basic 2", Count = 4, Modifiers = {} },
        { Type = "Elite 1", Count = 2, Modifiers = {} },
        { Type = "Basic 1", Count = 2, Modifiers = {} },
        { Type = "Basic 1", Count = 4, Modifiers = {} },
        { Type = "Basic 2", Count = 2, Modifiers = { Modifier1 } }
    },

    [17] = {
        { Type = "Basic 1", Count = 4, Modifiers = {} },
        { Type = "Basic 2", Count = 3, Modifiers = {} },
        { Type = "Basic 1", Count = 4, Modifiers = { Modifier2 } },
        { Type = "Basic 2", Count = 4, Modifiers = {} },
        { Type = "Basic 1", Count = 2, Modifiers = {} },
        { Type = "Elite 1", Count = 2, Modifiers = {} },
        { Type = "Basic 2", Count = 2, Modifiers = { Modifier1 } }
    },

    [18] = {
        { Type = "Basic 2", Count = 3, Modifiers = {} },
        { Type = "Basic 1", Count = 3, Modifiers = {} },
        { Type = "Basic 2", Count = 4, Modifiers = {} },
        { Type = "Elite 1", Count = 2, Modifiers = {} },
        { Type = "Basic 1", Count = 2, Modifiers = {} },
        { Type = "Basic 1", Count = 4, Modifiers = {} },
        { Type = "Basic 2", Count = 2, Modifiers = { Modifier1 } }
    },

    [19] = {
        { Type = "Basic 1", Count = 4, Modifiers = {} },
        { Type = "Basic 2", Count = 3, Modifiers = {} },
        { Type = "Basic 1", Count = 4, Modifiers = { Modifier2 } },
        { Type = "Basic 2", Count = 4, Modifiers = {} },
        { Type = "Basic 1", Count = 2, Modifiers = {} },
        { Type = "Elite 1", Count = 2, Modifiers = {} },
        { Type = "Basic 2", Count = 2, Modifiers = { Modifier1 } }
    },

    [20] = {
        { Type = "Basic 2", Count = 3, Modifiers = {} },
        { Type = "Basic 1", Count = 3, Modifiers = {} },
        { Type = "Basic 2", Count = 4, Modifiers = {} },
        { Type = "Elite 1", Count = 2, Modifiers = {} },
        { Type = "Basic 1", Count = 2, Modifiers = {} },
        { Type = "Basic 1", Count = 4, Modifiers = {} },
        { Type = "Basic 2", Count = 2, Modifiers = { Modifier1 } }
    },

    [21] = {
        { Type = "Basic 1", Count = 4, Modifiers = {} },
        { Type = "Basic 2", Count = 3, Modifiers = {} },
        { Type = "Basic 1", Count = 4, Modifiers = { Modifier2 } },
        { Type = "Basic 2", Count = 4, Modifiers = {} },
        { Type = "Basic 1", Count = 2, Modifiers = {} },
        { Type = "Elite 1", Count = 2, Modifiers = {} },
        { Type = "Basic 2", Count = 2, Modifiers = { Modifier1 } }
    },

    [22] = {
        { Type = "Basic 2", Count = 3, Modifiers = {} },
        { Type = "Basic 1", Count = 3, Modifiers = {} },
        { Type = "Basic 2", Count = 4, Modifiers = {} },
        { Type = "Elite 1", Count = 2, Modifiers = {} },
        { Type = "Basic 1", Count = 2, Modifiers = {} },
        { Type = "Basic 1", Count = 4, Modifiers = {} },
        { Type = "Basic 2", Count = 2, Modifiers = { Modifier1 } }
    },

    [23] = {
        { Type = "Basic 1", Count = 4, Modifiers = {} },
        { Type = "Basic 2", Count = 3, Modifiers = {} },
        { Type = "Basic 1", Count = 4, Modifiers = { Modifier2 } },
        { Type = "Basic 2", Count = 4, Modifiers = {} },
        { Type = "Basic 1", Count = 2, Modifiers = {} },
        { Type = "Elite 1", Count = 2, Modifiers = {} },
        { Type = "Basic 2", Count = 2, Modifiers = { Modifier1 } }
    },

    [24] = {
        { Type = "Basic 2", Count = 4, Modifiers = {} },
        { Type = "Basic 1", Count = 3, Modifiers = { Modifier1 } },
        { Type = "Basic 2", Count = 4, Modifiers = {} },
        { Type = "Basic 1", Count = 3, Modifiers = { Modifier2 } },
        { Type = "Elite 1", Count = 1, Modifiers = {} },
        { Type = "Basic 2", Count = 3, Modifiers = {} },
        { Type = "Basic 1", Count = 4, Modifiers = {} },
        { Type = "Basic 2", Count = 4, Modifiers = { Modifier1 } }
    },

    [25] = {
        { Type = "Basic 2", Count = 3, Modifiers = {} },
        { Type = "Basic 1", Count = 3, Modifiers = {} },
        { Type = "Basic 2", Count = 4, Modifiers = {} },
        { Type = "Elite 1", Count = 2, Modifiers = {} },
        { Type = "Basic 1", Count = 2, Modifiers = {} },
        { Type = "Basic 1", Count = 4, Modifiers = {} },
        { Type = "Basic 2", Count = 2, Modifiers = { Modifier1 } }
    },

    [26] = {
        { Type = "Basic 1", Count = 4, Modifiers = {} },
        { Type = "Basic 2", Count = 3, Modifiers = {} },
        { Type = "Basic 1", Count = 4, Modifiers = { Modifier2 } },
        { Type = "Basic 2", Count = 4, Modifiers = {} },
        { Type = "Basic 1", Count = 2, Modifiers = {} },
        { Type = "Elite 1", Count = 2, Modifiers = {} },
        { Type = "Basic 2", Count = 2, Modifiers = { Modifier1 } }
    },

    [27] = {
        { Type = "Basic 2", Count = 3, Modifiers = {} },
        { Type = "Basic 1", Count = 3, Modifiers = {} },
        { Type = "Basic 2", Count = 4, Modifiers = {} },
        { Type = "Elite 1", Count = 2, Modifiers = {} },
        { Type = "Basic 1", Count = 2, Modifiers = {} },
        { Type = "Basic 1", Count = 4, Modifiers = {} },
        { Type = "Basic 2", Count = 2, Modifiers = { Modifier1 } }
    },

    [28] = {
        { Type = "Basic 2", Count = 3, Modifiers = {} },
        { Type = "Basic 1", Count = 3, Modifiers = {} },
        { Type = "Basic 2", Count = 4, Modifiers = {} },
        { Type = "Elite 1", Count = 2, Modifiers = {} },
        { Type = "Basic 1", Count = 2, Modifiers = {} },
        { Type = "Basic 1", Count = 4, Modifiers = {} },
        { Type = "Basic 2", Count = 2, Modifiers = { Modifier1 } }
    },

    [29] = {
        { Type = "Basic 1", Count = 4, Modifiers = {} },
        { Type = "Basic 2", Count = 3, Modifiers = {} },
        { Type = "Basic 1", Count = 4, Modifiers = { Modifier2 } },
        { Type = "Basic 2", Count = 4, Modifiers = {} },
        { Type = "Basic 1", Count = 2, Modifiers = {} },
        { Type = "Elite 1", Count = 2, Modifiers = {} },
        { Type = "Basic 2", Count = 2, Modifiers = { Modifier1 } }
    },
    [30] = {
        { Type = "Basic 1", Count = 4, Modifiers = {} },
        { Type = "Basic 2", Count = 4, Modifiers = { Modifier1 } },
        { Type = "Boss 1", Count = 1, Modifiers = {} },
        { Type = "Basic 2", Count = 4, Modifiers = { Modifier2 } },
        { Type = "Basic 1", Count = 4, Modifiers = { Modifier1 } },
        { Type = "Basic 2", Count = 2, Modifiers = {} },
        { Type = "Elite 1", Count = 1, Modifiers = {} },
        { Type = "Basic 1", Count = 3, Modifiers = {} },
        { Type = "Basic 2", Count = 4, Modifiers = { Modifier1 } }
    }
}

return Act
