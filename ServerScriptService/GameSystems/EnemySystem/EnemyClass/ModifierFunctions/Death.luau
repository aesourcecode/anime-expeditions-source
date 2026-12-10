local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local Shared = ReplicatedStorage:WaitForChild("Shared")

local GeneralUtils = require(Shared:WaitForChild("Utils"))
local Information = require(Shared:WaitForChild("Information"))
local MaidClass = require("@packages/Maid")
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local TagInfo = Information.EnemyModifiers.List.Death

local ModifierClass = require(ServerScriptService.GameSystems.EnemySystem.ModifierClass)

local INTERVAL = 5
local MAX_RANGE = TagInfo.BuffRange
local SPEED_MULTI = TagInfo.SpeedBuff

-- [enemyId] = { cleanup }. Shared across all Death enemies so one Slow clears every stack
-- at once.
local BUFF_CLEANUPS = {}

-- Every 5s, grants nearby enemies a stacking, permanent speed boost. A slowing status
-- effect resets the stacks.
return function(enemy: {}, maid: MaidClass.Class, modifier: ModifierClass.Class)
    local gameId = enemy:GetGameID()
    local mapId = enemy:GetMapID()

    local function hookSlowListener(otherEnemy)
        if not otherEnemy or not next(otherEnemy) then
            return
        end
        if not otherEnemy.Alive or otherEnemy.Maid.DeathSlowListener then
            return
        end

        local enemyId = otherEnemy:GetId()
        otherEnemy.Maid.DeathSlowListener = otherEnemy.StatusEffectAdded:Connect(function(effectName)
            local effectInfo = Information.StatusEffects.Effects[effectName]
            if not effectInfo or not effectInfo.SpeedScaling then
                return
            end

            -- Remove only the buffs this modifier family applied
            local cleanups = BUFF_CLEANUPS[enemyId]
            if cleanups then
                for _, cleanup in cleanups do
                    cleanup()
                end
            end

            BUFF_CLEANUPS[enemyId] = nil
            otherEnemy.Maid.DeathSlowListener = nil
        end)

        -- Per-target key (was one overwritten slot): drop the registry entry when this
        -- Death enemy goes away. The speed buffs themselves are permanent by design.
        maid[`DeathCleanup_{enemyId}`] = function()
            BUFF_CLEANUPS[enemyId] = nil
        end
    end

    modifier:OnInterval(INTERVAL, function()
        local enemyCFrame = enemy:GetCFrame() or CFrame.identity

        for _, otherEnemy in Nodes.GET_ALL_ENEMIES:InvokeSelf(gameId, mapId) do
            if not enemy or not next(enemy) or not enemy.Alive then
                break
            end
            if not otherEnemy or not next(otherEnemy) then
                continue
            end
            if otherEnemy:GetId() == enemy:GetId() then
                continue
            end

            local otherEnemyCFrame = otherEnemy:GetCFrame() or CFrame.identity
            if GeneralUtils:GetMagnitude(enemyCFrame, otherEnemyCFrame, true) > MAX_RANGE then
                continue
            end

            local enemyId = otherEnemy:GetId()
            local cleanup = otherEnemy:AddDebuff("Speed", -(SPEED_MULTI / 100))

            BUFF_CLEANUPS[enemyId] = BUFF_CLEANUPS[enemyId] or {}
            table.insert(BUFF_CLEANUPS[enemyId], cleanup)
            hookSlowListener(otherEnemy)
        end
    end)
end
