local Modifier1 = "Explosive"
local Modifier2 = "Reinforced"

-- Extra spawn delay whenever a wave switches lanes, so the two lanes reach the crossing
-- apart
local LANE_GAP = 1.5

return {
    [1] = {
        -- Clash pair, spawned together so they reach the crossing at the same time
        {
            { Type = "Basic 1", Path = 1, Count = 1, Modifiers = {}, Tags = { "Clash" } },
            { Type = "Basic 2", Path = 2, Count = 1, Modifiers = {}, Tags = { "Clash" } }
        },
        { Type = "Basic 1", Path = 1, Count = 1, Modifiers = {}, Delay = LANE_GAP },
        { Type = "Basic 2", Path = 2, Count = 1, Modifiers = { Modifier1 }, Delay = LANE_GAP },
        { Type = "Basic 1", Path = 1, Count = 2, Modifiers = {}, Delay = LANE_GAP },
        { Type = "Basic 2", Path = 2, Count = 2, Modifiers = {}, Delay = LANE_GAP },
        { Type = "Basic 1", Path = 1, Count = 2, Modifiers = {}, Delay = LANE_GAP },
        { Type = "Basic 2", Path = 2, Count = 2, Modifiers = {}, Delay = LANE_GAP }
    },

    [2] = {
        -- Clash pair, spawned together so they reach the crossing at the same time
        {
            { Type = "Basic 1", Path = 1, Count = 1, Modifiers = {}, Tags = { "Clash" } },
            { Type = "Basic 2", Path = 2, Count = 1, Modifiers = {}, Tags = { "Clash" } }
        },
        { Type = "Basic 1", Path = 1, Count = 1, Modifiers = {}, Delay = LANE_GAP },
        { Type = "Basic 2", Path = 2, Count = 1, Modifiers = { Modifier1 }, Delay = LANE_GAP },
        { Type = "Basic 1", Path = 1, Count = 2, Modifiers = {}, Delay = LANE_GAP },
        { Type = "Basic 2", Path = 2, Count = 1, Modifiers = {}, Delay = LANE_GAP },
        { Type = "Basic 1", Path = 1, Count = 2, Modifiers = {}, Delay = LANE_GAP },
        { Type = "Basic 2", Path = 2, Count = 2, Modifiers = {}, Delay = LANE_GAP }
    },

    [3] = {
        -- Clash pair, spawned together so they reach the crossing at the same time
        {
            { Type = "Basic 1", Path = 1, Count = 1, Modifiers = {}, Tags = { "Clash" } },
            { Type = "Basic 2", Path = 2, Count = 1, Modifiers = {}, Tags = { "Clash" } }
        },
        { Type = "Basic 1", Path = 1, Count = 1, Modifiers = {}, Delay = LANE_GAP },
        { Type = "Basic 2", Path = 2, Count = 2, Modifiers = { Modifier1 }, Delay = LANE_GAP },
        { Type = "Basic 1", Path = 1, Count = 1, Modifiers = {}, Delay = LANE_GAP },
        { Type = "Elite 1", Path = 1, Count = 1, Modifiers = {} },
        { Type = "Basic 2", Path = 2, Count = 1, Modifiers = {}, Delay = LANE_GAP },
        { Type = "Basic 1", Path = 1, Count = 2, Modifiers = {}, Delay = LANE_GAP },
        { Type = "Basic 2", Path = 2, Count = 2, Modifiers = {}, Delay = LANE_GAP }
    },

    [4] = {
        -- Clash pair, spawned together so they reach the crossing at the same time
        {
            { Type = "Basic 1", Path = 1, Count = 1, Modifiers = {}, Tags = { "Clash" } },
            { Type = "Basic 2", Path = 2, Count = 1, Modifiers = {}, Tags = { "Clash" } }
        },
        { Type = "Basic 1", Path = 1, Count = 2, Modifiers = {}, Delay = LANE_GAP },
        { Type = "Basic 2", Path = 2, Count = 2, Modifiers = {}, Delay = LANE_GAP },
        { Type = "Basic 1", Path = 1, Count = 1, Modifiers = {}, Delay = LANE_GAP },
        { Type = "Basic 2", Path = 2, Count = 1, Modifiers = {}, Delay = LANE_GAP },
        { Type = "Basic 1", Path = 1, Count = 2, Modifiers = {}, Delay = LANE_GAP },
        { Type = "Basic 2", Path = 2, Count = 2, Modifiers = { Modifier1 }, Delay = LANE_GAP }
    },

    [5] = {
        -- Clash pair, spawned together so they reach the crossing at the same time
        {
            { Type = "Basic 1", Path = 1, Count = 1, Modifiers = {}, Tags = { "Clash" } },
            { Type = "Basic 2", Path = 2, Count = 1, Modifiers = {}, Tags = { "Clash" } }
        },
        { Type = "Basic 1", Path = 1, Count = 2, Modifiers = {}, Delay = LANE_GAP },
        { Type = "Basic 2", Path = 2, Count = 2, Modifiers = {}, Delay = LANE_GAP },
        { Type = "Basic 1", Path = 1, Count = 1, Modifiers = { Modifier2 }, Delay = LANE_GAP },
        { Type = "Elite 1", Path = 1, Count = 1, Modifiers = {} },
        { Type = "Basic 2", Path = 2, Count = 1, Modifiers = {}, Delay = LANE_GAP },
        { Type = "Basic 1", Path = 1, Count = 2, Modifiers = {}, Shield = 3, Delay = LANE_GAP },
        { Type = "Basic 2", Path = 2, Count = 2, Modifiers = { Modifier1 }, Delay = LANE_GAP }
    },

    [6] = {
        -- Clash pair, spawned together so they reach the crossing at the same time
        {
            { Type = "Basic 1", Path = 1, Count = 1, Modifiers = {}, Tags = { "Clash" } },
            { Type = "Basic 2", Path = 2, Count = 1, Modifiers = {}, Tags = { "Clash" } }
        },
        { Type = "Basic 2", Path = 2, Count = 2, Modifiers = {}, Delay = LANE_GAP },
        { Type = "Basic 1", Path = 1, Count = 2, Modifiers = {}, Delay = LANE_GAP },
        { Type = "Basic 2", Path = 2, Count = 2, Modifiers = {}, Delay = LANE_GAP },
        { Type = "Basic 1", Path = 1, Count = 1, Modifiers = {}, Delay = LANE_GAP },
        { Type = "Basic 1", Path = 1, Count = 2, Modifiers = {} },
        { Type = "Basic 2", Path = 2, Count = 2, Modifiers = { Modifier1 }, Delay = LANE_GAP }
    },

    [7] = {
        -- Clash pair, spawned together so they reach the crossing at the same time
        {
            { Type = "Basic 1", Path = 1, Count = 1, Modifiers = {}, Tags = { "Clash" } },
            { Type = "Basic 2", Path = 2, Count = 1, Modifiers = {}, Tags = { "Clash" } }
        },
        { Type = "Basic 1", Path = 1, Count = 2, Modifiers = {}, Delay = LANE_GAP },
        { Type = "Basic 2", Path = 2, Count = 2, Modifiers = {}, Delay = LANE_GAP },
        { Type = "Basic 1", Path = 1, Count = 1, Modifiers = {}, Delay = LANE_GAP },
        { Type = "Elite 1", Path = 1, Count = 1, Modifiers = {} },
        { Type = "Basic 2", Path = 2, Count = 2, Modifiers = { Modifier2 }, Delay = LANE_GAP },
        { Type = "Basic 1", Path = 1, Count = 2, Modifiers = {}, Delay = LANE_GAP },
        { Type = "Basic 2", Path = 2, Count = 2, Modifiers = { Modifier1 }, Delay = LANE_GAP }
    },

    [8] = {
        -- Clash pair, spawned together so they reach the crossing at the same time
        {
            { Type = "Basic 1", Path = 1, Count = 1, Modifiers = {}, Tags = { "Clash" } },
            { Type = "Basic 2", Path = 2, Count = 1, Modifiers = {}, Tags = { "Clash" } }
        },
        { Type = "Basic 2", Path = 2, Count = 2, Modifiers = {}, Delay = LANE_GAP },
        { Type = "Basic 1", Path = 1, Count = 2, Modifiers = {}, Delay = LANE_GAP },
        { Type = "Basic 2", Path = 2, Count = 2, Modifiers = {}, Delay = LANE_GAP },
        { Type = "Basic 1", Path = 1, Count = 2, Modifiers = {}, Delay = LANE_GAP },
        { Type = "Basic 2", Path = 2, Count = 1, Modifiers = {}, Delay = LANE_GAP },
        { Type = "Basic 1", Path = 1, Count = 2, Modifiers = {}, Shield = 3, Delay = LANE_GAP },
        { Type = "Basic 2", Path = 2, Count = 1, Modifiers = { Modifier1 }, Delay = LANE_GAP }
    },

    [9] = {
        -- Clash pair, spawned together so they reach the crossing at the same time
        {
            { Type = "Basic 1", Path = 1, Count = 1, Modifiers = {}, Tags = { "Clash" } },
            { Type = "Basic 2", Path = 2, Count = 1, Modifiers = {}, Tags = { "Clash" } }
        },
        { Type = "Basic 1", Path = 1, Count = 2, Modifiers = {}, Delay = LANE_GAP },
        { Type = "Basic 2", Path = 2, Count = 2, Modifiers = { Modifier2 }, Delay = LANE_GAP },
        { Type = "Basic 1", Path = 1, Count = 2, Modifiers = {}, Delay = LANE_GAP },
        { Type = "Basic 2", Path = 2, Count = 2, Modifiers = {}, Delay = LANE_GAP },
        { Type = "Basic 1", Path = 1, Count = 2, Modifiers = {}, Shield = 3, Delay = LANE_GAP },
        { Type = "Basic 2", Path = 2, Count = 1, Modifiers = { Modifier1 }, Delay = LANE_GAP }
    },

    [10] = {
        -- Clash pair, spawned together so they reach the crossing at the same time
        {
            { Type = "Basic 1", Path = 1, Count = 1, Modifiers = {}, Tags = { "Clash" } },
            { Type = "Basic 2", Path = 2, Count = 1, Modifiers = {}, Tags = { "Clash" } }
        },
        { Type = "Basic 2", Path = 2, Count = 2, Modifiers = {}, Delay = LANE_GAP },
        { Type = "Basic 1", Path = 1, Count = 2, Modifiers = {}, Delay = LANE_GAP },
        { Type = "Basic 2", Path = 2, Count = 2, Modifiers = {}, Delay = LANE_GAP },
        { Type = "Elite 1", Path = 1, Count = 2, Modifiers = {}, Delay = LANE_GAP },
        { Type = "Basic 1", Path = 1, Count = 1, Modifiers = {} },
        { Type = "Basic 1", Path = 1, Count = 2, Modifiers = {}, Shield = 3 },
        { Type = "Basic 2", Path = 2, Count = 1, Modifiers = { Modifier1 }, Delay = LANE_GAP }
    },

    [11] = {
        -- Clash pair, spawned together so they reach the crossing at the same time
        {
            { Type = "Basic 1", Path = 1, Count = 1, Modifiers = {}, Tags = { "Clash" } },
            { Type = "Basic 2", Path = 2, Count = 1, Modifiers = {}, Tags = { "Clash" } }
        },
        { Type = "Basic 1", Path = 1, Count = 2, Modifiers = {}, Delay = LANE_GAP },
        { Type = "Basic 2", Path = 2, Count = 2, Modifiers = {}, Delay = LANE_GAP },
        { Type = "Basic 1", Path = 1, Count = 2, Modifiers = { Modifier2 }, Delay = LANE_GAP },
        { Type = "Basic 2", Path = 2, Count = 2, Modifiers = {}, Delay = LANE_GAP },
        { Type = "Basic 1", Path = 1, Count = 1, Modifiers = {}, Delay = LANE_GAP },
        { Type = "Elite 1", Path = 1, Count = 2, Modifiers = {}, Shield = 3 },
        { Type = "Basic 2", Path = 2, Count = 1, Modifiers = { Modifier1 }, Delay = LANE_GAP }
    },

    [12] = {
        -- Clash pair, spawned together so they reach the crossing at the same time
        {
            { Type = "Basic 1", Path = 1, Count = 1, Modifiers = {}, Tags = { "Clash" } },
            { Type = "Basic 2", Path = 2, Count = 1, Modifiers = {}, Tags = { "Clash" } }
        },
        { Type = "Basic 2", Path = 2, Count = 2, Modifiers = {}, Delay = LANE_GAP },
        { Type = "Basic 1", Path = 1, Count = 2, Modifiers = {}, Delay = LANE_GAP },
        { Type = "Basic 2", Path = 2, Count = 2, Modifiers = {}, Delay = LANE_GAP },
        { Type = "Basic 1", Path = 1, Count = 2, Modifiers = {}, Delay = LANE_GAP },
        { Type = "Basic 2", Path = 2, Count = 2, Modifiers = {}, Delay = LANE_GAP },
        { Type = "Elite 1", Path = 1, Count = 1, Modifiers = {}, Shield = 3, Delay = LANE_GAP },
        { Type = "Basic 1", Path = 1, Count = 2, Modifiers = { Modifier1 } }
    },

    [13] = {
        -- Clash pair, spawned together so they reach the crossing at the same time
        {
            { Type = "Basic 1", Path = 1, Count = 1, Modifiers = {}, Tags = { "Clash" } },
            { Type = "Basic 2", Path = 2, Count = 1, Modifiers = {}, Tags = { "Clash" } }
        },
        { Type = "Basic 1", Path = 1, Count = 2, Modifiers = {}, Delay = LANE_GAP },
        { Type = "Basic 2", Path = 2, Count = 2, Modifiers = {}, Delay = LANE_GAP },
        { Type = "Basic 1", Path = 1, Count = 2, Modifiers = {}, Delay = LANE_GAP },
        { Type = "Basic 2", Path = 2, Count = 2, Modifiers = { Modifier2 }, Delay = LANE_GAP },
        { Type = "Elite 1", Path = 1, Count = 1, Modifiers = {}, Delay = LANE_GAP },
        { Type = "Basic 1", Path = 1, Count = 2, Modifiers = {} },
        { Type = "Basic 2", Path = 2, Count = 2, Modifiers = {}, Shield = 3, Delay = LANE_GAP },
        { Type = "Basic 1", Path = 1, Count = 2, Modifiers = { Modifier1 }, Delay = LANE_GAP }
    },

    [14] = {
        -- Clash pair, spawned together so they reach the crossing at the same time
        {
            { Type = "Basic 1", Path = 1, Count = 1, Modifiers = {}, Tags = { "Clash" } },
            { Type = "Basic 2", Path = 2, Count = 1, Modifiers = {}, Tags = { "Clash" } }
        },
        { Type = "Basic 2", Path = 2, Count = 2, Modifiers = {}, Delay = LANE_GAP },
        { Type = "Basic 1", Path = 1, Count = 2, Modifiers = { Modifier1 }, Delay = LANE_GAP },
        { Type = "Basic 2", Path = 2, Count = 2, Modifiers = {}, Delay = LANE_GAP },
        { Type = "Basic 1", Path = 1, Count = 2, Modifiers = { Modifier2 }, Delay = LANE_GAP },
        { Type = "Elite 1", Path = 1, Count = 1, Modifiers = {} },
        { Type = "Basic 2", Path = 2, Count = 2, Modifiers = {}, Delay = LANE_GAP },
        { Type = "Basic 1", Path = 1, Count = 2, Modifiers = {}, Shield = 3, Delay = LANE_GAP },
        { Type = "Basic 2", Path = 2, Count = 2, Modifiers = { Modifier1 }, Delay = LANE_GAP }
    },

    [15] = {
        -- Clash pair, spawned together so they reach the crossing at the same time
        {
            { Type = "Basic 1", Path = 1, Count = 1, Modifiers = {}, Tags = { "Clash" } },
            { Type = "Basic 2", Path = 2, Count = 1, Modifiers = {}, Tags = { "Clash" } }
        },
        { Type = "Basic 1", Path = 1, Count = 2, Modifiers = {}, Delay = LANE_GAP },
        { Type = "Basic 2", Path = 2, Count = 2, Modifiers = { Modifier1 }, Delay = LANE_GAP },
        -- Containment finale, both bosses spawn together and converge on the crossing
        {
            { Type = "Boss 1", Path = 1, Count = 1, Modifiers = { "Veil" } },
            { Type = "Boss 2", Path = 2, Count = 1, Modifiers = {} }
        },
        { Type = "Basic 2", Path = 2, Count = 2, Modifiers = { Modifier2 }, Delay = LANE_GAP },
        { Type = "Basic 1", Path = 1, Count = 2, Modifiers = { Modifier1 }, Delay = LANE_GAP },
        { Type = "Basic 2", Path = 2, Count = 1, Modifiers = {}, Delay = LANE_GAP },
        { Type = "Elite 1", Path = 1, Count = 1, Modifiers = {}, Delay = LANE_GAP },
        { Type = "Basic 1", Path = 1, Count = 2, Modifiers = {}, Shield = 3 },
        { Type = "Basic 2", Path = 2, Count = 2, Modifiers = { Modifier1 }, Delay = LANE_GAP }
    }
}
