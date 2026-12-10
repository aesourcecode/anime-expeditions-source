local Package = script:FindFirstAncestor("FusionPackage")

local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Types = require(Package.Types)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

local MapProcessors = Package.Components.Processors.Map
local Components = {
    MapProcessor = require(Package.Components.Processors.Map),
    GamemodeProcessor = require(Package.Components.Processors.Gamemode),
    EventInfoProcessor = require(Package.Components.Processors.Event.EventInfo)
}

local function processor(scope: Fusion.Scope, queueData: Fusion.UsedAs<Types.QueueData?>)
    local scope = innerScope(scope, Fusion, State, Components)

    local eventId = scope:KeyOf(queueData, "EventId")
    local gamemode = scope:KeyOf(queueData, "Gamemode")
    local gamemodeStates = scope:GamemodeProcessor({
        Gamemode = gamemode
    })

    local gamemodeProcessor = scope:ChildOf(MapProcessors, gamemode)
    local eventGamemodeProcessor = scope:ChildOf(MapProcessors, eventId)

    local gamemodeMapStates = scope:Computed(function(use, scope: typeof(scope))
        local processorModule = use(eventGamemodeProcessor) or use(gamemodeProcessor)
        if processorModule then
            local success, result = pcall(require, processorModule)
            if not success then
                warn(result)
                return
            end

            local processor = result
            local success, result = pcall(processor, scope, queueData)
            if success then
                return result
            else
                warn(result)
            end
        end
        return use(queueData)
    end)

    local mapStates = scope:MapProcessor(gamemodeMapStates)
    local mergedData = scope:Merge(mapStates, gamemodeMapStates)
    local rewards = scope:KeyOf(mergedData, "Rewards")
    local maxPlayers =
        scope:TKeyOf(Dependencies.Information.Events, { eventId, "MaxPlayers" }, gamemodeStates.MaxPlayers)

    return Utils.merge(mapStates, {
        QueueData = queueData,
        Label = scope:KeyOf(mergedData, "Label"),
        DifficultyLabel = scope:KeyOf(mergedData, "DifficultyLabel"),
        DifficultyGradient = scope:KeyOf(mergedData, "DifficultyGradient"),
        GamemodeDisplayName = scope:KeyOf(mergedData, "GamemodeDisplayName"),
        GamemodeGradient = scope:KeyOf(mergedData, "GamemodeGradient"),
        Difficulties = scope:KeyOf(mergedData, "Difficulties"),
        GameModifiers = scope:KeyOf(mergedData, "GameModifiers"),
        EnemyResistances = scope:KeyOf(mergedData, "EnemyResistances"),
        TeamPreset = scope:KeyOf(mergedData, "TeamPreset"),
        FeaturedEquipment = scope:KeyOf(mergedData, "FeaturedEquipment"),
        Rewards = rewards,
        HasRewards = scope:IsFilled(rewards),
        NextAllowed = scope:KeyOf(mergedData, "NextAllowed"),
        MapLocked = gamemodeStates.MapLocked,
        MaxPlayers = maxPlayers
    })
end
export type State = typeof(processor())
return processor
