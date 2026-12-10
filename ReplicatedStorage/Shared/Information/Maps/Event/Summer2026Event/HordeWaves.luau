local Basic1Modifiers = {} -- Wet speed comes from the Wet status
local Elite1Modifiers = { "Shield", "WetGrenadier" } -- Fishmen Grenadier (Chew)
local Elite2Modifiers = { "Burrowing", "Inker" } -- Octopus Gunner (Ikalgo)
local Elite3Modifiers = { "Stationary" } -- Old Fisherman
local Boss1Modifiers = { "HealAndCleanseOnWet" } -- Fishmen Boss (Arlong)
local Boss2Modifiers = { "Stunner", "WetAura" } -- Sharkfang

return {
    -- horde 1 (wave 20)
    [1] = {
        { Type = "Basic 1", Count = 8, Modifiers = Basic1Modifiers },
        { Type = "Basic 1", Count = 6, Modifiers = Basic1Modifiers },
        { Type = "Elite 1", Count = 2, Modifiers = Elite1Modifiers },
        { Type = "Elite 2", Count = 1, Modifiers = Elite2Modifiers },
        { Type = "Boss 2", Count = 1, Modifiers = Boss2Modifiers, Path = 1 },
        { Type = "Boss 2", Count = 1, Modifiers = Boss2Modifiers, Path = 2 }
    },

    -- horde 2 (wave 40)
    [2] = {
        { Type = "Basic 1", Count = 10, Modifiers = Basic1Modifiers },
        { Type = "Elite 1", Count = 2, Modifiers = Elite1Modifiers },
        { Type = "Elite 2", Count = 2, Modifiers = Elite2Modifiers },
        { Type = "Basic 1", Count = 8, Modifiers = Basic1Modifiers, Shield = 3 },
        { Type = "Elite 3", Count = 1, Modifiers = Elite3Modifiers },
        { Type = "Boss 2", Count = 1, Modifiers = Boss2Modifiers, Path = 1 },
        { Type = "Boss 2", Count = 1, Modifiers = Boss2Modifiers, Path = 2 }
    },

    -- horde 3 (wave 60)
    [3] = {
        { Type = "Basic 1", Count = 12, Modifiers = Basic1Modifiers },
        { Type = "Elite 1", Count = 3, Modifiers = Elite1Modifiers },
        { Type = "Elite 2", Count = 2, Modifiers = Elite2Modifiers },
        { Type = "Elite 3", Count = 2, Modifiers = Elite3Modifiers },
        { Type = "Basic 1", Count = 10, Modifiers = Basic1Modifiers, Shield = 5 },
        { Type = "Boss 1", Count = 1, Modifiers = Boss1Modifiers },
        { Type = "Boss 2", Count = 1, Modifiers = Boss2Modifiers }
    },

    -- horde 4 (wave 80+) - cycles if more hordes than entries
    [4] = {
        { Type = "Basic 1", Count = 14, Modifiers = Basic1Modifiers },
        { Type = "Elite 1", Count = 3, Modifiers = Elite1Modifiers },
        { Type = "Elite 2", Count = 3, Modifiers = Elite2Modifiers },
        { Type = "Elite 3", Count = 2, Modifiers = Elite3Modifiers },
        { Type = "Basic 1", Count = 10, Modifiers = Basic1Modifiers, Shield = 5 },
        { Type = "Boss 1", Count = 1, Modifiers = Boss1Modifiers }
    }
}
