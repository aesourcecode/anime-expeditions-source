local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Maid = require("@packages/Maid")
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local ReplicaClient = require("@game/ReplicatedStorage/Shared/ReplicaClientBindings")
local Assets = ReplicatedStorage:WaitForChild("Assets")
local VisualEffects = Assets:WaitForChild("VisualEffects")
local UnitEffects = VisualEffects:WaitForChild("UnitEffects")
local Utils = require(Shared:WaitForChild("Utils"))

local function createLink(sourceModel: Model, targetModel: Model, maid: Maid.Class, replica: ReplicaClient.Replica)
    if not Utils:CanDisplayUnitEffect(replica) then
        return
    end

    local sourceVisualModel: Model = sourceModel:FindFirstChild("VisualModel") or sourceModel
    local targetVisualModel: Model = targetModel:FindFirstChild("VisualModel") or targetModel

    local asset = UnitEffects.DoffyLink:Clone()
    asset.Parent = sourceVisualModel
    asset.CFrame = sourceVisualModel:GetPivot()
    maid:Add(asset)

    local mainAttachment = asset.Main
    asset.Main.Parent = sourceVisualModel:FindFirstChild("Head") or sourceVisualModel.PrimaryPart
    maid:Add(mainAttachment)

    local targetAttachment = asset.Target
    asset.Target.Parent = targetVisualModel:FindFirstChild("Head") or targetVisualModel.PrimaryPart
    maid:Add(targetAttachment)
end

return function(enemyModel: Model, replica: ReplicaClient.Replica)
    local maid = Maid.new()

    replica:OnSet({ "Attributes", "DoffyEmpowerLink" }, function(sourceId)
        maid:Destroy()
        if not sourceId then
            return
        end

        local sourceModel: Model = Nodes.GET_ENEMY_MODEL:InvokeSelf(sourceId)
        if not sourceModel or not sourceModel.Parent then
            return
        end
        createLink(sourceModel, enemyModel, maid, replica)
    end)

    replica.Maid:Add(maid)
end
