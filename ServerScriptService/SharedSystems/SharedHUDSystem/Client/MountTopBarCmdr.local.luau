local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local Information = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Information"))
local CmdrClient = require(ReplicatedStorage:WaitForChild("CmdrClient"))

if Information:HasCommandAccess() then
    Nodes.TOP_BAR_ADD_DROPDOWN_ACTION:InvokeSelf("ToggleCmdr", function()
        CmdrClient:Toggle()
    end)
end
