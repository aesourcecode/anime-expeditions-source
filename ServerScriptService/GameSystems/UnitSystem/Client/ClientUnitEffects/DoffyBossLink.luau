local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Maid = require("@packages/Maid")
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local ReplicaClient = require("@game/ReplicatedStorage/Shared/ReplicaClientBindings")

local Assets = ReplicatedStorage:WaitForChild("Assets")
local VisualEffects = Assets:WaitForChild("VisualEffects")
local UnitEffects = VisualEffects:WaitForChild("UnitEffects")

local Utils = require(Shared:WaitForChild("Utils"))

local function createLink(doffyModel: Model, unitModel: Model, maid: Maid.Class, replica: ReplicaClient.Replica)
    if not Utils:CanDisplayUnitEffect(replica) then
        return
    end

    local doffyVisualModel: Model = doffyModel:FindFirstChild("VisualModel") or doffyModel
    local unitVisualModel: Model = unitModel:FindFirstChild("VisualModel") or unitModel

    local asset = UnitEffects.DoffyLink:Clone()
    asset.Parent = doffyVisualModel
    asset.CFrame = doffyVisualModel:GetPivot()
    maid:Add(asset)

    local mainAttachment = asset.Main
    asset.Main.Parent = doffyVisualModel:FindFirstChild("Head") or doffyVisualModel.PrimaryPart
    maid:Add(mainAttachment)

    local targetAttachment = asset.Target
    asset.Target.Parent = unitVisualModel:FindFirstChild("Head") or unitVisualModel.PrimaryPart
    maid:Add(targetAttachment)
end

return function(unitModel: Model, replica: ReplicaClient.Replica)
    local replicaData = replica.Data
    local maid = Maid.new()

    replica:OnSet({ "Attributes", "DoffyBossString" }, function(sourceId)
        maid:Destroy()
        if not sourceId then
            return
        end

        local sourceModel: Model = Nodes.GET_ENEMY_MODEL:InvokeSelf(sourceId)
        if not sourceModel or not sourceModel.Parent then
            return
        end
        createLink(sourceModel, unitModel, maid, replica)
    end)

    replica.Maid:Add(maid)
end
