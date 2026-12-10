local Act = {}

local Modifier1 = "Immunity"
local Modifier2 = "Tank"
local Modifier3 = "Sprinter"

Act.Waves = {
    [1] = { -- iteration index
        [1] = {
            { Type = "Basic 1", Count = 5, Modifiers = { Modifier1, Modifier2, Modifier3 }, Speed = 3.5 },
            { Type = "Basic 2", Count = 4, Modifiers = { Modifier2 } },
            { Type = "Basic 1", Count = 2, Modifiers = { Modifier1, Modifier2, Modifier3 }, Speed = 3.5 },
            { Type = "Basic 2", Count = 5, Modifiers = { Modifier2 } }
        },

        [2] = {
            { Type = "Basic 2", Count = 4, Modifiers = { Modifier1, Modifier2, Modifier3 }, Speed = 3.5 },
            { Type = "Basic 1", Count = 4, Modifiers = {} },
            { Type = "Basic 2", Count = 4, Modifiers = { Modifier3 } },
            { Type = "Basic 1", Count = 4, Modifiers = {} }
        },

        [3] = {
            { Type = "Basic 1", Count = 5, Modifiers = { Modifier2 } },
            { Type = "Basic 2", Count = 4, Modifiers = { Modifier1 } },
            { Type = "Elite 1", Count = 1, Modifiers = { Modifier1 } },
            { Type = "Basic 1", Count = 4, Modifiers = { Modifier2 } },
            { Type = "Basic 2", Count = 3, Modifiers = {} }
        },

        [4] = {
            { Type = "Basic 2", Count = 5, Modifiers = {} },
            { Type = "Basic 1", Count = 4, Modifiers = { Modifier1 } },
            { Type = "Basic 2", Count = 5, Modifiers = { Modifier3 } },
            { Type = "Basic 1", Count = 3, Modifiers = {} }
        },

        [5] = {
            { Type = "Basic 1", Count = 3, Modifiers = {} },
            { Type = "Basic 2", Count = 5, Modifiers = { Modifier1, Modifier2, Modifier3 }, Speed = 3.5 },
            { Type = "Basic 1", Count = 5, Modifiers = { Modifier3 } },
            { Type = "Basic 2", Count = 5, Modifiers = { Modifier2 } }
        },

        [6] = {
            { Type = "Basic 2", Count = 5, Modifiers = { Modifier1, Modifier2, Modifier3 }, Speed = 3.5 },
            { Type = "Basic 1", Count = 5, Modifiers = {} },
            { Type = "Basic 2", Count = 5, Modifiers = { Modifier2 } },
            { Type = "Elite 1", Count = 1, Modifiers = {} },
            { Type = "Basic 1", Count = 2, Modifiers = {} }
        },

        [7] = {
            { Type = "Basic 1", Count = 5, Modifiers = {} },
            { Type = "Basic 2", Count = 5, Modifiers = { Modifier1, Modifier2, Modifier3 }, Speed = 3.5 },
            { Type = "Elite 2", Count = 2, Modifiers = {} },
            { Type = "Elite 3", Count = 2, Modifiers = {} },
            { Type = "Basic 1", Count = 5, Modifiers = {} }
        },

        [8] = {
            { Type = "Basic 2", Count = 5, Modifiers = { Modifier1, Modifier2 } },
            { Type = "Basic 1", Count = 2, Modifiers = { Modifier3 } },
            { Type = "Basic 2", Count = 4, Modifiers = { Modifier2 } },
            { Type = "Basic 2", Count = 5, Modifiers = {} },
            { Type = "Basic 1", Count = 3, Modifiers = {} }
        },

        [9] = {
            { Type = "Basic 1", Count = 4, Modifiers = { Modifier1, Modifier2, Modifier3 }, Speed = 3.5 },
            { Type = "Basic 2", Count = 5, Modifiers = {} },
            { Type = "Basic 1", Count = 5, Modifiers = { Modifier2 } },
            { Type = "Basic 2", Count = 5, Modifiers = { Modifier3 } },
            { Type = "Basic 1", Count = 1, Modifiers = {} }
        },

        [10] = {
            { Type = "Elite 2", Count = 2, Modifiers = {} },
            { Type = "Boss 1", Count = 1, Modifiers = { "Bulwark" } },
            { Type = "Basic 1", Count = 5, Modifiers = { Modifier1, Modifier2, Modifier3 }, Speed = 3.5 },
            { Type = "Basic 2", Count = 4, Modifiers = {} },
            { Type = "Basic 1", Count = 4, Modifiers = { Modifier2 } },
            { Type = "Basic 2", Count = 4, Modifiers = { Modifier3 } },
            { Type = "Elite 3", Count = 1, Modifiers = {} }
        },

        [11] = {
            { Type = "Basic 1", Count = 5, Modifiers = { Modifier3 } },
            { Type = "Basic 2", Count = 3, Modifiers = {} },
            { Type = "Basic 1", Count = 5, Modifiers = { Modifier2 } },
            { Type = "Basic 2", Count = 3, Modifiers = { Modifier3 } },
            { Type = "Basic 1", Count = 5, Modifiers = {} }
        },

        [12] = {
            { Type = "Elite 1", Count = 1, Modifiers = {} },
            { Type = "Basic 1", Count = 4, Modifiers = { Modifier1, Modifier2 } },
            { Type = "Basic 2", Count = 3, Modifiers = {} },
            { Type = "Elite 2", Count = 2, Modifiers = {} },
            { Type = "Basic 1", Count = 3, Modifiers = { Modifier2 } },
            { Type = "Basic 2", Count = 5, Modifiers = { Modifier3 } },
            { Type = "Elite 3", Count = 3, Modifiers = {} }
        },

        [13] = {
            { Type = "Basic 1", Count = 5, Modifiers = { Modifier1, Modifier2, Modifier3 }, Speed = 3.5 },
            { Type = "Basic 2", Count = 5, Modifiers = {} },
            { Type = "Basic 1", Count = 5, Modifiers = { Modifier2 } },
            { Type = "Basic 2", Count = 5, Modifiers = { Modifier3 } },
            { Type = "Basic 1", Count = 5, Modifiers = {} }
        },

        [14] = {
            { Type = "Basic 1", Count = 2, Modifiers = { Modifier1, Modifier2 } },
            { Type = "Elite 3", Count = 2, Modifiers = {} },
            { Type = "Basic 2", Count = 5, Modifiers = {} },
            { Type = "Basic 2", Count = 5, Modifiers = {} },
            { Type = "Basic 1", Count = 5, Modifiers = { Modifier2 } },
            { Type = "Basic 2", Count = 5, Modifiers = { Modifier3 } },
            { Type = "Elite 3", Count = 2, Modifiers = {} }
        },

        [15] = {
            { Type = "Basic 2", Count = 5, Modifiers = {} },
            { Type = "Elite 3", Count = 1, Modifiers = {} },
            { Type = "Basic 1", Count = 5, Modifiers = { Modifier1, Modifier2, Modifier3 }, Speed = 3.5 },
            { Type = "Basic 2", Count = 5, Modifiers = {} },
            { Type = "Basic 1", Count = 5, Modifiers = { Modifier2 } },
            { Type = "Basic 1", Count = 5, Modifiers = { Modifier3 } }
        }
    },

    [2] = {
        [10] = {
            { Type = "Elite 2", Count = 2, Modifiers = {} },
            { Type = "Boss 2", Count = 1, Modifiers = { "RetaliationCounter" } },
            { Type = "Basic 1", Count = 5, Modifiers = { Modifier1, Modifier2, Modifier3 }, Speed = 3.5 },
            { Type = "Basic 2", Count = 4, Modifiers = {} },
            { Type = "Basic 1", Count = 4, Modifiers = { Modifier2 } },
            { Type = "Basic 2", Count = 4, Modifiers = { Modifier3 } },
            { Type = "Elite 3", Count = 1, Modifiers = {} }
        }
    },

    [3] = {
        [10] = {
            { Type = "Elite 2", Count = 2, Modifiers = {} },
            { Type = "Boss 3", Count = 1, Modifiers = { "Greed" } },
            { Type = "Basic 1", Count = 5, Modifiers = { Modifier1, Modifier2, Modifier3 }, Speed = 3.5 },
            { Type = "Basic 2", Count = 4, Modifiers = {} },
            { Type = "Basic 1", Count = 4, Modifiers = { Modifier2 } },
            { Type = "Basic 2", Count = 4, Modifiers = { Modifier3 } },
            { Type = "Elite 3", Count = 1, Modifiers = {} }
        }
    }
}

return Act.Waves
