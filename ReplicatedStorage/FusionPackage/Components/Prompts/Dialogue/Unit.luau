local Players = game:GetService("Players")

local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local DialoguePrompt = require(Package.Components.Prompts.Dialogue)
local UnitProcessor = require(Package.Components.Processors.Asset.Unit)
local Components = {
    DialoguePrompt = DialoguePrompt,
    QuestDataProcessor = require(Package.Components.Processors.QuestData)
}

type Properties = {
    UnitStates: UnitProcessor.State
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local unitStates = props.UnitStates

    local displayName = Players.LocalPlayer.DisplayName
    local questStates = scope:QuestDataProcessor({
        Category = "Unit",
        Quest = unitStates.Asset
    })

    local function getEvolveQuestDialogue()
        local objectives = peek(questStates.Objectives)
        local dialogue = {
            "I can only evolve after completing the following...\n",
            "Speak to me again once you've completed all of my tasks."
        }

        local objectiveArray = {}
        for objective, objectiveInfo in objectives do
            local description = objectiveInfo.Description
            if #objectiveArray > 0 then
                description = string.lower(string.sub(description, 1, 1)) .. string.sub(description, 2)
            end
            table.insert(objectiveArray, description)
        end

        local concatObjectives = table.concat(objectiveArray, ", ") .. "."
        dialogue[1] ..= concatObjectives

        return {
            Dialogue = dialogue
        }
    end

    return scope:DialoguePrompt({
        Dialogue = {
            Unit = unitStates.Asset,

            Dialogue = `Hey, {displayName}. What's up?`,

            Choices = {
                { Choice = "Unit Evolution", Dialogue = getEvolveQuestDialogue() }
            }
        }
    })
end
