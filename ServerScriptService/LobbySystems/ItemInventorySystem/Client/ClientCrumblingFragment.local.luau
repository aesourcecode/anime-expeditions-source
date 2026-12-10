local ReplicatedStorage = game:GetService("ReplicatedStorage")

local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Actions = require(FusionPackage.Actions)
local Colors = require(FusionPackage:WaitForChild("Colors"))
local Fusion = require("@packages/Fusion")
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local State = require(FusionPackage.State)

local scoped = Fusion.scoped

local CrumblingFragment = require(ReplicatedStorage.Assets.Items.CrumblingFragment)

local Components = {
    StageEntryPrompt = require(FusionPackage.Components.Prompts.StageEntryPrompt)
}
local scope = scoped(Fusion, State, Components)

local function promptStage()
    scope:StageEntryPrompt({
        Title = "Spirit City - Act 4",
        QueueData = CrumblingFragment.QueueData,
        Gradient = Colors.Gradients.Cyan,
        HideActs = true,

        OnSelect = function(queueData)
            Actions.CancelMatchmaking()
            Actions.PartySetQueueData(queueData)
            Actions.ToggleMenu("Play")
        end
    })
end

Nodes.PROMPT_CRUMBLING_FRAGMENT:Connect(promptStage)
