local Act = {}

Act.ProgressionIndex = 4
Act.Hidden = true

local Modifier1 = "Immunity"
local Modifier2 = "Sword"
local Modifier3 = "Shield"

Act.Waves = {
    [1] = {
        { Type = "Basic 1", Count = 5, Modifiers = { Modifier1, Modifier2, Modifier3 }, Speed = 3.5 },
        { Type = "Elite 1", Count = 4, Modifiers = { Modifier2 } },
        { Type = "Basic 1", Count = 2, Modifiers = { Modifier1, Modifier2, Modifier3 }, Speed = 3.5 },
        { Type = "Elite 1", Count = 5, Modifiers = { Modifier2 } }
    },

    [2] = {
        { Type = "Elite 1", Count = 4, Modifiers = { Modifier1, Modifier2, Modifier3 }, Speed = 3.5 },
        { Type = "Basic 1", Count = 4, Modifiers = {} },
        { Type = "Elite 1", Count = 4, Modifiers = { Modifier3 } },
        { Type = "Basic 1", Count = 4, Modifiers = {} }
    },

    [3] = {
        { Type = "Basic 1", Count = 5, Modifiers = { Modifier2 } },
        { Type = "Elite 1", Count = 4, Modifiers = { Modifier1 } },
        { Type = "Elite 2", Count = 1, Modifiers = { Modifier1 } },
        { Type = "Basic 1", Count = 4, Modifiers = { Modifier2 } },
        { Type = "Elite 1", Count = 3, Modifiers = {} }
    },

    [4] = {
        { Type = "Elite 1", Count = 5, Modifiers = {} },
        { Type = "Basic 1", Count = 4, Modifiers = { Modifier1 } },
        { Type = "Elite 1", Count = 5, Modifiers = { Modifier3 } },
        { Type = "Basic 1", Count = 3, Modifiers = {} }
    },

    [5] = {
        { Type = "Basic 1", Count = 3, Modifiers = {} },
        { Type = "Elite 1", Count = 5, Modifiers = { Modifier1, Modifier2, Modifier3 }, Speed = 3.5 },
        { Type = "Basic 1", Count = 5, Modifiers = { Modifier3 } },
        { Type = "Elite 1", Count = 5, Modifiers = { Modifier2 } }
    },

    [6] = {
        { Type = "Elite 1", Count = 5, Modifiers = { Modifier1, Modifier2, Modifier3 }, Speed = 3.5 },
        { Type = "Basic 1", Count = 5, Modifiers = {} },
        { Type = "Elite 1", Count = 5, Modifiers = { Modifier2 } },
        { Type = "Elite 2", Count = 1, Modifiers = {} },
        { Type = "Basic 1", Count = 2, Modifiers = {} }
    },

    [7] = {
        { Type = "Basic 1", Count = 5, Modifiers = {} },
        { Type = "Elite 1", Count = 5, Modifiers = { Modifier1, Modifier2, Modifier3 }, Speed = 3.5 },
        { Type = "Elite 3", Count = 2, Modifiers = {} },
        { Type = "Elite 2", Count = 2, Modifiers = {} },
        { Type = "Basic 1", Count = 5, Modifiers = {} }
    },

    [8] = {
        { Type = "Elite 1", Count = 5, Modifiers = { Modifier1, Modifier2 } },
        { Type = "Basic 1", Count = 2, Modifiers = { Modifier3 } },
        { Type = "Elite 1", Count = 4, Modifiers = { Modifier2 } },
        { Type = "Elite 1", Count = 5, Modifiers = {} },
        { Type = "Basic 1", Count = 3, Modifiers = {} }
    },

    [9] = {
        { Type = "Basic 1", Count = 4, Modifiers = { Modifier1, Modifier2, Modifier3 }, Speed = 3.5 },
        { Type = "Elite 1", Count = 5, Modifiers = {} },
        { Type = "Basic 1", Count = 5, Modifiers = { Modifier2 } },
        { Type = "Elite 1", Count = 5, Modifiers = { Modifier3 } },
        { Type = "Basic 1", Count = 1, Modifiers = {} }
    },

    [10] = {
        { Type = "Elite 3", Count = 2, Modifiers = {} },
        { Type = "Basic 1", Count = 5, Modifiers = { Modifier1, Modifier2, Modifier3 }, Speed = 3.5 },
        { Type = "Elite 1", Count = 4, Modifiers = {} },
        { Type = "Basic 1", Count = 4, Modifiers = { Modifier2 } },
        { Type = "Elite 1", Count = 4, Modifiers = { Modifier3 } },
        { Type = "Elite 2", Count = 1, Modifiers = {} }
    },

    [11] = {
        { Type = "Basic 1", Count = 5, Modifiers = { Modifier3 } },
        { Type = "Elite 1", Count = 3, Modifiers = {} },
        { Type = "Basic 1", Count = 5, Modifiers = { Modifier2 } },
        { Type = "Elite 1", Count = 3, Modifiers = { Modifier3 } },
        { Type = "Basic 1", Count = 5, Modifiers = {} }
    },

    [12] = {
        { Type = "Elite 2", Count = 1, Modifiers = {} },
        { Type = "Basic 1", Count = 4, Modifiers = { Modifier1, Modifier2 } },
        { Type = "Elite 1", Count = 3, Modifiers = {} },
        { Type = "Elite 3", Count = 2, Modifiers = {} },
        { Type = "Basic 1", Count = 3, Modifiers = { Modifier2 } },
        { Type = "Elite 1", Count = 5, Modifiers = { Modifier3 } },
        { Type = "Elite 2", Count = 3, Modifiers = {} }
    },

    [13] = {
        { Type = "Basic 1", Count = 5, Modifiers = { Modifier1, Modifier2, Modifier3 }, Speed = 3.5 },
        { Type = "Elite 1", Count = 5, Modifiers = {} },
        { Type = "Basic 1", Count = 5, Modifiers = { Modifier2 } },
        { Type = "Elite 1", Count = 5, Modifiers = { Modifier3 } },
        { Type = "Basic 1", Count = 5, Modifiers = {} }
    },

    [14] = {
        { Type = "Basic 1", Count = 2, Modifiers = { Modifier1, Modifier2 } },
        { Type = "Elite 2", Count = 2, Modifiers = {} },
        { Type = "Elite 1", Count = 5, Modifiers = {} },
        { Type = "Elite 1", Count = 5, Modifiers = {} },
        { Type = "Basic 1", Count = 5, Modifiers = { Modifier2 } },
        { Type = "Elite 1", Count = 5, Modifiers = { Modifier3 } },
        { Type = "Elite 2", Count = 2, Modifiers = {} }
    },

    [15] = {
        { Type = "Boss 4", Count = 1, Modifiers = { Modifier1, Modifier2, Modifier3 } },
        { Type = "Elite 1", Count = 5, Modifiers = {} },
        { Type = "Elite 2", Count = 1, Modifiers = {} },
        { Type = "Basic 1", Count = 5, Modifiers = { Modifier1, Modifier2, Modifier3 }, Speed = 3.5 },
        { Type = "Elite 1", Count = 5, Modifiers = {} },
        { Type = "Basic 1", Count = 5, Modifiers = { Modifier2 } },
        { Type = "Basic 1", Count = 5, Modifiers = { Modifier3 } }
    }
}

return Act
