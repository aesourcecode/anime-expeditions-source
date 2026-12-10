local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Colors = require(ReplicatedStorage:WaitForChild("FusionPackage"):WaitForChild("Colors"))

local ManualTournament = require(script.Parent.Parent.ManualTournament)

local Parameters = {
    Id = script.Parent.Name,
    DisplayName = "Traitless Tower",
    Season = 2,
    SeasonEndDisplay = "TBD",
    SeasonEndTimes = { -- !! MUST ADD WHEN CHANGING SEASON, ADD PREVIOUS SEASON
        [1] = os.time({
            year = 2026,
            month = 9,
            day = 22,
            hour = 0,
            min = 0,
            sec = 0
        })
    },
    Update = 1,

    PlayerCount = 1,
    MaxBrackets = 1,
    FinalizeTeamOnJoin = true,

    Gradient = Colors.Gradients.FireGradient,

    ScoreTypes = { "FloorsReached" },
    Milestones = require(script.Milestones),
    NextAllowed = true,

    Rewards = {}
}
Parameters.__index = ManualTournament
setmetatable(Parameters, Parameters)

for _, module in script.Rewards:GetChildren() do
    Parameters.Rewards[module.Name] = require(module)
end

return Parameters
