local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Nodes = require(ReplicatedStorage.Nodes)

-- After server verifies interaction, set as uninteractable
Nodes.SCAVENGER_HUNT_ASSET_FOUND:Connect(function(foundAsset: any)
    if typeof(foundAsset) ~= "Instance" then
        return
    end
    foundAsset:RemoveTag("Interactable")
end)
