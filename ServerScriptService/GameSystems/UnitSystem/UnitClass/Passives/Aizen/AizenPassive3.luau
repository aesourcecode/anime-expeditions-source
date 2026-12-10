local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local GeneralUtils = require(ReplicatedStorage.Shared.Utils)
local Maid = require("@packages/Maid")
local Types = require(ReplicatedStorage.Shared.Types)

local EnemyClass = require(ServerScriptService.GameSystems.EnemySystem.EnemyClass)
local ModifierClass = require(ServerScriptService.GameSystems.EnemySystem.ModifierClass)
local PassiveUtils = require(ServerScriptService.GameSystems.UnitSystem.PassiveUtils)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

--[[

If an enemy activates a modifier within this unit’s range:
- The modifier’s effect is immediately cancelled
- That modifier can’t be reactivated again so long as the enemy remains within this unit’s
  range
- That enemy cannot have its modifier disabled again by this passive after it exits the
  range of the placement that disabled it

]]

-- Shared by every Aizen so they can see each other's claims. Value = owner unit ID
-- (string), so a sold Aizen's claim stays valid and holds no reference to a cleared
-- table.
local MARK_KEY = script.Name

return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    local gameClass: Types.GameClass = unit.GameClass
    local unitId: string = unit.ID

    local function isInRange(enemy: EnemyClass.Class): boolean
        local enemyCFrame = enemy:GetCFrame()
        local unitCFrame = unit:GetCFrame()
        if not enemyCFrame or not unitCFrame then
            return false
        end

        -- Horizontal distance, matching how zones and targeting measure range.
        return GeneralUtils:GetMagnitude(enemyCFrame, unitCFrame, true) <= (unit:GetStat("Range") or 0)
    end

    local function gate(enemyMaid: Maid.Class, modifier: ModifierClass.Class): ()
        enemyMaid:Add(modifier:BeforeActivation(function(activationData: ModifierClass.ActivationData)
            if activationData.Canceled then
                return
            end
            if not PassiveUtils:IsValidUnit(unit) then
                return
            end
            -- Intact, not Alive: death activations (OnDeath) fire after Alive = false but
            -- before Destroy.
            local enemy = activationData.Enemy
            if not enemy or not next(enemy) then
                return
            end

            -- Claimed by a different (possibly sold) Aizen: never block it.
            local ownerId = modifier:GetMark(MARK_KEY)
            if ownerId and ownerId ~= unitId then
                return
            end

            if not isInRange(enemy) then
                return
            end

            -- First catch: claim it. Nothing releases this; only ModifierClass.Destroy
            -- clears marks.
            if not ownerId then
                modifier:SetMark(MARK_KEY, unitId)
            end

            activationData.Canceled = true
            activationData.CancelReason = script.Name
        end))
    end

    local function trackEnemy(enemy: EnemyClass.Class): ()
        if not PassiveUtils:IsValidEnemy(enemy) then
            return
        end
        if maid[enemy] then
            return
        end

        -- Per-enemy maid: dropped when the enemy dies so hook removers don't pile up.
        local enemyMaid = Maid.new()
        maid[enemy] = enemyMaid

        for _, modifier in enemy.Modifiers do
            gate(enemyMaid, modifier)
        end

        -- Modifiers added later (Commander's Soldier, boss phases, ...). Fires with the
        -- instance.
        enemyMaid:Add(enemy.ModifierHooked:Connect(function(modifier: ModifierClass.Class)
            gate(enemyMaid, modifier)
        end))

        enemyMaid:Add(enemy.Destroyed:Once(function()
            maid[enemy] = nil
        end))
    end

    for _, enemy in gameClass.Enemies do
        trackEnemy(enemy)
    end

    maid:Add(gameClass.EnemyAdded:Connect(trackEnemy))
end
