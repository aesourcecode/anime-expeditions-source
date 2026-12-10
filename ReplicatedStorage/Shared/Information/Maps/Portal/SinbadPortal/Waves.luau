local _Modifier1 = nil
local Modifier2 = nil
local Modifier3 = nil

return {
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
        { Type = "Basic 2", Count = 4, Modifiers = {} },
        { Type = "Basic 1", Count = 3, Modifiers = {} },
        { Type = "Basic 2", Count = 3, Modifiers = {} },
        { Type = "Basic 1", Count = 4, Modifiers = {} },
        { Type = "Basic 2", Count = 3, Modifiers = {} },
        { Type = "Elite 3", Count = 1, Modifiers = { Modifier3 } },
        { Type = "Basic 1", Count = 3, Modifiers = {} }
    },

    [16] = {
        { Type = "Basic 1", Count = 4, Modifiers = {} },
        { Type = "Basic 2", Count = 3, Modifiers = {} },
        { Type = "Basic 1", Count = 4, Modifiers = {} },
        { Type = "Basic 2", Count = 4, Modifiers = { Modifier2 } },
        { Type = "Elite 3", Count = 1, Modifiers = {} },
        { Type = "Basic 1", Count = 4, Modifiers = {} },
        { Type = "Basic 2", Count = 1, Modifiers = { Modifier3 } },
        { Type = "Basic 1", Count = 4, Modifiers = {} }
    },

    [17] = {
        { Type = "Basic 2", Count = 4, Modifiers = {} },
        { Type = "Basic 1", Count = 4, Modifiers = {} },
        { Type = "Basic 2", Count = 4, Modifiers = {} },
        { Type = "Basic 1", Count = 4, Modifiers = { Modifier2 } },
        { Type = "Elite 3", Count = 1, Modifiers = {} },
        { Type = "Basic 2", Count = 4, Modifiers = {} },
        { Type = "Basic 1", Count = 1, Modifiers = { Modifier3 } },
        { Type = "Basic 2", Count = 4, Modifiers = {} }
    },

    [18] = {
        { Type = "Basic 2", Count = 4, Modifiers = {} },
        { Type = "Basic 1", Count = 3, Modifiers = {} },
        { Type = "Basic 2", Count = 3, Modifiers = {} },
        { Type = "Basic 1", Count = 4, Modifiers = {} },
        { Type = "Basic 2", Count = 3, Modifiers = {} },
        { Type = "Elite 3", Count = 1, Modifiers = { Modifier3 } },
        { Type = "Basic 1", Count = 3, Modifiers = {} }
    },

    [19] = {
        { Type = "Basic 1", Count = 4, Modifiers = {} },
        { Type = "Basic 2", Count = 3, Modifiers = {} },
        { Type = "Basic 1", Count = 4, Modifiers = {} },
        { Type = "Basic 2", Count = 4, Modifiers = { Modifier2 } },
        { Type = "Elite 3", Count = 1, Modifiers = {} },
        { Type = "Basic 1", Count = 4, Modifiers = {} },
        { Type = "Basic 2", Count = 1, Modifiers = { Modifier3 } },
        { Type = "Basic 1", Count = 4, Modifiers = {} }
    },

    [20] = {
        { Type = "Basic 1", Count = 4, Modifiers = {} },
        { Type = "Basic 2", Count = 4, Modifiers = {} },
        { Type = "Boss 1", Count = 1, Modifiers = {} },
        { Type = "Basic 2", Count = 4, Modifiers = { Modifier2 } },
        { Type = "Basic 1", Count = 4, Modifiers = {} },
        { Type = "Basic 2", Count = 2, Modifiers = {} },
        { Type = "Elite 3", Count = 3, Modifiers = {} },
        { Type = "Basic 1", Count = 1, Modifiers = { Modifier3 } },
        { Type = "Basic 2", Count = 4, Modifiers = {} }
    }
}
