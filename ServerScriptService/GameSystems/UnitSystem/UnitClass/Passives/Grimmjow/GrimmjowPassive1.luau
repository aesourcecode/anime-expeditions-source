local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")
local Types = require(ReplicatedStorage.Shared.Types)

local PassiveUtils = require(ServerScriptService.GameSystems.UnitSystem.PassiveUtils)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

--[[
    Every {1} seconds:
    - Unleash Full AoE attack dealing {2}% of this unit's current damage and stagger enemies for {3} seconds
    - For each enemy hit by this attack, this unit gains {4}% Critical Chance (Capacity: {5}%)
]]

return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    local _owner = unit:GetOwner()
    local gameClass: Types.GameClass = unit.GameClass

    local followUpName = "Roar"
    local interval = parameters[1] or 10
    local damageMulti = parameters[2] and parameters[2] / 100 or 0.5
    local staggerDuration = parameters[3] or 2
    local critPerEnemy = parameters[4] or 1
    local critCap = parameters[5] or 20

    local enemiesHit = 0
    local updateThread = nil
    local currentFollowup = nil
    local currentBuff = nil

    local newTimer = unit:GetTimer("GrimmjowPassive1", {
        Interval = interval,
        FillGradient = "Rare",
        Passive = parameters.Passive
    })
    maid:Add(newTimer)

    local function updateBuff()
        local newValue = math.min(critCap, enemiesHit * critPerEnemy)

        if currentBuff and currentBuff:GetValue() < newValue then
            currentBuff:SetValue(newValue)
            return
        end

        if currentBuff and currentBuff:GetValue() >= critCap then
            return
        end

        currentBuff = unit:ApplyBuff(unit, {
            Value = newValue,
            Stat = "CritChance",
            Type = "Add",
            SourceText = "$" .. script.Name
        })
    end

    local function deferUpdate()
        if updateThread then
            return
        end
        updateThread = task.defer(function()
            updateBuff()
            updateThread = nil
        end)
        maid.RoarUpdate = updateThread
    end

    maid:Add(newTimer.Ticked:Connect(function()
        -- Pause timer
        newTimer:Pause()

        local thread = task.defer(function()
            -- Wait for attack to finish
            if unit:IsAttacking() or unit:IsSearchingTarget() then
                unit.AttackStopped:Wait()
            end

            -- Attack params
            local attackParams = {
                Damage = unit:GetDamage() * damageMulti,
                HitboxType = "Full"
            }

            -- Override hitbox type
            local cleanup = unit:SetOverridedStats({
                HitboxType = "Full"
            })

            -- Perform followup
            currentFollowup = PassiveUtils:FollowUp(unit, followUpName, -1, attackParams)
            currentFollowup.Stopped:Once(function()
                cleanup()
                cleanup = nil
                currentFollowup = nil

                if newTimer and next(newTimer) then
                    newTimer:Resume()
                end
            end)
        end)
        maid.RoadAttackThread = thread
    end))

    maid:Add(unit:BeforeDamageDealt(function(damageInfo)
        local enemy = damageInfo.Enemy
        if not PassiveUtils:IsValidEnemy(enemy) then
            return
        end
        if damageInfo.AttackType ~= "FollowUp" then
            return
        end
        if damageInfo.SkillName ~= followUpName then
            return
        end

        unit:ApplyStatusEffect(enemy, "Stagger", {
            Duration = staggerDuration,
            TickDuration = 0.5
        })
    end))

    maid:Add(PassiveUtils:ConnectAttack(unit, "FollowUp", function(damageInfo)
        local enemy = damageInfo.Enemy
        if not PassiveUtils:IsValidEnemy(enemy) then
            return
        end
        if damageInfo.SkillName ~= followUpName then
            return
        end

        enemiesHit += 1
        deferUpdate()
    end))
end
