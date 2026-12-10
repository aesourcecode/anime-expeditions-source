local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Maid = require("@packages/Maid")
local ReplicaClient = require("@game/ReplicatedStorage/Shared/ReplicaClientBindings")

local Assets = ReplicatedStorage:WaitForChild("Assets")
local VisualEffects = Assets:WaitForChild("VisualEffects")
local UnitEffects = VisualEffects:WaitForChild("UnitEffects")

local function createZone(unitModel: Model, zoneSize: number, maid: Maid.Class)
    local zoneModel = UnitEffects.ZerefZone:Clone()
    zoneModel.Parent = game.Workspace.CurrentCamera

    local pivot = unitModel:GetPivot() * CFrame.new(0, -1.2, 0)
    zoneModel:PivotTo(pivot)

    local weld = Instance.new("WeldConstraint")
    weld.Parent = zoneModel
    weld.Part1 = zoneModel.PrimaryPart
    weld.Part0 = unitModel.PrimaryPart
    maid:Add(zoneModel)

    local baseGroundSize = 16.7
    local scale = (zoneSize * 2) / baseGroundSize
    zoneModel:ScaleTo(scale)

    -- zoneModel.Ground.Size = Vector3.new(zoneModel.Ground.Size.X * scale,
    -- zoneModel.Ground.Size.Y, zoneModel.Ground.Size.Z * scale) zoneModel.Main.Size =
    -- Vector3.one * zoneSize
end

return function(unitModel: Model, replica: ReplicaClient.Replica)
    local replicaData = replica.Data
    local maid = Maid.new()

    replica:OnSet({ "Attributes", "ZerefZone" }, function(zoneSize: number?)
        maid:Destroy()

        if not zoneSize then
            return
        end
        createZone(unitModel, zoneSize, maid)
    end)

    replica.Maid:Add(maid)
end
