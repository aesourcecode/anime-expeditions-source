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
        if args[1] ~= "ElementalGale" then
            return
        end

        local cf1, cf2 = args[2], args[3]
        if not cf1 or not cf2 then
            return
        end

        if not expeditionAssets then
            expeditionAssets = ProvidedAssets:FindFirstChild("Expeditions")
        end
        local vfx = expeditionAssets and expeditionAssets.UnitEffects.ElementalGale
        if not vfx then
            return
        end

        local pushDir = (cf2.Position - cf1.Position).Unit
        local vfxPos = cf2.Position:Lerp(cf1.Position, 0.2) -- shift slightly toward payload
        local vfxCF = CFrame.lookAt(vfxPos, vfxPos + pushDir)
        Utils:CastVFX(vfx, vfxCF)
    end)
end
