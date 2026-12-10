local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ReplicaClient = require("@game/ReplicatedStorage/Shared/ReplicaClientBindings")

local Assets = ReplicatedStorage:WaitForChild("Assets")
local VisualEffects = Assets:WaitForChild("VisualEffects")
local UnitVFX = VisualEffects:WaitForChild("UnitEffects")

return function(unitModel: Model, replica: ReplicaClient.Replica)
    for _, basePart: BasePart in unitModel:GetDescendants() do
        if basePart:IsA("BasePart") then
            basePart.Transparency = math.max(basePart.Transparency, 0.75)
            basePart.Material = Enum.Material.SmoothPlastic
            basePart.Color = Color3.new()
        end

        if basePart:IsA("MeshPart") then
            basePart.TextureID = ""
        end

        if basePart:IsA("Beam") or basePart:IsA("ParticleEmitter") then
            basePart:Destroy()
        end

        if basePart:IsA("SurfaceAppearance") then
            basePart:Destroy()
        end
    end

    local vfx = UnitVFX.Aura:Clone()
    vfx.Parent = unitModel
    vfx:PivotTo(unitModel:GetPivot())

    local weld = Instance.new("WeldConstraint", vfx)
    weld.Part0 = unitModel.PrimaryPart
    weld.Part1 = vfx.PrimaryPart
end
