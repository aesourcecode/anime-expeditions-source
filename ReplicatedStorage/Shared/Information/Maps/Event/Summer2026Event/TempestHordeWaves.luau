local Basic1Modifiers = {}
local Elite1Modifiers = { "Shield", "WetGrenadier" } -- Fishmen Grenadier (Chew)
local Elite2Modifiers = { "Burrowing", "Inker" } -- Octopus Gunner (Ikalgo)
local Elite3Modifiers = { "Stationary" } -- Old Fisherman
local Boss2Modifiers = { "Stunner", "WetAura" } -- Sharkfang

-- Indexed by storm offset within the storm window (offset + 1). offset 0 = horde wave
-- (20, 40, 60...), offset 4 = last storm wave (24, 44, 64...)
return {
    -- offset 0 (wave 20) — boosted horde
    [1] = {
        { Type = "Basic 1", Count = 12, Modifiers = Basic1Modifiers },
        { Type = "Basic 1", Count = 10, Modifiers = Basic1Modifiers },
        { Type = "Elite 1", Count = 3, Modifiers = Elite1Modifiers },
        { Type = "Elite 2", Count = 2, Modifiers = Elite2Modifiers },
        { Type = "Boss 2", Count = 1, Modifiers = Boss2Modifiers, Path = 1 },
        { Type = "Boss 2", Count = 1, Modifiers = Boss2Modifiers, Path = 2 }
    },

    -- offset 1 (wave 21)
    [2] = {
        { Type = "Basic 1", Count = 10, Modifiers = Basic1Modifiers },
        { Type = "Basic 1", Count = 8, Modifiers = Basic1Modifiers },
        { Type = "Elite 1", Count = 2, Modifiers = Elite1Modifiers },
        { Type = "Elite 2", Count = 1, Modifiers = Elite2Modifiers }
    },

    -- offset 2 (wave 22)
    [3] = {
        { Type = "Basic 1", Count = 10, Modifiers = Basic1Modifiers },
        { Type = "Basic 1", Count = 8, Modifiers = Basic1Modifiers, Shield = 3 },
        { Type = "Elite 1", Count = 2, Modifiers = Elite1Modifiers },
        { Type = "Elite 2", Count = 2, Modifiers = Elite2Modifiers }
    },

    -- offset 3 (wave 23)
    [4] = {
        { Type = "Basic 1", Count = 12, Modifiers = Basic1Modifiers },
        { Type = "Elite 1", Count = 3, Modifiers = Elite1Modifiers },
        { Type = "Elite 2", Count = 2, Modifiers = Elite2Modifiers },
        { Type = "Elite 3", Count = 1, Modifiers = Elite3Modifiers }
    },

    -- offset 4 (wave 24)
    [5] = {
        { Type = "Basic 1", Count = 14, Modifiers = Basic1Modifiers },
        { Type = "Basic 1", Count = 10, Modifiers = Basic1Modifiers, Shield = 5 },
        { Type = "Elite 1", Count = 3, Modifiers = Elite1Modifiers },
        { Type = "Elite 2", Count = 2, Modifiers = Elite2Modifiers },
        { Type = "Elite 3", Count = 1, Modifiers = Elite3Modifiers },
        { Type = "Boss 2", Count = 1, Modifiers = Boss2Modifiers, Path = 1 },
        { Type = "Boss 2", Count = 1, Modifiers = Boss2Modifiers, Path = 2, Tags = { "TempestHordeBoss" } }
    }
}
