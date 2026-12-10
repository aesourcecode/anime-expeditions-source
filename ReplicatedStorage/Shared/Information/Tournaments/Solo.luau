local Solo = {}

function Solo:GetSeasonDisplayName(tournamentInfo: {}, season: number): number | string
    if season == 1 then
        return "EA"
    end

    local realSeason = season - 1
    return realSeason
end

return Solo
