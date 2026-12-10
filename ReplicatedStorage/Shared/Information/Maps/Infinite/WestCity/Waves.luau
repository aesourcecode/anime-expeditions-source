local Act = {}

local Modifier1 = nil --Shield
local Modifier2 = "Stunner"
local Modifier3 = "Splitter"

Act.Waves = {
    [1] = {
        [1] = {
            { Type = "Basic 1", Count = 2, Modifiers = {} },
            { Type = "Basic 2", Count = 2, Modifiers = {}, Shield = 10 },
            { Type = "Basic 1", Count = 3, Modifiers = {} },
            { Type = "Basic 2", Count = 3, Modifiers = {} },
            { Type = "Basic 1", Count = 3, Modifiers = {} },
            { Type = "Basic 2", Count = 3, Modifiers = {} }
        },

        [2] = {
            { Type = "Basic 1", Count = 2, Modifiers = {} },
            { Type = "Basic 2", Count = 2, Modifiers = {}, Shield = 10 },
            { Type = "Basic 1", Count = 3, Modifiers = {} },
            { Type = "Basic 2", Count = 2, Modifiers = {} },
            { Type = "Basic 1", Count = 3, Modifiers = {} },
            { Type = "Basic 2", Count = 4, Modifiers = {} }
        },

        [3] = {
            { Type = "Basic 1", Count = 2, Modifiers = {} },
            { Type = "Basic 2", Count = 3, Modifiers = {}, Shield = 10 },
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
            { Type = "Basic 2", Count = 3, Modifiers = {}, Shield = 10 }
        },

        [5] = {
            { Type = "Basic 1", Count = 3, Modifiers = {} },
            { Type = "Basic 2", Count = 3, Modifiers = {} },
            { Type = "Basic 1", Count = 2, Modifiers = { Modifier2 } },
            { Type = "Elite 1", Count = 1, Modifiers = {} },
            { Type = "Basic 2", Count = 4, Modifiers = {} },
            { Type = "Basic 1", Count = 1, Modifiers = { Modifier3 } },
            { Type = "Basic 2", Count = 1, Modifiers = {}, Shield = 10 }
        },

        [6] = {
            { Type = "Basic 2", Count = 3, Modifiers = {} },
            { Type = "Basic 1", Count = 3, Modifiers = {} },
            { Type = "Basic 2", Count = 3, Modifiers = {} },
            { Type = "Basic 1", Count = 2, Modifiers = {} },
            { Type = "Basic 1", Count = 4, Modifiers = {} },
            { Type = "Basic 2", Count = 3, Modifiers = {}, Shield = 10 }
        },

        [7] = {
            { Type = "Basic 1", Count = 4, Modifiers = {} },
            { Type = "Basic 2", Count = 3, Modifiers = {} },
            { Type = "Basic 1", Count = 2, Modifiers = {} },
            { Type = "Elite 2", Count = 1, Modifiers = {} },
            { Type = "Basic 2", Count = 3, Modifiers = { Modifier2 } },
            { Type = "Basic 1", Count = 3, Modifiers = {} },
            { Type = "Basic 2", Count = 3, Modifiers = {}, Shield = 10 }
        },

        [8] = {
            { Type = "Basic 2", Count = 3, Modifiers = {} },
            { Type = "Basic 1", Count = 3, Modifiers = {} },
            { Type = "Basic 2", Count = 3, Modifiers = {} },
            { Type = "Basic 1", Count = 3, Modifiers = {} },
            { Type = "Basic 2", Count = 4, Modifiers = {} },
            { Type = "Basic 1", Count = 1, Modifiers = { Modifier3 } },
            { Type = "Basic 2", Count = 2, Modifiers = {}, Shield = 10 }
        },

        [9] = {
            { Type = "Basic 1", Count = 4, Modifiers = {} },
            { Type = "Basic 2", Count = 3, Modifiers = { Modifier2 } },
            { Type = "Basic 1", Count = 4, Modifiers = {} },
            { Type = "Basic 2", Count = 4, Modifiers = {} },
            { Type = "Basic 1", Count = 1, Modifiers = { Modifier3 } },
            { Type = "Basic 2", Count = 4, Modifiers = {}, Shield = 10 }
        },

        [10] = {
            { Type = "Basic 2", Count = 3, Modifiers = {} },
            { Type = "Boss 1", Count = 1, Modifiers = { "Sword" } },
            { Type = "Basic 1", Count = 3, Modifiers = {} },
            { Type = "Basic 2", Count = 4, Modifiers = {} },
            { Type = "Elite 3", Count = 2, Modifiers = {} },
            { Type = "Basic 1", Count = 4, Modifiers = {} },
            { Type = "Basic 1", Count = 1, Modifiers = { Modifier3 } },
            { Type = "Basic 2", Count = 3, Modifiers = {}, Shield = 10 }
        },

        [11] = {
            { Type = "Basic 1", Count = 4, Modifiers = {} },
            { Type = "Basic 2", Count = 3, Modifiers = {} },
            { Type = "Basic 1", Count = 4, Modifiers = { Modifier2 } },
            { Type = "Basic 2", Count = 4, Modifiers = {} },
            { Type = "Basic 1", Count = 3, Modifiers = {} },
            { Type = "Elite 3", Count = 1, Modifiers = { Modifier3 } },
            { Type = "Basic 2", Count = 2, Modifiers = {}, Shield = 10 }
        },

        [12] = {
            { Type = "Basic 2", Count = 4, Modifiers = {} },
            { Type = "Basic 1", Count = 3, Modifiers = {} },
            { Type = "Basic 2", Count = 3, Modifiers = {} },
            { Type = "Basic 1", Count = 4, Modifiers = {} },
            { Type = "Basic 2", Count = 3, Modifiers = {} },
            { Type = "Elite 3", Count = 1, Modifiers = { Modifier3 } },
            { Type = "Basic 1", Count = 3, Modifiers = {}, Shield = 10 }
        },

        [13] = {
            { Type = "Basic 1", Count = 4, Modifiers = {} },
            { Type = "Basic 2", Count = 3, Modifiers = {} },
            { Type = "Basic 1", Count = 4, Modifiers = {} },
            { Type = "Basic 2", Count = 4, Modifiers = { Modifier2 } },
            { Type = "Elite 3", Count = 1, Modifiers = {} },
            { Type = "Basic 1", Count = 4, Modifiers = {} },
            { Type = "Basic 2", Count = 1, Modifiers = { Modifier3 } },
            { Type = "Basic 1", Count = 4, Modifiers = {}, Shield = 10 }
        },

        [14] = {
            { Type = "Basic 2", Count = 4, Modifiers = {} },
            { Type = "Basic 1", Count = 4, Modifiers = {}, Shield = 10 },
            { Type = "Basic 2", Count = 4, Modifiers = {} },
            { Type = "Basic 1", Count = 4, Modifiers = { Modifier2 } },
            { Type = "Elite 3", Count = 1, Modifiers = {} },
            { Type = "Basic 2", Count = 4, Modifiers = {} },
            { Type = "Basic 1", Count = 1, Modifiers = { Modifier3 } },
            { Type = "Basic 2", Count = 4, Modifiers = {}, Shield = 10 }
        },

        [15] = {
            { Type = "Basic 1", Count = 4, Modifiers = {} },
            { Type = "Basic 2", Count = 4, Modifiers = {}, Shield = 10 },
            { Type = "Basic 2", Count = 4, Modifiers = { Modifier2 } },
            { Type = "Basic 1", Count = 4, Modifiers = {}, Shield = 10 },
            { Type = "Basic 2", Count = 2, Modifiers = {} },
            { Type = "Elite 3", Count = 3, Modifiers = {} },
            { Type = "Basic 1", Count = 1, Modifiers = { Modifier3 } },
            { Type = "Basic 2", Count = 4, Modifiers = {}, Shield = 10 }
        }
    },

    [2] = {
        [10] = {
            { Type = "Basic 2", Count = 3, Modifiers = {} },
            { Type = "Boss 2", Count = 1, Modifiers = { "Greed" } },
            { Type = "Basic 1", Count = 3, Modifiers = {} },
            { Type = "Basic 2", Count = 4, Modifiers = {} },
            { Type = "Elite 2", Count = 2, Modifiers = {} },
            { Type = "Basic 1", Count = 4, Modifiers = {} },
            { Type = "Basic 1", Count = 1, Modifiers = { Modifier3 } },
            { Type = "Basic 2", Count = 3, Modifiers = {}, Shield = 10 }
        }
    },

    [3] = {
        [10] = {
            { Type = "Basic 2", Count = 3, Modifiers = {} },
            { Type = "Boss 3", Count = 1, Modifiers = { "Burrowing" } },
            { Type = "Basic 1", Count = 3, Modifiers = {} },
            { Type = "Basic 2", Count = 4, Modifiers = {} },
            { Type = "Elite 2", Count = 2, Modifiers = {} },
            { Type = "Basic 1", Count = 4, Modifiers = {} },
            { Type = "Basic 1", Count = 1, Modifiers = { Modifier3 } },
            { Type = "Basic 2", Count = 3, Modifiers = {}, Shield = 10 }
        }
    },

    [4] = {
        [10] = {
            { Type = "Basic 2", Count = 3, Modifiers = {} },
            { Type = "Boss 4", Count = 1, Modifiers = { "Tartaros" } },
            { Type = "Basic 1", Count = 3, Modifiers = {} },
            { Type = "Basic 2", Count = 4, Modifiers = {} },
            { Type = "Elite 3", Count = 2, Modifiers = {} },
            { Type = "Basic 1", Count = 4, Modifiers = {} },
            { Type = "Basic 1", Count = 1, Modifiers = { Modifier3 } },
            { Type = "Basic 2", Count = 3, Modifiers = {}, Shield = 10 }
        }
    },

    [5] = {
        [10] = {
            { Type = "Basic 2", Count = 3, Modifiers = {} },
            { Type = "Boss 5", Count = 1, Modifiers = {}, Shield = 50 },
            { Type = "Basic 1", Count = 3, Modifiers = {} },
            { Type = "Basic 2", Count = 4, Modifiers = {} },
            { Type = "Elite 3", Count = 2, Modifiers = {} },
            { Type = "Basic 1", Count = 4, Modifiers = {} },
            { Type = "Basic 1", Count = 1, Modifiers = { Modifier3 } },
            { Type = "Basic 2", Count = 3, Modifiers = {}, Shield = 10 }
        }
    }
}

return Act.Waves
