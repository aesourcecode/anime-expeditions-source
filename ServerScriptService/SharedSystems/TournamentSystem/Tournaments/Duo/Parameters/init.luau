local BaseTournament = require(script.Parent.Parent.BaseTournament)

local Parameters = {
    Id = script.Parent.Name,
    DisplayName = "Duo Tournament",
    StartTime = os.time({
        year = 2026,
        month = 7,
        day = 9,
        hour = 19,
        min = 0,
        sec = 0
    }),
    SeedOffset = 123456789, -- Random numbered seed
    Duration = 60 * 60 * 24 * 7,
    PlayerCount = 2,
    RequiresTeam = true,

    ModifierCount = 2,
    ExtraModifiers = { "None", "Traitless" },
    ScoreTypes = { "TotalDamage", "TotalKills" },

    DebuffRanges = {
        { Min = -150, Max = -75 }, -- Primary Buff
        { Min = 50, Max = 75 } -- Primary Debuff
    },
    BuffRanges = {
        { Min = -75, Max = -50 }, -- Secondary Buff
        { Min = 25, Max = 50 } -- Secondary Debuff
    },

    Rewards = {},
    LayoutOrder = 2
}
Parameters.__index = BaseTournament
setmetatable(Parameters, Parameters)

for _, module in script.Rewards:GetChildren() do
    Parameters.Rewards[module.Name] = require(module)
end

return Parameters
