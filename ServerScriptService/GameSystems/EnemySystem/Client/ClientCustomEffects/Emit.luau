local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ReplicaClient = require("@game/ReplicatedStorage/Shared/ReplicaClientBindings")
local Assets = ReplicatedStorage:WaitForChild("Assets")

local VisualEffects = Assets:WaitForChild("VisualEffects")
local ProvidedAssets = Assets:WaitForChild("ProvidedAssets")
local Utils = require(Shared:WaitForChild("Utils"))

return function(enemyModel: Model, replica: ReplicaClient.Replica, params: {})
    local thread = task.defer(function()
        local vfxName = params.VFX
        local emitCFrame = enemyModel:GetPivot()

        local vfx = VisualEffects:FindFirstChild(vfxName, true) or ProvidedAssets:FindFirstChild(vfxName, true)
        local splitVFX = Utils:CastVFX(vfx, emitCFrame)
        replica.Maid:Add(splitVFX)
    end)

    replica.Maid:Add(function()
        pcall(task.cancel, thread)
        thread = nil
    end)
end
