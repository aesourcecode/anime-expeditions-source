local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local ReplicaClient = require("@game/ReplicatedStorage/Shared/ReplicaClientBindings")

local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Colors = require(FusionPackage:WaitForChild("Colors"))
local HighlightGroup = require(Shared:WaitForChild("HighlightGroup"))

local INTERACT_DISTANCE = 12

local highlight = HighlightGroup.new("InfernalMechanicHighlight", {
    FillColor = Colors.Orange,
    FillTransparency = 0.95,
    OutlineColor = Colors.Orange,
    OutlineTransparency = 0
})

return function(enemyModel: Model, replica: ReplicaClient.Replica)
    local tags = replica.Data.Tags
    if not tags or not table.find(tags, "InfernalMechanic") then
        return
    end

    highlight:AddInstance(enemyModel)

    enemyModel:SetAttribute("ActionText", "Put Out")
    enemyModel:SetAttribute("ObjectText", "Infernal")
    enemyModel:SetAttribute("MaxActivationDistance", INTERACT_DISTANCE)

    local removed = false
    local cleanup
    local function removeInteract()
        if removed then
            return
        end
        removed = true

        if cleanup then
            cleanup()
        end
        highlight:RemoveInstance(enemyModel)
        enemyModel:RemoveTag("Interactable")
        enemyModel:SetAttribute("ActionText", nil)
        enemyModel:SetAttribute("ObjectText", nil)
        enemyModel:SetAttribute("MaxActivationDistance", nil)
    end

    cleanup = Nodes.ADD_INTERACT_CALLBACK:InvokeSelf(enemyModel, function()
        if removed or not replica or not next(replica) then
            return
        end
        replica:FireServer("PutOut")
        removeInteract()
    end)

    enemyModel:AddTag("Interactable")
    replica.Maid:Add(removeInteract)
end
