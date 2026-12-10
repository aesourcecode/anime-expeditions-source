local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Nodes = require(ReplicatedStorage.Nodes)

local BaseTournament = require(script.Parent.Parent.ManualTournament)

local Parameters = {
    Id = script.Parent.Name,
    DisplayName = "Release Tournament",
    SeedOffset = 12345678, -- Random numbered seed
    SeasonEndDisplay = "Ended",
    Season = 1,
    SeasonEndTimes = { -- !! MUST ADD WHEN CHANGING SEASON, ADD PREVIOUS SEASON
        [1] = os.time({
            year = 2026,
            month = 8,
            day = 10,
            hour = 2,
            min = 0,
            sec = 0
        })
    },

    -- Duration = 60 * 60 * 24 * 7,
    PlayerCount = 1,
    ModifierCount = 2,
    FinalizeTeamOnJoin = true,

    MaxSeasons = 1,
    -- MaxBrackets = 1, -- added after to stop
    ScoreTypes = { "TotalDamage" },

    Map = "SchoolGrounds",

    Modifiers = {
        BossWaves = true,
        Speedy = 35
    },

    Resistances = {
        Storm = -165,
        Flame = -130,
        Light = 50,
        Gale = 20
    },

    Rewards = {},
    LayoutOrder = 0
}
Parameters.__index = BaseTournament
setmetatable(Parameters, Parameters)

for _, module in script.Rewards:GetChildren() do
    Parameters.Rewards[module.Name] = require(module)
end

-- function Parameters:GetSeasonEndTime(season: number?): number --if true then return
-- os.time() + 86400 end local releaseTournamentEvent =
-- Nodes.WAIT_FOR_EVENT:InvokeSelf("ReleaseTournament") if not releaseTournamentEvent then
-- return math.huge end return releaseTournamentEvent:GetEndTime() end

function Parameters:IsSeasonEnded(): boolean
    -- if true then return false end
    local isEventActive = Nodes.EVENT_IS_ACTIVE:InvokeSelf("ReleaseTournament")
    if not isEventActive then
        return true
    end
    return false
end

return Parameters
