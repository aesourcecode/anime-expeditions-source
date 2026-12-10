local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Maid = require("@packages/Maid")
local ReplicaClient = require("@game/ReplicatedStorage/Shared/ReplicaClientBindings")

local Assets = ReplicatedStorage:WaitForChild("Assets")
local VisualEffects = Assets:WaitForChild("VisualEffects")
local UnitEffects = VisualEffects:WaitForChild("UnitEffects")

local Utils = require(Shared:WaitForChild("Utils"))

local function createShield(unitModel, maid, replica)
    if not Utils:CanDisplayUnitEffect(replica) then
        return
    end

    local visualModel = unitModel:FindFirstChild("VisualModel") or unitModel
    local part = UnitEffects.NoelleShield:Clone()
    part.Parent = game.Workspace.CurrentCamera

    local weld = Instance.new("Weld")
    weld.Parent = part
    weld.Part0 = visualModel.PrimaryPart
    weld.Part1 = part

    maid:Add(part)
end

return function(unitModel: Model, replica: ReplicaClient.Replica)
    local replicaData = replica.Data
    local maid = Maid.new()
    replica.Maid:Add(maid)

    if replicaData.Attributes.NoelleShield then
        createShield(unitModel, maid, replica)
    end

    replica:OnSet({ "Attributes", "NoelleShield" }, function(newValue)
        if not newValue then
            maid:Destroy()
            return
        end

        createShield(unitModel, maid, replica)
    end)
end
