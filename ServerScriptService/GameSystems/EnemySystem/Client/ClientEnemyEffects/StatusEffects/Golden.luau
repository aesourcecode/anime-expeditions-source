local Maid = require("@packages/Maid")
local ReplicaClient = require("@game/ReplicatedStorage/Shared/ReplicaClientBindings")

local StatusEffect = {}
local Maids = {}

function StatusEffect.Add(model: Model, replica: ReplicaClient.Replica)
    if not Maids[model] then
        Maids[model] = Maid.new()
    end

    local changedParts = {}

    for _, descendant in model:GetDescendants() do
        if not descendant:IsA("BasePart") then
            continue
        end

        changedParts[descendant] = {
            Color = descendant.Color,
            Material = descendant.Material,
            Reflectance = descendant.Reflectance,
            TextureID = if descendant:IsA("MeshPart") then descendant.TextureID else nil
        }

        descendant.Color = Color3.fromRGB(255, 181, 33)
        descendant.Material = Enum.Material.Metal
        descendant.Reflectance = 0.25

        if descendant:IsA("MeshPart") then
            descendant.TextureID = ""
        end
    end

    Maids[model]:Add(function()
        for part, properties in changedParts do
            if not part or not part.Parent then
                continue
            end

            part.Color = properties.Color
            part.Material = properties.Material
            part.Reflectance = properties.Reflectance

            if part:IsA("MeshPart") and properties.TextureID ~= nil then
                part.TextureID = properties.TextureID
            end
        end
        table.clear(changedParts)
    end)
end

function StatusEffect.Remove(model: Model, replica: ReplicaClient.Replica)
    if Maids[model] then
        Maids[model]:Destroy()
        Maids[model] = nil
    end
end

return StatusEffect
