local Players = game:GetService("Players")

local Package = script:FindFirstAncestor("FusionPackage")

local Constants = require(Package.Constants)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

local Components = {
    MapProcessor = require(Package.Components.Processors.Map)
}

type Properties = {
    TournamentId: Fusion.UsedAs<string>,
    Season: Fusion.UsedAs<number>?,
    [any]: any
}

local function processor(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    local osTime = scope:ServerTime()
    local tournamentData = scope:KeyOf(Dependencies.TournamentData, props.TournamentId)

    local currentSeason = scope:KeyOf(tournamentData, "Season")
    local season = scope:Fallback(props.Season, currentSeason)
    local displaySeason = scope:Computed(function(use)
        local tournamentData = use(tournamentData) or {}
        local season = use(season) or 1
        return Dependencies.Information.Tournaments:GetSeasonDisplayName(tournamentData, season)
    end)

    local seasonKey = scope:Output(tostring, season)
    local localPlayer = Players.LocalPlayer

    local playerData = scope:KeyOf(Dependencies.PlayerData, "TournamentData")
    local seasonData = scope:KeyOf(playerData, "ActiveBrackets", props.TournamentId, seasonKey)
    local highestScore = scope:Fallback(scope:KeyOf(seasonData, "HighestScore"), 0)
    local isRewardClaimed = scope:KeyOf(seasonData, "RewardClaimed")
    local hasScore = scope:IsGreaterThan(highestScore, 0)

    local isGlobalTournament = scope:KeyOf(tournamentData, "IsGlobalTournament")
    local bracketName = scope:Switch(isGlobalTournament)({
        Default = scope:KeyOf(seasonData, "BracketName"),
        [true] = "1"
    })
    local maxBrackets = scope:KeyOf(tournamentData, "MaxBrackets")
    local bracketDisplay = scope:Computed(function(use, scope: typeof(scope))
        local Information = use(Dependencies.Information) or {}
        local Tournaments = Information.Tournaments or {}

        if Tournaments.GetBracketDisplayName then
            local bracketName = use(bracketName)
            if bracketName == nil then
                return "???"
            end
            return Information.Tournaments:GetBracketDisplayName(bracketName)
        end
    end)

    -- Modifiers local modifiers = scope:Fallback(scope:KeyOf(tournamentData,
    -- "Modifiers"), {})
    local modifiers = scope:Computed(function(use, scope: typeof(scope))
        local staticModifiers = use(scope:KeyOf(tournamentData, "Modifiers"))
        if staticModifiers then
            return staticModifiers
        end

        local Information = use(Dependencies.Information)
        local Tournaments = Information and Information.Tournaments
        if not Tournaments then
            return {}
        end

        local tData = use(tournamentData)
        local bracket = use(bracketName)
        if not tData or not bracket or not tData.Info or not tData.Info.ModifierCount then
            return {}
        end

        local useBracketSeed = tData.BracketSeed == true
        local seed = (useBracketSeed and bracket) and Tournaments:GetBracketSeed(bracket, tData.Season, tData.Seed)
            or tData.Seed
        local prevSeed = (useBracketSeed and bracket)
                and Tournaments:GetBracketSeed(bracket, tData.Season - 1, tData.PrevSeed)
            or tData.PrevSeed
        return Tournaments:ComputeModifiers(tData, seed, prevSeed)
    end)

    local modifierCount = scope:Length(modifiers)
    local hasModifiers = scope:IsFilled(modifiers)

    -- local enemyResistances = scope:KeyOf(tournamentData, "Resistances")
    local enemyResistances = scope:Computed(function(use, scope: typeof(scope))
        local staticResistances = use(scope:KeyOf(tournamentData, "Resistances"))
        if staticResistances then
            return staticResistances
        end

        local Information = use(Dependencies.Information)
        local Tournaments = Information and Information.Tournaments
        if not Tournaments then
            return {}
        end

        local tData = use(tournamentData)
        local bracket = use(bracketName)
        if not bracket or not tData or not tData.Info or not tData.Info.DebuffRanges or not tData.Info.BuffRanges then
            return {}
        end

        local useBracketSeed = tData.BracketSeed == true
        local seed = (useBracketSeed and bracket) and Tournaments:GetBracketSeed(bracket, tData.Season, tData.Seed)
            or tData.Seed
        return Tournaments:ComputeResistances(tData, seed)
    end)

    local elementBuffCount = scope:Length(enemyResistances)
    local hasEnemyResistances = scope:IsFilled(enemyResistances)

    local endsAt = scope:KeyOf(tournamentData, "EndsAt")
    local seasonEndDisplay = scope:KeyOf(tournamentData, "SeasonEndDisplay")
    local timeLeft = scope:Computed(function(use, scope: typeof(scope))
        local endsAt = use(endsAt) or 0
        local osTime = use(osTime) or 0
        return math.max(endsAt - osTime, 0)
    end)
    local displayTimeLeft = scope:Computed(function(use)
        local seasonEndDisplay = use(seasonEndDisplay) or 0
        if type(seasonEndDisplay) == "string" then
            return seasonEndDisplay
        end

        local timeLeft = use(timeLeft) or 0
        return Utils.formatTime(timeLeft, 2, "Short")
    end)

    -- Teams
    local playerLimit = scope:Fallback(scope:KeyOf(tournamentData, "PlayerCount"), 1)
    local finalizedTeamKey = scope:KeyOf(seasonData, "TeamKey")
    local creatingTeam = scope:KeyOf(Dependencies.SessionData, "NewTournamentTeam", props.TournamentId)
    local finalizedTeam = scope:Output(string.split, finalizedTeamKey, ",")
    local team = scope:Fallback(creatingTeam, finalizedTeam, { localPlayer.UserId })

    local teamLeader = scope:Fallback(scope:KeyOf(team, 1), localPlayer.UserId)
    local isTeamLeader = scope:Or(scope:IsEqual(teamLeader, localPlayer.UserId))
    local isTeamFinalized = scope:IsValid(finalizedTeamKey)

    local teamStableKeys = scope:Computed(function(use, scope: typeof(scope))
        local playerLimit = use(playerLimit) or 1
        return table.create(playerLimit, true)
    end)
    local isTeamRequired = scope:KeyOf(tournamentData, "RequiresTeam")
    local isTeamsEnabled = isTeamRequired
    local hasTeam = isTeamFinalized

    local teamKey = scope:Computed(function(use, scope: typeof(scope))
        local t = use(team)
        return table.concat(t, ",")
    end)

    -- Rewards
    local rewards = scope:KeyOf(tournamentData, "Rewards")
    local rewardKey = scope:Output(string.format, "S%i", season)
    local seasonRewards = scope:Computed(function(use, scope: typeof(scope))
        local rewards = use(rewards) or {}
        local season = use(season) or 1

        local Information = use(Dependencies.Information) or {}
        local Tournaments = Information.Tournaments
        if Tournaments and Tournaments.GetSeasonRewards then
            return Tournaments:GetSeasonRewards({ Rewards = rewards }, season) or {}
        end

        for index = season, 1, -1 do
            local rewardKey = `S{index}`
            if rewards[rewardKey] then
                return rewards[rewardKey]
            end
        end
        return {}
    end)

    local mapStates = scope:MapProcessor({
        Gamemode = "Tournament",
        MapName = scope:KeyOf(tournamentData, "MapName"),
        ActName = scope:KeyOf(tournamentData, "ActName"),
        Difficulty = scope:KeyOf(tournamentData, "Difficulty")
    })
    local tournamentStates = {
        ID = props.TournamentId,
        TournamentId = props.TournamentId,
        Data = tournamentData,
        TournamentName = scope:Fallback(
            scope:KeyOf(tournamentData, "DisplayName"),
            scope:Output(string.format, "%s Tournament", props.TournamentId)
        ),
        Rewards = scope:KeyOf(seasonRewards, "Rewards"),
        CombineSameScoreRanks = scope:KeyOf(tournamentData, "CombineSameScoreRanks"),
        ScoreType = scope:KeyOf(tournamentData, "ScoreType"),
        Gradient = scope:Fallback(scope:KeyOf(tournamentData, "Gradient"), Constants.GamemodeGradients.Tournament),
        LayoutOrder = scope:KeyOf(tournamentData, "LayoutOrder"),

        Season = season,
        CurrentSeason = currentSeason,
        DisplaySeason = displaySeason,
        SeasonData = seasonData,
        EndsAt = endsAt,
        TimeLeft = timeLeft,
        DisplayTimeLeft = displayTimeLeft,
        Description = "Fight to surpass rivals in your bracket, and get rewarded based on your ranking!\n"
            .. "Brackets are assigned randomly every tournament.",

        Bracket = bracketName,
        BracketDisplay = bracketDisplay,
        MaxBrackets = maxBrackets,
        HighestScore = highestScore,
        HasScore = hasScore,
        IsRewardClaimed = isRewardClaimed,

        PlayerLimit = playerLimit,
        Team = team,
        TeamLeader = teamLeader,
        IsTeamLeader = isTeamLeader,
        TeamStableKeys = teamStableKeys,
        TeamsEnabled = isTeamsEnabled,
        RequiresTeam = isTeamRequired,
        TeamKey = teamKey,
        HasTeam = hasTeam,
        IsTeamFinalized = isTeamFinalized,

        Modifiers = modifiers,
        HasModifiers = hasModifiers,
        ModifierCount = modifierCount,
        EnemyResistances = enemyResistances,
        HasEnemyResistances = hasEnemyResistances,
        ElementBuffCount = elementBuffCount
    }
    return Utils.merge(mapStates, tournamentStates)
end

export type State = typeof(processor())
return processor
