local Act = {}

Act.ProgressionIndex = 3
Act.Scaling = require(script.Parent.Parent.Parent.Parent.FourthGateBalance)["Act 3"]

local Modifier1 = "Burrowing"
local Modifier2 = "Sword"
local Modifier3 = "Burrowing"

Act.Waves = {
    [1] = {
        { Type = "Basic 1", Count = 2, Modifiers = {} },
        { Type = "Basic 2", Count = 2, Modifiers = {} },
        { Type = "Basic 1", Count = 3, Modifiers = {} },
        { Type = "Basic 2", Count = 3, Modifiers = {} },
        { Type = "Basic 1", Count = 3, Modifiers = {} },
        { Type = "Basic 2", Count = 3, Modifiers = {} }
    },

    [2] = {
        { Type = "Basic 1", Count = 2, Modifiers = {} },
        { Type = "Basic 2", Count = 2, Modifiers = {} },
        { Type = "Basic 1", Count = 3, Modifiers = {} },
        { Type = "Basic 2", Count = 2, Modifiers = {} },
        { Type = "Basic 1", Count = 3, Modifiers = {} },
        { Type = "Basic 2", Count = 4, Modifiers = {} }
    },

    [3] = {
        { Type = "Basic 1", Count = 2, Modifiers = {} },
        { Type = "Basic 2", Count = 3, Modifiers = {} },
        { Type = "Basic 1", Count = 2, Modifiers = {} },
        { Type = "Elite 3", Count = 1, Modifiers = {} },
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
        { Type = "Basic 2", Count = 3, Modifiers = {} }
    },

    [5] = {
        { Type = "Basic 1", Count = 3, Modifiers = {} },
        { Type = "Basic 2", Count = 3, Modifiers = {} },
        { Type = "Basic 1", Count = 2, Modifiers = { Modifier2 } },
        { Type = "Elite 3", Count = 1, Modifiers = {} },
        { Type = "Basic 2", Count = 4, Modifiers = {} },
        { Type = "Basic 1", Count = 1, Modifiers = { Modifier3 } },
        { Type = "Basic 2", Count = 1, Modifiers = {} }
    },

    [6] = {
        { Type = "Basic 2", Count = 3, Modifiers = {} },
        { Type = "Basic 1", Count = 3, Modifiers = {} },
        { Type = "Basic 2", Count = 3, Modifiers = {} },
        { Type = "Basic 1", Count = 2, Modifiers = {} },
        { Type = "Basic 1", Count = 4, Modifiers = {} },
        { Type = "Basic 2", Count = 3, Modifiers = {} }
    },

    [7] = {
        { Type = "Basic 1", Count = 4, Modifiers = {} },
        { Type = "Basic 2", Count = 3, Modifiers = {} },
        { Type = "Basic 1", Count = 2, Modifiers = {} },
        { Type = "Elite 3", Count = 1, Modifiers = {} },
        { Type = "Basic 2", Count = 3, Modifiers = { Modifier2 } },
        { Type = "Basic 1", Count = 3, Modifiers = {} },
        { Type = "Basic 2", Count = 3, Modifiers = {} }
    },

    [8] = {
        { Type = "Basic 2", Count = 3, Modifiers = {} },
        { Type = "Basic 1", Count = 3, Modifiers = {} },
        { Type = "Basic 2", Count = 3, Modifiers = {} },
        { Type = "Basic 1", Count = 3, Modifiers = {} },
        { Type = "Basic 2", Count = 4, Modifiers = {} },
        { Type = "Basic 1", Count = 1, Modifiers = { Modifier3 } },
        { Type = "Basic 2", Count = 2, Modifiers = {} }
    },

    [9] = {
        { Type = "Basic 1", Count = 4, Modifiers = {} },
        { Type = "Basic 2", Count = 3, Modifiers = { Modifier2 } },
        { Type = "Basic 1", Count = 4, Modifiers = {} },
        { Type = "Basic 2", Count = 4, Modifiers = {} },
        { Type = "Basic 1", Count = 1, Modifiers = { Modifier3 } },
        { Type = "Basic 2", Count = 4, Modifiers = {} }
    },

    [10] = {
        { Type = "Basic 2", Count = 3, Modifiers = {} },
        { Type = "Basic 1", Count = 3, Modifiers = {} },
        { Type = "Basic 2", Count = 4, Modifiers = {} },
        { Type = "Elite 3", Count = 2, Modifiers = {} },
        { Type = "Basic 1", Count = 4, Modifiers = {} },
        { Type = "Basic 1", Count = 1, Modifiers = { Modifier3 } },
        { Type = "Basic 2", Count = 3, Modifiers = {} }
    },

    [11] = {
        { Type = "Basic 1", Count = 4, Modifiers = {} },
        { Type = "Basic 2", Count = 3, Modifiers = {} },
        { Type = "Basic 1", Count = 4, Modifiers = { Modifier2 } },
        { Type = "Basic 2", Count = 4, Modifiers = {} },
        { Type = "Basic 1", Count = 3, Modifiers = {} },
        { Type = "Elite 3", Count = 1, Modifiers = { Modifier3 } },
        { Type = "Basic 2", Count = 2, Modifiers = {} }
    },

    [12] = {
        { Type = "Basic 2", Count = 4, Modifiers = {} },
        { Type = "Basic 1", Count = 3, Modifiers = {} },
        { Type = "Basic 2", Count = 3, Modifiers = {} },
        { Type = "Basic 1", Count = 4, Modifiers = {} },
        { Type = "Basic 2", Count = 3, Modifiers = {} },
        { Type = "Elite 3", Count = 1, Modifiers = { Modifier3 } },
        { Type = "Basic 1", Count = 3, Modifiers = {} }
    },

    [13] = {
        { Type = "Basic 1", Count = 4, Modifiers = {} },
        { Type = "Basic 2", Count = 3, Modifiers = {} },
        { Type = "Basic 1", Count = 4, Modifiers = {} },
        { Type = "Basic 2", Count = 4, Modifiers = { Modifier2 } },
        { Type = "Elite 3", Count = 1, Modifiers = {} },
        { Type = "Basic 1", Count = 4, Modifiers = {} },
        { Type = "Basic 2", Count = 1, Modifiers = { Modifier3 } },
        { Type = "Basic 1", Count = 4, Modifiers = {} }
    },

    [14] = {
        { Type = "Basic 2", Count = 4, Modifiers = {} },
        { Type = "Basic 1", Count = 4, Modifiers = {} },
        { Type = "Basic 2", Count = 4, Modifiers = {} },
        { Type = "Basic 1", Count = 4, Modifiers = { Modifier2 } },
        { Type = "Elite 3", Count = 1, Modifiers = {} },
        { Type = "Basic 2", Count = 4, Modifiers = {} },
        { Type = "Basic 1", Count = 1, Modifiers = { Modifier3 } },
        { Type = "Basic 2", Count = 4, Modifiers = {} }
    },

    [15] = {
        { Type = "Basic 1", Count = 4, Modifiers = {} },
        { Type = "Basic 2", Count = 4, Modifiers = {} },
        { Type = "Boss 3", Count = 1, Modifiers = {} },
        { Type = "Basic 2", Count = 4, Modifiers = { Modifier2 } },
        { Type = "Basic 1", Count = 4, Modifiers = {} },
        { Type = "Basic 2", Count = 2, Modifiers = {} },
        { Type = "Elite 3", Count = 3, Modifiers = {} },
        { Type = "Basic 1", Count = 1, Modifiers = { Modifier3 } },
        { Type = "Basic 2", Count = 4, Modifiers = {} }
    }
}

return Act
