local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ReplicaClient = require("@game/ReplicatedStorage/Shared/ReplicaClientBindings")

local ExpeditionProject = {}

function ExpeditionProject.Add(model: Model, replica: ReplicaClient.Replica)
    local part = ReplicatedStorage.Assets.VisualEffects.EnemyEffects.ExpeditionProject:Clone()
    part.CanCollide = false
    part.CanQuery = false
    part.CanTouch = false
    part.CastShadow = false
    part.Anchored = false
    part.Size = model.PrimaryPart.Size
    part.CFrame = model.PrimaryPart.CFrame
    part.Parent = model

    local weld = Instance.new("WeldConstraint", part)
    weld.Part0 = model.PrimaryPart
    weld.Part1 = part

    replica.Maid.CommanderVFX = part
end

function ExpeditionProject.Remove(model: Model, replica: ReplicaClient.Replica)
    replica.Maid.CommanderVFX = nil
end

return ExpeditionProject
