local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Maid = require("@packages/Maid")
local ReplicaClient = require("@game/ReplicatedStorage/Shared/ReplicaClientBindings")

local Assets = ReplicatedStorage:WaitForChild("Assets")
local VisualEffects = Assets:WaitForChild("VisualEffects")
local UnitEffects = VisualEffects:WaitForChild("UnitEffects")

local Utils = require(Shared:WaitForChild("Utils"))

local function createCage(unitModel, maid, replica)
    if not Utils:CanDisplayEnemyEffect(replica) then
        return
    end

    local visualModel = unitModel:FindFirstChild("VisualModel") or unitModel
    local visualModelSize = visualModel:GetExtentsSize()

    local part = UnitEffects.Caged:Clone()
    part.CFrame = visualModel.PrimaryPart.CFrame * CFrame.new(0, -visualModelSize.Y / 2, 0)
    part.Parent = game.Workspace.CurrentCamera
    part.Anchored = false

    local weld = Instance.new("Weld")
    weld.Parent = part
    weld.Part0 = visualModel.PrimaryPart
    weld.Part1 = part
    weld.C0 = CFrame.new(0, -1.5, 0)

    maid:Add(part)
end

return function(unitModel: Model, replica: ReplicaClient.Replica)
    local replicaData = replica.Data
    local maid = Maid.new()
    replica.Maid:Add(maid)

    if replicaData.Attributes.Caged then
        createCage(unitModel, maid, replica)
    end

    replica:OnSet({ "Attributes", "Caged" }, function(newValue)
        if not newValue then
            maid:Destroy()
            return
        end

        createCage(unitModel, maid, replica)
    end)
end
