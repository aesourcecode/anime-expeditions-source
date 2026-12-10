local BaseTournament = require(script.Parent.BaseTournament)
local ManualTournament = table.clone(BaseTournament)

function ManualTournament:GetCurrentSeason(): number
    return self.Season or 1
end

function ManualTournament:GetSeasonEndTime(season: number?): number
    local season = season or self:GetCurrentSeason()
    return self.SeasonEndTimes and self.SeasonEndTimes[season] or math.huge
end

function ManualTournament:IsSeasonEnded()
    return false
end

return ManualTournament
