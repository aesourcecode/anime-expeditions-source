local ReplicatedStorage = game:GetService("ReplicatedStorage")

local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Actions = require(FusionPackage.Actions)
local Colors = require(FusionPackage:WaitForChild("Colors"))
local Fusion = require("@packages/Fusion")
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local State = require(FusionPackage.State)

local scoped = Fusion.scoped

local TrunksEVOItem = require(ReplicatedStorage.Assets.Items.TrunksEVOItem)
local QueueData = TrunksEVOItem.QueueData

local Components = {
    StageEntryPrompt = require(FusionPackage.Components.Prompts.StageEntryPrompt)
}
local scope = scoped(Fusion, State, Components)

local function promptStageEntry(stageEntry: {})
    scope:StageEntryPrompt(stageEntry)
end
scope:BindAction("PromptStageEntrance", promptStageEntry)

Nodes.ADD_ITEM_USE_CALLBACK:InvokeSelf("TrunksEVOItem", function()
    -- Prompt map entry menu using QueueData
    scope:StageEntryPrompt({
        Title = "The Drink's Trial",
        QueueData = QueueData,
        Gradient = Colors.Gradients.Veil,
        HideActs = true,

        OnSelect = function(queueData)
            Actions.CancelMatchmaking()
            Actions.PartySetQueueData(queueData)
            Actions.ToggleMenu("Play")
        end
    })
end)
