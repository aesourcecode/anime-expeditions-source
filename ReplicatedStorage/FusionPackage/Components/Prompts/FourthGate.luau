local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Rules = require(ReplicatedStorage.Shared.FourthGateRules)
local State = require(Package.State)
local Components = {
    StageEntryPrompt = require(Package.Components.Prompts.StageEntryPrompt)
}

return function(parentScope: Fusion.Scope, props)
    local route = Rules.GetQueueData(props.Run)
    if not route then
        return nil
    end

    local scope = Fusion.innerScope(parentScope, Fusion, State, Components)
    local difficulty = scope:GetState("SelectedDifficulty")
    difficulty:set(route.Difficulty)
    local queueData = scope:Computed(function(use)
        local data = table.clone(route)
        data.Difficulty = use(difficulty)
        return data
    end)
    local stage = Rules.GetNextStage(props.Run)
    local title = if stage then `4th Gate · Stage {stage}/{Rules.StageCount}` else "4th Gate · Reward Pending"

    scope:StageEntryPrompt({
        Title = title,
        QueueData = queueData,
        Gradient = Colors.Gradients.FourthGate,
        HideActs = true,
        OnSelect = props.OnSelect,
        OnClose = props.OnClose
    })
    return scope
end
