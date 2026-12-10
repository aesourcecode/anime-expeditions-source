local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local Actions = require(ReplicatedStorage:WaitForChild("FusionPackage").Actions)

Nodes.PROMPT_FOURTH_GATE:Connect(function(run)
    Actions.PromptFourthGate(run)
end)
