local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Colors = require(ReplicatedStorage:WaitForChild("FusionPackage"):WaitForChild("Colors"))

local ManualTournament = require(script.Parent.Parent.ManualTournament)

local Parameters = {
    Id = script.Parent.Name,
    Season = 4,
    SeasonEndDisplay = "UPD 6",
    SeasonEndTimes = { -- !! MUST ADD WHEN CHANGING SEASON, ADD PREVIOUS SEASON
        [1] = os.time({
            year = 2026,
            month = 8,
            day = 10,
            hour = 2,
            min = 0,
            sec = 0
        }),
        [2] = os.time({
            year = 2026,
            month = 9,
            day = 24,
            hour = 2,
            min = 0,
            sec = 0
        }),
        [3] = os.time({
            year = 2026,
            month = 10,
            day = 23,
            hour = 2,
            min = 0,
            sec = 0
        })
    },

    PlayerCount = 4,
    MaxBrackets = 1,
    IsGlobalTournament = true,

    FinalizeTeamOnJoin = true,
    CombineSameScoreRanks = true,

    Gamemode = "InfiniteTournament",
    Gradient = Colors.Gradients.FireGradient,

    -- DebuffRanges = { { Min = -150, Max = -75 }, -- Primary Buff { Min = 50, Max = 75 }, --
    -- Primary Debuff }, BuffRanges = { { Min = -75, Max = -50 }, -- Secondary Buff { Min =
    -- 25, Max = 50 }, -- Secondary Debuff },

    Resistances = {},
    Modifiers = {},

    SeasonMaps = require(script.SeasonMaps),
    Maps = {
        {
            MapName = "Dressrosa",
            ActName = "Act 5"
        },
        {
            MapName = "KingsTomb",
            ActName = "Act 1"
        },
        {
            MapName = "WestCity",
            ActName = "Act 5"
        },
        {
            MapName = "RedLake",
            ActName = "Act 5"
        },
        {
            MapName = "FlamingMonastery",
            ActName = "Act 5"
        }
    },

    ScoreTypes = { "WavesCleared" },

    Rewards = {}
}
Parameters.__index = ManualTournament
setmetatable(Parameters, Parameters)

for _, module in script.Rewards:GetChildren() do
    Parameters.Rewards[module.Name] = require(module)
end

return Parameters
