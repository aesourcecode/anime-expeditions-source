local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Constants = require(Package.Constants)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

local Components = {
    MapProcessor = require(Package.Components.Processors.Map),
    TournamentProcessor = require(Package.Components.Processors.Tournament),
    ChallengeTypeProcessor = require(Package.Components.Processors.Map.ChallengeType)
}

type Properties = {
    Floor: Fusion.UsedAs<number>,
    Mode: Fusion.UsedAs<string>?,
    [any]: any
}

local function processor(scope: Fusion.Scope, props: Fusion.UsedAs<Properties>)
    local scope = innerScope(scope, Fusion, State, Components)

    -- States
    local floor = scope:KeyOf(props, "Floor")
    local propsTournamentId = scope:KeyOf(props, "TournamentId")

    -- scope:Observer(props):onChange(function() warn("TowerOfGod Map props", peek(props))
    -- end) warn("TowerOfGod Map props (initial)", peek(props))

    local tournamentId = scope:Switch(props.Mode)({
        Default = "TowerOfGod",
        Traitless = "TowerOfGod_Traitless"
    })
    local resolvedTournamentId = scope:Fallback(propsTournamentId, tournamentId)
    local tournamentStates = scope:TournamentProcessor({
        TournamentId = resolvedTournamentId
    })
    local mapParameters = scope:Computed(function(use)
        local floor = use(floor) or 1
        if floor then
            local season = use(tournamentStates.Season) or 1
            local mapName =
                Dependencies.Information.Tournaments:GetRandomMapFromSeed(season, floor, "Story", { "HuecoMundo" })
            local mapInfo = Dependencies.Information.Maps:GetMapData("Story", mapName) or {}
            local actName =
                Dependencies.Information.Tournaments:GetRandomActFromSeed(season, floor, mapInfo.ActProgression or {})
            return {
                Gamemode = "TowerOfGod",
                TournamentId = use(resolvedTournamentId),
                MapName = mapName,
                ActInfo = Dependencies.Information.Maps:GetActData("Story", mapName, actName)
            }
        end
    end)
    local mapStates = scope:MapProcessor(mapParameters)
    local extraMapInfo = scope:Computed(function(use)
        local floor = use(floor) or 1
        return {
            EnemyResistances = Dependencies.Information.TowerOfGod:BuildFloorResistances(floor)
        }
    end)

    -- Rewards

    -- (MapName/ActName match server SaveCompletion + GetStageRewards)
    local playerCompletedMaps = scope:KeyOf(Dependencies.PlayerData, "CompletedMaps")

    local rewards = scope:Computed(function(use)
        local floor = use(floor) or 1
        local tournamentId = use(resolvedTournamentId)
        local season = use(tournamentStates.Season) or 1
        local queueData = {
            Gamemode = "TowerOfGod",
            MapName = tournamentId,
            ActName = floor,
            Difficulty = `Season {season}`
        }

        local hasCompletedMap = Dependencies.Information.Maps:HasMapCompleted(
            use(playerCompletedMaps) or {},
            queueData.Gamemode,
            queueData.MapName,
            queueData.ActName,
            queueData.Difficulty
        )

        return Dependencies.Information.StageDrops:GetDrops(queueData, {
            HasCompletedMap = hasCompletedMap
        })
    end)
    local hasRewards = scope:IsFilled(rewards)

    return Utils.merge(mapStates, {
        MapInfo = scope:Merge(mapStates.MapInfo, extraMapInfo),
        Label = scope:Computed(function(use, scope: typeof(scope))
            local mapName = use(mapStates.DisplayName)
            local floor = use(floor) or 1
            return `Floor {floor} - {mapName}`
        end),
        GamemodeDisplayName = scope:Switch(props.Mode)({
            Default = Constants.GamemodeDisplayNames.TowerOfGod,
            Traitless = "Traitless " .. Constants.GamemodeDisplayNames.TowerOfGod
        }),
        GamemodeGradient = scope:Switch(props.Mode)({
            Default = Constants.GamemodeGradients.TowerOfGod,
            Traitless = Colors.Gradients.Nightmare
        }),
        EnemyResistances = scope:KeyOf(extraMapInfo, "EnemyResistances"),
        Difficulties = { "Hard" },

        Rewards = rewards,
        HasRewards = hasRewards
    })
end

export type State = typeof(processor())
return processor
