local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ReplicaClient = require("@game/ReplicatedStorage/Shared/ReplicaClientBindings")

local Assets = ReplicatedStorage:WaitForChild("Assets")
local ProvidedAssets = Assets:WaitForChild("ProvidedAssets")

local ReplicaUtils = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("ReplicaUtils"))
local Utils = require(Shared:WaitForChild("Utils"))

return function(replica: ReplicaClient.Replica)
    local expeditionAssets = ProvidedAssets:WaitForChild("Expeditions", 5)

    if not ReplicaUtils:IsValidReplica(replica) then
        return
    end

    replica.OnClientEvent:Connect(function(...)
        local args = { ... }
        if args[1] ~= "ElementalFlame" then
            return
        end

        local cf = args[2]
        if not cf then
            return
        end

        if not expeditionAssets then
            expeditionAssets = ProvidedAssets:FindFirstChild("Expeditions")
        end
        local vfx = expeditionAssets and expeditionAssets.UnitEffects.ElementalFlame
        if not vfx then
            return
        end

        Utils:CastVFX(vfx, cf)
    end)
end
