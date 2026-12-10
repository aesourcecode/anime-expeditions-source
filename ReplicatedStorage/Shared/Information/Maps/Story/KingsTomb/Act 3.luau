local Act = {}

Act.ProgressionIndex = 3

local Modifier1 = "Momentum"
local Modifier2 = "Summoner"
local Modifier3 = "Commander"

local DebuffsPreset = {
    [1] = {
        Stat = "SPA",
        Type = "Multiply",
        Value = -0.2,
        Duration = 5,
        SourceText = `$ZoneDebuff`
    }
}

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
        { Type = "Basic 2", Count = 4, Modifiers = {} },
        { Type = "Basic 1", Count = 1, Modifiers = { Modifier2 } },
        { Type = "Elite 2", Count = 1, Modifiers = {} },
        { Type = "Basic 2", Count = 4, Modifiers = {} },
        { Type = "Basic 1", Count = 3, Modifiers = {} },
        { Type = "Basic 2", Count = 1, Modifiers = { Modifier3 } },
        { Type = "Basic 1", Count = 1, Modifiers = { Modifier1 } }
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
        { Type = "Basic 1", Count = 3, Modifiers = {} },
        { Type = "Elite 2", Count = 1, Modifiers = {} },
        { Type = "Basic 2", Count = 1, Modifiers = { Modifier2 } },
        { Type = "Basic 1", Count = 4, Modifiers = {} },
        { Type = "Basic 2", Count = 3, Modifiers = { Modifier1 } }
    },

    [8] = {
        { Type = "Basic 2", Count = 3, Modifiers = {} },
        { Type = "Basic 1", Count = 3, Modifiers = {} },
        { Type = "Basic 2", Count = 3, Modifiers = {} },
        { Type = "Basic 1", Count = 3, Modifiers = {} },
        { Type = "Basic 2", Count = 4, Modifiers = {} },
        { Type = "Basic 1", Count = 1, Modifiers = { Modifier3 } },
        { Type = "Basic 2", Count = 2, Modifiers = { Modifier1 } }
    },

    [9] = {
        { Type = "Basic 1", Count = 4, Modifiers = {} },
        { Type = "Basic 2", Count = 1, Modifiers = { Modifier2 } },
        { Type = "Basic 1", Count = 2, Modifiers = {} },
        { Type = "Basic 2", Count = 4, Modifiers = {} },
        { Type = "Basic 1", Count = 4, Modifiers = {} },
        { Type = "Basic 2", Count = 1, Modifiers = { Modifier3 } },
        { Type = "Basic 1", Count = 4, Modifiers = { Modifier1 } }
    },

    [10] = {
        { Type = "Basic 2", Count = 3, Modifiers = {} },
        { Type = "Basic 1", Count = 3, Modifiers = {} },
        { Type = "Basic 2", Count = 4, Modifiers = {} },
        { Type = "Elite 2", Count = 2, Modifiers = {} },
        { Type = "Basic 1", Count = 4, Modifiers = {} },
        { Type = "Basic 1", Count = 1, Modifiers = { Modifier3 } },
        { Type = "Basic 2", Count = 3, Modifiers = { Modifier1 } }
    },

    [11] = {
        { Type = "Basic 1", Count = 4, Modifiers = {} },
        { Type = "Basic 2", Count = 4, Modifiers = {} },
        { Type = "Basic 1", Count = 1, Modifiers = { Modifier2 } },
        { Type = "Basic 2", Count = 4, Modifiers = {} },
        { Type = "Basic 1", Count = 3, Modifiers = {} },
        { Type = "Elite 2", Count = 1, Modifiers = { Modifier3 } },
        { Type = "Basic 2", Count = 4, Modifiers = { Modifier1 } }
    },

    [12] = {
        { Type = "Basic 2", Count = 4, Modifiers = {} },
        { Type = "Basic 1", Count = 3, Modifiers = {} },
        { Type = "Basic 2", Count = 3, Modifiers = {} },
        { Type = "Basic 1", Count = 4, Modifiers = {} },
        { Type = "Basic 2", Count = 3, Modifiers = {} },
        { Type = "Elite 2", Count = 1, Modifiers = { Modifier3 } },
        { Type = "Basic 1", Count = 3, Modifiers = { Modifier1 } }
    },

    [13] = {
        { Type = "Basic 1", Count = 4, Modifiers = {} },
        { Type = "Basic 2", Count = 4, Modifiers = {} },
        { Type = "Basic 1", Count = 4, Modifiers = {} },
        { Type = "Basic 2", Count = 1, Modifiers = { Modifier2 } },
        { Type = "Elite 2", Count = 1, Modifiers = {} },
        { Type = "Basic 1", Count = 2, Modifiers = {} },
        { Type = "Basic 1", Count = 4, Modifiers = {} },
        { Type = "Basic 2", Count = 1, Modifiers = { Modifier3 } },
        { Type = "Basic 1", Count = 4, Modifiers = { Modifier1 } }
    },

    [14] = {
        { Type = "Basic 2", Count = 4, Modifiers = {} },
        { Type = "Basic 1", Count = 4, Modifiers = { Modifier1 } },
        { Type = "Basic 2", Count = 4, Modifiers = {} },
        { Type = "Basic 1", Count = 1, Modifiers = { Modifier2 } },
        { Type = "Basic 2", Count = 3, Modifiers = {} },
        { Type = "Elite 2", Count = 1, Modifiers = {} },
        { Type = "Basic 2", Count = 4, Modifiers = {} },
        { Type = "Basic 1", Count = 1, Modifiers = { Modifier3 } },
        { Type = "Basic 2", Count = 4, Modifiers = { Modifier1 } }
    },

    [15] = {
        { Type = "Basic 1", Count = 4, Modifiers = {} },
        { Type = "Basic 2", Count = 4, Modifiers = { Modifier1 } },
        {
            Type = "Boss 3",
            Count = 1,
            Modifiers = { "ZoneDebuff" },
            ModifiersData = { ["ZoneDebuff"] = { Debuffs = DebuffsPreset } }
        },
        { Type = "Basic 2", Count = 1, Modifiers = { Modifier2 } },
        { Type = "Basic 1", Count = 3, Modifiers = {} },
        { Type = "Basic 1", Count = 4, Modifiers = { Modifier1 } },
        { Type = "Basic 2", Count = 2, Modifiers = {} },
        { Type = "Elite 2", Count = 3, Modifiers = {} },
        { Type = "Basic 1", Count = 1, Modifiers = { Modifier3 } },
        { Type = "Basic 2", Count = 4, Modifiers = { Modifier1 } }
    }
}

return Act
