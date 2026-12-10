local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ReplicaClient = require("@game/ReplicatedStorage/Shared/ReplicaClientBindings")

local Assets = ReplicatedStorage:WaitForChild("Assets")
local ProvidedAssets = Assets:WaitForChild("ProvidedAssets")

local ReplicaUtils = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("ReplicaUtils"))

return function(replica: ReplicaClient.Replica)
    local expeditionAssets = ProvidedAssets:WaitForChild("Expeditions", 5)
    local currentWhirlpool: Instance? = nil

    if not ReplicaUtils:IsValidReplica(replica) then
        return
    end

    replica.OnClientEvent:Connect(function(...)
        local args = { ... }
        if args[1] ~= "ElementalHydro" then
            return
        end

        if currentWhirlpool then
            currentWhirlpool:Destroy()
            currentWhirlpool = nil
        end

        local cf = args[2]
        if not cf then
            return
        end

        if not expeditionAssets then
            expeditionAssets = ProvidedAssets:FindFirstChild("Expeditions")
        end
        local vfx = expeditionAssets and expeditionAssets.UnitEffects.ElementalHydro
        if not vfx then
            return
        end

        local asset = vfx:Clone()
        asset.CFrame = cf
        asset.Parent = workspace.CurrentCamera
        currentWhirlpool = asset
    end)
end
