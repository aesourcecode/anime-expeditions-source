local HttpService = game:GetService("HttpService")
local ServerStorage = game:GetService("ServerStorage")

local PlayerClasses = require(ServerStorage.Modules.PlayerClasses)

local ModeToTournamentId = {
    Default = "TowerOfGod",
    Traitless = "TowerOfGod_Traitless",
    TowerOfGod = "TowerOfGod",
    TowerOfGod_Traitless = "TowerOfGod_Traitless"
}

local function Encode(value: any): string
    local success, encoded = pcall(function()
        return HttpService:JSONEncode(value)
    end)
    if success then
        return encoded
    end
    return tostring(value)
end

return function(context, player: Player?, mode: string?)
    local targetPlayer = player or context.Executor
    local playerClass = PlayerClasses[targetPlayer]
    if not playerClass then
        return `No PlayerClass for {targetPlayer.Name}`
    end

    local modeKey = mode or "Default"
    local tournamentId = ModeToTournamentId[modeKey]
    if not tournamentId then
        return `Invalid Mode "{modeKey}". Use Default or Traitless.`
    end

    local tournamentRoot = playerClass:Get({ "TournamentData", "ActiveBrackets", tournamentId })
    local seasonData = playerClass:Get({ "TournamentData", "ActiveBrackets", tournamentId, "1" })

    local lines = {
        `--- Tower data for {targetPlayer.Name} ({targetPlayer.UserId}) ---`,
        `TournamentId: {tournamentId}`,
        `Mode: {modeKey}`,
        `Season 1 HighestScore: {seasonData and seasonData.HighestScore}`,
        `Season 1 ClaimedMilestones: {Encode(seasonData and seasonData.ClaimedMilestones)}`,
        `Season 1 Full Entry: {Encode(seasonData)}`,
        `All Seasons Root: {Encode(tournamentRoot)}`,
        `---`
    }
    print(lines)
    return table.concat(lines, "\n")
end
