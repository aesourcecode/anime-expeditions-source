local Maid = require("@packages/Maid")
local ReplicaClient = require("@game/ReplicatedStorage/Shared/ReplicaClientBindings")

local StatusEffect = {}
local Maids = {}

function StatusEffect.Add(model: Model, replica: ReplicaClient.Replica)
    if not Maids[model] then
        Maids[model] = Maid.new()
    end

    local changedObjects = {}
    for _, descendant in model:GetDescendants() do
        if not descendant:IsA("BasePart") and not descendant:IsA("Decal") and not descendant:IsA("Texture") then
            continue
        end

        changedObjects[descendant] = descendant.Transparency
        descendant.Transparency = math.max(descendant.Transparency, 0.75)
    end

    Maids[model]:Add(function()
        for object, transparency in changedObjects do
            if object and object.Parent then
                object.Transparency = transparency
            end
        end
        table.clear(changedObjects)
    end)
end

function StatusEffect.Remove(model: Model, replica: ReplicaClient.Replica)
    if Maids[model] then
        Maids[model]:Destroy()
        Maids[model] = nil
    end
end

return StatusEffect
