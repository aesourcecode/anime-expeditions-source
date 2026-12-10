local Act = {}

local DebuffsPreset = {
    [1] = {
        Stat = "SPA", -- Change to whatever stat you want
        Type = "Multiply", -- Multiply = Base Stat * Value of buff | Add = Base Stat + Value of buff
        Value = 0.1, -- Value of buff
        Duration = 5, -- Duration of buff
        SourceText = `$ZoneDebuff`
    }
    -- ... can add more debuffs
}

Act.ProgressionIndex = 1
Act.Waves = {
    [1] = {
        {
            Type = "Basic 1",
            Count = 2,
            Modifiers = { "Transformer" },
            ModifiersData = { ["Transformer"] = { TransformationName = "ModelName" } }
        },
        {
            Type = "Basic 2",
            Count = 2,
            Modifiers = { "ZoneDebuff" },
            ModifiersData = { ["ZoneDebuff"] = { Debuffs = DebuffsPreset } }
        },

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
        { Type = "Basic 2", Count = 2, Modifiers = { "Regen1" } },
        { Type = "Basic 1", Count = 3, Modifiers = {} },
        { Type = "Basic 2", Count = 1, Modifiers = {} }
    },

    [6] = {
        { Type = "Basic 2", Count = 2, Modifiers = { "Regen1" } },
        { Type = "Basic 1", Count = 3, Modifiers = {} },
        { Type = "Basic 2", Count = 3, Modifiers = {} }
    },

    [7] = {
        { Type = "Basic 1", Count = 2, Modifiers = {} },
        { Type = "Basic 2", Count = 2, Modifiers = { "Regen1" } },
        { Type = "Basic 1", Count = 4, Modifiers = {} }
    },

    [8] = {
        { Type = "Basic 2", Count = 3, Modifiers = { "Regen1" } },
        { Type = "Basic 1", Count = 2, Modifiers = {} },
        { Type = "Basic 2", Count = 4, Modifiers = {} },
        { Type = "Basic 2", Count = 2, Modifiers = {} }
    },

    [9] = {
        { Type = "Basic 1", Count = 2, Modifiers = { "Regen1" } },
        { Type = "Basic 2", Count = 3, Modifiers = {} },
        { Type = "Basic 1", Count = 3, Modifiers = {} },
        { Type = "Basic 2", Count = 3, Modifiers = {} }
    },

    [10] = {
        { Type = "Basic 2", Count = 3, Modifiers = {} },
        { Type = "Basic 1", Count = 2, Modifiers = { "Regen1" } },
        { Type = "Basic 2", Count = 3, Modifiers = {} },
        { Type = "Basic 1", Count = 3, Modifiers = {} },
        { Type = "Basic 1", Count = 3, Modifiers = {} }
    },

    [11] = {
        { Type = "Basic 1", Count = 2, Modifiers = { "Regen1" } },
        { Type = "Basic 2", Count = 4, Modifiers = {} },
        { Type = "Basic 1", Count = 2, Modifiers = {} },
        { Type = "Basic 2", Count = 4, Modifiers = {} }
    },

    [12] = {
        { Type = "Basic 2", Count = 3, Modifiers = {} },
        { Type = "Basic 1", Count = 2, Modifiers = { "Regen1" } },
        { Type = "Basic 2", Count = 4, Modifiers = {} },
        { Type = "Basic 1", Count = 2, Modifiers = {} },
        { Type = "Basic 2", Count = 2, Modifiers = {} }
    },

    [13] = {
        { Type = "Basic 1", Count = 3, Modifiers = { "Regen1" } },
        { Type = "Basic 2", Count = 3, Modifiers = {} },
        { Type = "Basic 1", Count = 3, Modifiers = {} },
        { Type = "Basic 2", Count = 4, Modifiers = {} }
    },

    [14] = {
        { Type = "Basic 2", Count = 4, Modifiers = {} },
        { Type = "Basic 1", Count = 3, Modifiers = { "Regen1" } },
        { Type = "Basic 2", Count = 3, Modifiers = {} },
        { Type = "Basic 1", Count = 4, Modifiers = {} },
        { Type = "Basic 2", Count = 3, Modifiers = {} }
    },

    [15] = {
        { Type = "Basic 1", Count = 3, Modifiers = { "Regen1" } },
        { Type = "Basic 2", Count = 4, Modifiers = {} },
        { Type = "Basic 1", Count = 3, Modifiers = {} },
        { Type = "Boss 1", Count = 1, Modifiers = {} },
        { Type = "Basic 2", Count = 4, Modifiers = {} },
        { Type = "Basic 1", Count = 3, Modifiers = {} }
    }
}

return Act
