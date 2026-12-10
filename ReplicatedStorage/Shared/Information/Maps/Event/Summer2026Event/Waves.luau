local Modifier1 = nil
local Modifier2 = nil
local Modifier3 = nil --Shield
local WetAura = "WetAura"

return {
    [1] = { -- iteration index
        [1] = {
            { Type = "Elite 1", Count = 1, Modifiers = {} },
            { Type = "Elite 1", Count = 1, Modifiers = {} },

            { Type = "Elite 3", Count = 10, Modifiers = {} },
            { Type = "Basic 1", Count = 10, Modifiers = {} },
            { Type = "Basic 1", Count = 2, Modifiers = { Modifier1 } },
            { Type = "Basic 1", Count = 3, Modifiers = {} },
            { Type = "Basic 1", Count = 3, Modifiers = {} },
            { Type = "Basic 1", Count = 3, Modifiers = {} },
            { Type = "Basic 1", Count = 3, Modifiers = {} }
        },

        [2] = {
            { Type = "Basic 1", Count = 2, Modifiers = {} },
            { Type = "Basic 1", Count = 2, Modifiers = { Modifier1 } },
            { Type = "Basic 1", Count = 3, Modifiers = {} },
            { Type = "Basic 1", Count = 2, Modifiers = {} },
            { Type = "Basic 1", Count = 3, Modifiers = {} },
            { Type = "Basic 1", Count = 4, Modifiers = {} }
        },

        [3] = {
            { Type = "Basic 1", Count = 2, Modifiers = {} },
            { Type = "Basic 1", Count = 3, Modifiers = { Modifier1 } },
            { Type = "Basic 1", Count = 2, Modifiers = {} },
            { Type = "Elite 1", Count = 1, Modifiers = {} },
            { Type = "Basic 1", Count = 2, Modifiers = {} },
            { Type = "Basic 1", Count = 3, Modifiers = {} },
            { Type = "Basic 1", Count = 4, Modifiers = {} }
        },

        [4] = {
            { Type = "Basic 1", Count = 3, Modifiers = {} },
            { Type = "Basic 1", Count = 3, Modifiers = {} },
            { Type = "Basic 1", Count = 2, Modifiers = {} },
            { Type = "Basic 1", Count = 2, Modifiers = {} },
            { Type = "Basic 1", Count = 4, Modifiers = {} },
            { Type = "Basic 1", Count = 3, Modifiers = { Modifier1 } }
        },

        [5] = {
            { Type = "Basic 1", Count = 3, Modifiers = {} },
            { Type = "Basic 1", Count = 3, Modifiers = {} },
            { Type = "Basic 1", Count = 2, Modifiers = { Modifier2 } },
            { Type = "Elite 1", Count = 1, Modifiers = {} },
            { Type = "Basic 1", Count = 2, Modifiers = {} },
            { Type = "Basic 1", Count = 4, Modifiers = {}, Shield = 3 },
            { Type = "Basic 1", Count = 3, Modifiers = { Modifier1 } }
        },

        [6] = {
            { Type = "Basic 1", Count = 3, Modifiers = {} },
            { Type = "Basic 1", Count = 3, Modifiers = {} },
            { Type = "Basic 1", Count = 3, Modifiers = {} },
            { Type = "Basic 1", Count = 2, Modifiers = {} },
            { Type = "Basic 1", Count = 4, Modifiers = {} },
            { Type = "Basic 1", Count = 3, Modifiers = { Modifier1 } }
        },

        [7] = {
            { Type = "Basic 1", Count = 4, Modifiers = {} },
            { Type = "Basic 1", Count = 3, Modifiers = {} },
            { Type = "Basic 1", Count = 2, Modifiers = {} },
            { Type = "Elite 1", Count = 1, Modifiers = {} },
            { Type = "Basic 1", Count = 3, Modifiers = { Modifier2 } },
            { Type = "Basic 1", Count = 3, Modifiers = {} },
            { Type = "Basic 1", Count = 3, Modifiers = { Modifier1 } }
        },

        [8] = {
            { Type = "Basic 1", Count = 3, Modifiers = {} },
            { Type = "Basic 1", Count = 3, Modifiers = {} },
            { Type = "Basic 1", Count = 3, Modifiers = {} },
            { Type = "Basic 1", Count = 3, Modifiers = {} },
            { Type = "Basic 1", Count = 2, Modifiers = {} },
            { Type = "Basic 1", Count = 3, Modifiers = {}, Shield = 3 },
            { Type = "Basic 1", Count = 2, Modifiers = { Modifier1 } }
        },

        [9] = {
            { Type = "Basic 1", Count = 3, Modifiers = {} },
            { Type = "Basic 1", Count = 3, Modifiers = { Modifier2 } },
            { Type = "Basic 1", Count = 4, Modifiers = {} },
            { Type = "Basic 1", Count = 4, Modifiers = {} },
            { Type = "Basic 1", Count = 4, Modifiers = {}, Shield = 3 },
            { Type = "Basic 1", Count = 2, Modifiers = { Modifier1 } }
        },

        [10] = {
            { Type = "Basic 1", Count = 3, Modifiers = {} },
            { Type = "Basic 1", Count = 3, Modifiers = {} },
            { Type = "Basic 1", Count = 4, Modifiers = {} },
            { Type = "Elite 1", Count = 2, Modifiers = {} },
            { Type = "Boss 1", Count = 1, Modifiers = {} },
            { Type = "Basic 1", Count = 2, Modifiers = {} },
            { Type = "Basic 1", Count = 4, Modifiers = {}, Shield = 3 },
            { Type = "Basic 1", Count = 2, Modifiers = { Modifier1 } }
        },

        [11] = {
            { Type = "Basic 1", Count = 4, Modifiers = {} },
            { Type = "Basic 1", Count = 3, Modifiers = {} },
            { Type = "Basic 1", Count = 4, Modifiers = { Modifier2 } },
            { Type = "Basic 1", Count = 4, Modifiers = {} },
            { Type = "Basic 1", Count = 2, Modifiers = {} },
            { Type = "Elite 1", Count = 2, Modifiers = {}, Shield = 3 },
            { Type = "Basic 1", Count = 2, Modifiers = { Modifier1 } }
        },

        [12] = {
            { Type = "Basic 1", Count = 4, Modifiers = {} },
            { Type = "Basic 1", Count = 3, Modifiers = {} },
            { Type = "Basic 1", Count = 3, Modifiers = {} },
            { Type = "Basic 1", Count = 4, Modifiers = {} },
            { Type = "Basic 1", Count = 3, Modifiers = {} },
            { Type = "Elite 1", Count = 1, Modifiers = {}, Shield = 3 },
            { Type = "Basic 1", Count = 3, Modifiers = { Modifier1 } }
        },

        [13] = {
            { Type = "Basic 1", Count = 4, Modifiers = {} },
            { Type = "Basic 1", Count = 3, Modifiers = {} },
            { Type = "Basic 1", Count = 3, Modifiers = {} },
            { Type = "Basic 1", Count = 4, Modifiers = { Modifier2 } },
            { Type = "Elite 1", Count = 1, Modifiers = {} },
            { Type = "Basic 1", Count = 3, Modifiers = {} },
            { Type = "Basic 1", Count = 3, Modifiers = {}, Shield = 3 },
            { Type = "Basic 1", Count = 4, Modifiers = { Modifier1 } }
        },

        [14] = {
            { Type = "Basic 1", Count = 4, Modifiers = {} },
            { Type = "Basic 1", Count = 3, Modifiers = { Modifier1 } },
            { Type = "Basic 1", Count = 4, Modifiers = {} },
            { Type = "Basic 1", Count = 3, Modifiers = { Modifier2 } },
            { Type = "Elite 1", Count = 1, Modifiers = {} },
            { Type = "Basic 1", Count = 3, Modifiers = {} },
            { Type = "Basic 1", Count = 4, Modifiers = {}, Shield = 3 },
            { Type = "Basic 1", Count = 4, Modifiers = { Modifier1 } }
        },

        [15] = {
            { Type = "Basic 1", Count = 4, Modifiers = {} },
            { Type = "Basic 1", Count = 4, Modifiers = { Modifier1 } },
            { Type = "Basic 1", Count = 4, Modifiers = { Modifier2 } },
            { Type = "Basic 1", Count = 4, Modifiers = { Modifier1 } },
            { Type = "Basic 1", Count = 2, Modifiers = {} },
            { Type = "Elite 1", Count = 1, Modifiers = {} },
            { Type = "Basic 1", Count = 3, Modifiers = {}, Shield = 3 },
            { Type = "Basic 1", Count = 4, Modifiers = { Modifier1 } }
        }
    },

    [2] = {
        [10] = {
            { Type = "Basic 1", Count = 3, Modifiers = {} },
            { Type = "Basic 1", Count = 3, Modifiers = {} },
            { Type = "Basic 1", Count = 4, Modifiers = {} },
            { Type = "Elite 1", Count = 2, Modifiers = {} },
            { Type = "Boss 2", Count = 1, Modifiers = {} },
            { Type = "Basic 1", Count = 2, Modifiers = {} },
            { Type = "Basic 1", Count = 4, Modifiers = {}, Shield = 3 },
            { Type = "Basic 1", Count = 2, Modifiers = { Modifier1 } }
        }
    },

    [3] = {
        [10] = {
            { Type = "Basic 1", Count = 3, Modifiers = {} },
            { Type = "Basic 1", Count = 3, Modifiers = {} },
            { Type = "Basic 1", Count = 4, Modifiers = {} },
            { Type = "Elite 1", Count = 2, Modifiers = {} },
            { Type = "Boss 1", Count = 1, Modifiers = {} },
            { Type = "Basic 1", Count = 2, Modifiers = {} },
            { Type = "Basic 1", Count = 4, Modifiers = {}, Shield = 3 },
            { Type = "Basic 1", Count = 2, Modifiers = { Modifier1 } }
        }
    },

    [4] = {
        [10] = {
            { Type = "Basic 1", Count = 3, Modifiers = {} },
            { Type = "Basic 1", Count = 3, Modifiers = {} },
            { Type = "Basic 1", Count = 4, Modifiers = {} },
            { Type = "Elite 1", Count = 2, Modifiers = {} },
            { Type = "Boss 2", Count = 1, Modifiers = {} },
            { Type = "Basic 1", Count = 2, Modifiers = {} },
            { Type = "Basic 1", Count = 4, Modifiers = {}, Shield = 3 },
            { Type = "Basic 1", Count = 2, Modifiers = { Modifier1 } }
        }
    },

    [5] = {
        [10] = {
            { Type = "Basic 1", Count = 3, Modifiers = {} },
            { Type = "Basic 1", Count = 3, Modifiers = {} },
            { Type = "Basic 1", Count = 4, Modifiers = {} },
            { Type = "Elite 1", Count = 2, Modifiers = {} },
            { Type = "Boss 2", Count = 1, Modifiers = {} },
            { Type = "Basic 1", Count = 2, Modifiers = {} },
            { Type = "Basic 1", Count = 4, Modifiers = {}, Shield = 3 },
            { Type = "Basic 1", Count = 2, Modifiers = { Modifier1 } }
        }
    }
}
