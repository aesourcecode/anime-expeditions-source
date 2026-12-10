local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")
local Types = require(ReplicatedStorage.Shared.Types)

local PassiveUtils = require(ServerScriptService.GameSystems.UnitSystem.PassiveUtils)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

--[[
Every {1} seconds:
- Strongest enemy in range will $Freeze Enemies are either $Frozen for {2} hits, or {3}
  seconds
]]

return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    local _owner = unit:GetOwner()
    local gameClass: Types.GameClass = unit.GameClass

    local interval = parameters[1] or 5
    local hitsToBreak = parameters[2] or 3
    local freezeDuration = parameters[3] or 5

    local hitCount = {}
    local activeFreezes = {}

    local newTimer = unit:GetTimer(script.Name, {
        Interval = interval,
        FillGradient = "Rare",
        Passive = parameters.Passive
    })
    maid:Add(newTimer)

    maid:Add(newTimer.Ticked:Connect(function()
        local enemies = PassiveUtils:GetEnemiesInRange(unit, {})
        if #enemies == 0 then
            newTimer:AddProgress(interval - 1)
            return
        end

        PassiveUtils:SortEnemyArrayByHealthShield(unit, enemies, true)

        local enemy = nil
        for _, target in enemies do
            if not PassiveUtils:IsValidEnemy(target) then
                continue
            end
            if activeFreezes[target] then
                continue
            end
            if target:HasStatusEffect("Freeze") then
                continue
            end

            enemy = target
            break
        end
        if not enemy then
            return
        end

        local statusEffect = unit:ApplyStatusEffect(enemy, "Freeze", { Duration = freezeDuration })
        if not statusEffect then
            return
        end
        maid:Add(statusEffect)

        hitCount[enemy] = 0
        activeFreezes[enemy] = true

        statusEffect.Maid:Add(function()
            local diedFrozen = not PassiveUtils:IsEnemyAlive(enemy)

            task.defer(function()
                activeFreezes[enemy] = nil
                hitCount[enemy] = nil
            end)

            if not next(unit) or not unit:IsActive() then
                return
            end
            unit:GetSignal("WaterMagicianFreezeEnded"):Fire(enemy, diedFrozen)
        end)

        statusEffect.Maid:Add(enemy.Damaged:Connect(function(damageInfo)
            if damageInfo.AttackType ~= "Default" then
                return
            end
            hitCount[enemy] += 1

            if hitCount[enemy] >= hitsToBreak then
                statusEffect:Destroy()
            end
        end))
    end))
end
