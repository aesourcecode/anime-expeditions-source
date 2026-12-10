local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Package = script:FindFirstAncestor("FusionPackage")

local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Tracking = require(ReplicatedStorage.Shared.StarMissionTracking)
local innerScope = Fusion.innerScope

local QuestDataProcessor = require(Package.Components.Processors.QuestData)

export type Properties = {
    QuestStates: QuestDataProcessor.State,
    Objective: Fusion.UsedAs<string>,
    GameState: Fusion.UsedAs<{}>?,
    GamePlayerState: Fusion.UsedAs<{}>?
}

local function processor(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State)

    -- Mission eligibility changes independently of the frequently updated counters.
    local questStates = props.QuestStates
    local gameState = props.GameState or Dependencies.GameState
    local playerState = props.GamePlayerState or Dependencies.GamePlayerState
    local parameters = scope:KeyOf(gameState, "Parameters")
    local objective = scope:KeyOf(questStates.Objectives, props.Objective)
    local conditions = scope:Computed(function(use)
        if use(questStates.Category) ~= "Star" or use(questStates.Completed) then
            return nil
        end

        local objectiveInfo = use(objective)
        if not objectiveInfo or not Tracking.MatchesParameters(objectiveInfo, use(parameters)) then
            return nil
        end

        local trackedConditions = Tracking.GetConditions(objectiveInfo)
        return if #trackedConditions > 0 then trackedConditions else nil
    end)

    return {
        Conditions = conditions,
        GameState = gameState,
        GamePlayerState = playerState
    }
end

export type State = typeof(processor())
return processor
