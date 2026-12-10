local DestroyQueue = require(script.DestroyQueue)
local ReplicaClient = require("@game/ReplicatedStorage/Shared/ReplicaClientBindings")

local DEAD_VFX_CD = 1 / 10
local LAST_VFX_TIME = tick() + DEAD_VFX_CD

-- Cap on concurrently playing death sequences. Each one keeps an animated, tweening
-- corpse alive for ~3 seconds; during mass kills (nukes, wave clears) hundreds of them
-- stacked into the same frames and tanked the frame rate. The cap is generous enough that
-- normal gameplay never reaches it - only burst kills beyond the cap skip the cinematic.
-- All corpse Destroy() calls (instant path and the end of animated sequences) go through
-- the shared budgeted DestroyQueue so teardown never clusters into one frame.
local MAX_CONCURRENT_DEATH_EFFECTS = 50
local activeDeathEffects = 0

return function(enemyModel: Model, replica: ReplicaClient.Replica, params: {})
    replica.Maid:Add(function()
        if not enemyModel or not enemyModel.Parent then
            return
        end
        local deadEffect = replica.Data.DeadEffect or "Default"
        local effectModule = script:FindFirstChild(deadEffect)

        if not effectModule then
            effectModule = script.Default
            warn(`Dead effect {deadEffect} not found!`)
        end

        if activeDeathEffects >= MAX_CONCURRENT_DEATH_EFFECTS then
            DestroyQueue.Queue(enemyModel)
            return
        end

        effectModule = require(effectModule)

        activeDeathEffects += 1
        local success, result = pcall(effectModule, enemyModel, replica, {
            LastVfxTime = LAST_VFX_TIME,
            VfxCD = DEAD_VFX_CD,
            sSummon = params.IsSummon
        })
        activeDeathEffects -= 1

        if not success then
            warn(result)
            if enemyModel and enemyModel.Parent then
                DestroyQueue.Queue(enemyModel)
            end
        end
    end)
end
