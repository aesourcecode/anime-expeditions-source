local ReplicaClient = require("@game/ReplicatedStorage/Shared/ReplicaClientBindings")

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

        if basePart:IsA("SurfaceAppearance") then
            basePart:Destroy()
        end
    end
end
