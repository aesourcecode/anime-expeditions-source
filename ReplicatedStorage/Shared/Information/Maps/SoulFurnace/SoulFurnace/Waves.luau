-- Soul Furnace infinite wave groups. Later groups override matching waves in group 1. The
-- gamemode applies lane routing, heat minibosses, and the ten-wave boss cadence.
return {
    [1] = {
        [1] = {
            { Type = "Basic 1", Count = 2, Modifiers = {} },
            { Type = "Basic 2", Count = 2, Modifiers = { "Regen1" } },
            { Type = "Basic 3", Count = 3, Modifiers = {} },
            { Type = "Basic 2", Count = 3, Modifiers = {} },
            { Type = "Basic 1", Count = 3, Modifiers = {} },
            { Type = "Basic 3", Count = 3, Modifiers = {} }
        },
        [2] = {
            { Type = "Basic 1", Count = 2, Modifiers = {} },
            { Type = "Basic 2", Count = 2, Modifiers = { "Regen1" } },
            { Type = "Basic 3", Count = 3, Modifiers = {} },
            { Type = "Basic 2", Count = 2, Modifiers = {} },
            { Type = "Basic 1", Count = 3, Modifiers = {} },
            { Type = "Basic 3", Count = 4, Modifiers = {} }
        },
        [3] = {
            { Type = "Basic 1", Count = 2, Modifiers = {} },
            { Type = "Basic 2", Count = 3, Modifiers = { "Regen1" } },
            { Type = "Basic 3", Count = 2, Modifiers = {} },
            { Type = "Elite 1", Count = 1, Modifiers = {} },
            { Type = "Basic 2", Count = 2, Modifiers = {} },
            { Type = "Basic 1", Count = 3, Modifiers = {} },
            { Type = "Basic 3", Count = 4, Modifiers = {} }
        },
        [4] = {
            { Type = "Basic 1", Count = 3, Modifiers = {} },
            { Type = "Basic 2", Count = 3, Modifiers = {} },
            { Type = "Basic 3", Count = 2, Modifiers = {} },
            { Type = "Basic 2", Count = 2, Modifiers = {} },
            { Type = "Basic 1", Count = 4, Modifiers = {} },
            { Type = "Basic 3", Count = 3, Modifiers = { "Regen1" } }
        },
        [5] = {
            { Type = "Basic 1", Count = 3, Modifiers = {} },
            { Type = "Basic 2", Count = 3, Modifiers = {} },
            { Type = "Basic 3", Count = 2, Modifiers = { "Reinforced" } },
            { Type = "Elite 1", Count = 1, Modifiers = {} },
            { Type = "Basic 2", Count = 2, Modifiers = {} },
            { Type = "Basic 1", Count = 4, Modifiers = {}, Shield = 3 },
            { Type = "Basic 3", Count = 3, Modifiers = { "Regen1" } }
        },
        [6] = {
            { Type = "Basic 2", Count = 3, Modifiers = {} },
            { Type = "Basic 1", Count = 3, Modifiers = {} },
            { Type = "Basic 3", Count = 3, Modifiers = {} },
            { Type = "Basic 1", Count = 2, Modifiers = {} },
            { Type = "Basic 1", Count = 4, Modifiers = {} },
            { Type = "Basic 3", Count = 3, Modifiers = { "Regen1" } }
        },
        [7] = {
            { Type = "Basic 1", Count = 4, Modifiers = {} },
            { Type = "Basic 2", Count = 3, Modifiers = {} },
            { Type = "Basic 3", Count = 2, Modifiers = {} },
            { Type = "Elite 2", Count = 1, Modifiers = {} },
            { Type = "Basic 2", Count = 3, Modifiers = { "Reinforced" } },
            { Type = "Basic 1", Count = 3, Modifiers = {} },
            { Type = "Basic 3", Count = 3, Modifiers = { "Regen1" } }
        },
        [8] = {
            { Type = "Basic 2", Count = 3, Modifiers = {} },
            { Type = "Basic 1", Count = 3, Modifiers = {} },
            { Type = "Basic 3", Count = 3, Modifiers = {} },
            { Type = "Basic 1", Count = 3, Modifiers = {} },
            { Type = "Basic 2", Count = 2, Modifiers = {} },
            { Type = "Basic 3", Count = 3, Modifiers = {}, Shield = 3 },
            { Type = "Basic 2", Count = 2, Modifiers = { "Regen1" } }
        },
        [9] = {
            { Type = "Basic 1", Count = 3, Modifiers = {} },
            { Type = "Basic 2", Count = 3, Modifiers = { "Reinforced" } },
            { Type = "Basic 3", Count = 4, Modifiers = {} },
            { Type = "Basic 2", Count = 4, Modifiers = {} },
            { Type = "Basic 1", Count = 4, Modifiers = {}, Shield = 3 },
            { Type = "Basic 3", Count = 2, Modifiers = { "Regen1" } }
        },
        [10] = {
            { Type = "Basic 2", Count = 3, Modifiers = {} },
            { Type = "Basic 1", Count = 3, Modifiers = {} },
            { Type = "Basic 3", Count = 4, Modifiers = {} },
            { Type = "Elite 2", Count = 2, Modifiers = {} },
            { Type = "Boss", Count = 1, Modifiers = {} },
            { Type = "Basic 1", Count = 2, Modifiers = {} },
            { Type = "Basic 1", Count = 4, Modifiers = {}, Shield = 3 },
            { Type = "Basic 3", Count = 2, Modifiers = { "Regen1" } }
        },
        [11] = {
            { Type = "Basic 1", Count = 4, Modifiers = {} },
            { Type = "Basic 2", Count = 3, Modifiers = {} },
            { Type = "Basic 3", Count = 4, Modifiers = { "Reinforced" } },
            { Type = "Basic 2", Count = 4, Modifiers = {} },
            { Type = "Basic 1", Count = 2, Modifiers = {} },
            { Type = "Elite 3", Count = 2, Modifiers = {}, Shield = 3 },
            { Type = "Basic 3", Count = 2, Modifiers = { "Regen1" } }
        },
        [12] = {
            { Type = "Basic 2", Count = 4, Modifiers = {} },
            { Type = "Basic 1", Count = 3, Modifiers = {} },
            { Type = "Basic 3", Count = 3, Modifiers = {} },
            { Type = "Basic 1", Count = 4, Modifiers = {} },
            { Type = "Basic 2", Count = 3, Modifiers = {} },
            { Type = "Elite 3", Count = 1, Modifiers = {}, Shield = 3 },
            { Type = "Basic 3", Count = 3, Modifiers = { "Regen1" } }
        },
        [13] = {
            { Type = "Basic 1", Count = 4, Modifiers = {} },
            { Type = "Basic 2", Count = 3, Modifiers = {} },
            { Type = "Basic 3", Count = 3, Modifiers = {} },
            { Type = "Basic 2", Count = 4, Modifiers = { "Reinforced" } },
            { Type = "Elite 3", Count = 1, Modifiers = {} },
            { Type = "Basic 1", Count = 3, Modifiers = {} },
            { Type = "Basic 3", Count = 3, Modifiers = {}, Shield = 3 },
            { Type = "Basic 1", Count = 4, Modifiers = { "Regen1" } }
        },
        [14] = {
            { Type = "Basic 2", Count = 4, Modifiers = {} },
            { Type = "Basic 1", Count = 3, Modifiers = { "Regen1" } },
            { Type = "Basic 3", Count = 4, Modifiers = {} },
            { Type = "Basic 1", Count = 3, Modifiers = { "Reinforced" } },
            { Type = "Elite 3", Count = 1, Modifiers = {} },
            { Type = "Basic 2", Count = 3, Modifiers = {} },
            { Type = "Basic 3", Count = 4, Modifiers = {}, Shield = 3 },
            { Type = "Basic 2", Count = 4, Modifiers = { "Regen1" } }
        },
        [15] = {
            { Type = "Basic 1", Count = 4, Modifiers = {} },
            { Type = "Basic 2", Count = 4, Modifiers = { "Regen1" } },
            { Type = "Basic 3", Count = 4, Modifiers = { "Reinforced" } },
            { Type = "Basic 1", Count = 4, Modifiers = { "Regen1" } },
            { Type = "Basic 2", Count = 2, Modifiers = {} },
            { Type = "Elite 3", Count = 1, Modifiers = {} },
            { Type = "Basic 3", Count = 3, Modifiers = {}, Shield = 3 },
            { Type = "Basic 2", Count = 4, Modifiers = { "Regen1" } }
        }
    },
    [2] = {
        [10] = {
            { Type = "Basic 2", Count = 3, Modifiers = {} },
            { Type = "Basic 1", Count = 3, Modifiers = {} },
            { Type = "Basic 3", Count = 4, Modifiers = {} },
            { Type = "Elite 3", Count = 2, Modifiers = {} },
            { Type = "Boss", Count = 1, Modifiers = { "Summoner" } },
            { Type = "Basic 1", Count = 2, Modifiers = {} },
            { Type = "Basic 1", Count = 4, Modifiers = {}, Shield = 3 },
            { Type = "Basic 3", Count = 2, Modifiers = { "Regen1" } }
        }
    },
    [3] = {
        [10] = {
            { Type = "Basic 2", Count = 3, Modifiers = {} },
            { Type = "Basic 1", Count = 3, Modifiers = {} },
            { Type = "Basic 3", Count = 4, Modifiers = {} },
            { Type = "Elite 3", Count = 2, Modifiers = {} },
            { Type = "Boss", Count = 1, Modifiers = {} },
            { Type = "Basic 1", Count = 2, Modifiers = {} },
            { Type = "Basic 1", Count = 4, Modifiers = {}, Shield = 3 },
            { Type = "Basic 3", Count = 2, Modifiers = { "Regen1" } }
        }
    },
    [4] = {
        [10] = {
            { Type = "Basic 2", Count = 3, Modifiers = {} },
            { Type = "Basic 1", Count = 3, Modifiers = {} },
            { Type = "Basic 3", Count = 4, Modifiers = {} },
            { Type = "Elite 3", Count = 2, Modifiers = {} },
            { Type = "Boss", Count = 1, Modifiers = {} },
            { Type = "Basic 1", Count = 2, Modifiers = {} },
            { Type = "Basic 1", Count = 4, Modifiers = {}, Shield = 3 },
            { Type = "Basic 3", Count = 2, Modifiers = { "Regen1" } }
        }
    },
    [5] = {
        [10] = {
            { Type = "Basic 2", Count = 3, Modifiers = {} },
            { Type = "Basic 1", Count = 3, Modifiers = {} },
            { Type = "Basic 3", Count = 4, Modifiers = {} },
            { Type = "Elite 3", Count = 2, Modifiers = {} },
            { Type = "Boss", Count = 1, Modifiers = { "Momentum" } },
            { Type = "Basic 1", Count = 2, Modifiers = {} },
            { Type = "Basic 1", Count = 4, Modifiers = {}, Shield = 3 },
            { Type = "Basic 3", Count = 2, Modifiers = { "Regen1" } }
        }
    }
}
