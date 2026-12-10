local ServerScriptService = game:GetService("ServerScriptService")
local TournamentClass = require(ServerScriptService.SharedSystems.TournamentSystem.TournamentClass)

--[[
    Tests claim/placement outcomes using another player's REAL stored data
    (BracketName, TeamKey, DataKey, HighestScore) without needing them online
    or touching their profile. Pure read-only lookup against real leaderboards
    - never grants or persists anything.

    Usage: pull BracketName/TeamKey/DataKey/HighestScore straight from a
    player's History/ActiveBrackets entry and pass them in here.
]]

return function(
    context,
    tournamentId: string,
    season: number,
    bracketName: string,
    teamKey: string,
    dataKey: string,
    highestScore: number?
)
    local eval, reason =
        TournamentClass.PreviewClaimRaw(tournamentId, season, bracketName, teamKey, dataKey, highestScore)
    if not eval then
        return `❌ FAIL: {reason}`
    end

    local lines = {}
    table.insert(
        lines,
        `--- Raw Claim Preview: {tournamentId} S{season} | Bracket: {bracketName} | TeamKey: {teamKey} | DataKey: {dataKey} ---`
    )
    table.insert(lines, `✅ Placement found`)
    table.insert(
        lines,
        `   GlobalRank: {eval.GlobalRank or "nil"} | Rank: {eval.Rank or "nil"} | Percentile: {eval.Percentile or "nil"} | TeamCount: {eval.TeamCount}`
    )
    table.insert(lines, `   HighestScore used: {eval.HighestScore}`)
    table.insert(lines, `✅ Reward pool: {#eval.RewardPool} item(s)`)

    for i, reward in eval.RewardPool do
        if reward.Asset then
            table.insert(lines, `  [{i}] {reward.Asset} x{reward.Amount}`)
        elseif reward.Seasonal then
            local parts = {}
            for _, s in reward.Seasonal do
                table.insert(parts, `{s.Asset} x{s.Amount}`)
            end
            table.insert(lines, `  [{i}] Seasonal: {table.concat(parts, ", ")}`)
        else
            table.insert(lines, `  [{i}] {game:GetService("HttpService"):JSONEncode(reward)}`)
        end
    end

    if eval.RewardsTable and eval.RewardsTable.HighestScore then
        table.insert(lines, `Milestone tiers (score = {eval.HighestScore}):`)
        for _, tier in eval.RewardsTable.HighestScore do
            table.insert(lines, `  {eval.HighestScore >= tier.Score and "✅" or "❌"} Floor {tier.Score}`)
        end
    end

    return table.concat(lines, "\n")
end
