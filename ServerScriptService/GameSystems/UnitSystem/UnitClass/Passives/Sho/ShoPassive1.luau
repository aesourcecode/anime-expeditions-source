local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Information = require(ReplicatedStorage.Shared.Information)
local Maid = require("@packages/Maid")

local PassiveUtils = require(ServerScriptService.GameSystems.UnitSystem.PassiveUtils)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

--[[
Every {1} seconds:

- $TimeStop all enemies in range for {2} seconds

During $TimeStop:

- This unit applies $Fire on attack
- $Fire deals {3}% increased damage per tick (Capacity: {4}%)

All currently applied $DoT:

- Have their durations paused until $TimeStop ends
- Enemies can be afflicted by additional $DoT during this
]]

return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    local parameters = parameters or {}
    local interval = parameters[1] or 10
    local timeStopDuration = parameters[2] or 2
    local burnDamageIncrease = parameters[3] and parameters[3] / 100 or 0.1
    local burnDamageCapacity = parameters[4] and parameters[4] / 100 or 1
    local activeTimeStops = {}
    unit.ShoTimeStopBaseDuration = timeStopDuration

    local function isDamageDot(statusEffect): boolean
        if not statusEffect or not next(statusEffect) then
            return false
        end
        if not Information.StatusEffects:HasTag(statusEffect.EffectName, "Damage") then
            return false
        end

        local effectInfo = Information.StatusEffects.Effects[statusEffect.EffectName]
        local scaling = statusEffect.Scaling or effectInfo and effectInfo.Scaling or 0
        local ticks = statusEffect.Ticks or effectInfo and effectInfo.Ticks or 0
        return scaling > 0 and ticks > 0
    end

    local function holdDots(enemy, timeStopEffect)
        local heldDots = {}

        local function holdDot(statusEffect)
            if heldDots[statusEffect] then
                return
            end
            if statusEffect == timeStopEffect then
                return
            end
            if not isDamageDot(statusEffect) then
                return
            end

            heldDots[statusEffect] = true
            statusEffect:Pause()
            timeStopEffect.Maid:Add(function()
                if not statusEffect or not next(statusEffect) then
                    return
                end

                statusEffect:Resume()
            end)
        end

        for _, statusEffect in enemy.StatusEffects do
            holdDot(statusEffect)
        end

        timeStopEffect.Maid:Add(enemy.StatusEffectAdded:Connect(function(effectName)
            if not PassiveUtils:IsValidEnemy(enemy) then
                return
            end

            for _, statusEffect in enemy.StatusEffects do
                if statusEffect.EffectName ~= effectName then
                    continue
                end

                holdDot(statusEffect)
            end
        end))

        timeStopEffect.Maid:Add(function()
            table.clear(heldDots)
        end)
    end

    local function hasActiveTimeStop(): boolean
        return next(activeTimeStops) ~= nil
    end

    local function isEnemyTimeStopped(enemy): boolean
        for statusEffect in activeTimeStops do
            if not statusEffect or not next(statusEffect) then
                continue
            end
            if statusEffect.Target ~= enemy then
                continue
            end

            return true
        end
        return false
    end

    local newTimer = unit:GetTimer(script.Name, {
        Interval = interval,
        FillGradient = "Cyan",
        Passive = parameters.Passive
    })
    maid:Add(newTimer)

    maid:Add(newTimer.Ticked:Connect(function()
        unit:GetSignal("ShoTimeStopStarted"):Fire()

        for _, enemy in PassiveUtils:GetEnemiesInRange(unit) do
            if not PassiveUtils:IsValidEnemy(enemy) then
                continue
            end

            local timeStopEffect = unit:ApplyStatusEffect(enemy, "TimeStop", {
                Duration = timeStopDuration,
                IgnoreCooldown = true
            })
            if not timeStopEffect then
                continue
            end

            activeTimeStops[timeStopEffect] = true
            timeStopEffect.Maid:Add(function()
                activeTimeStops[timeStopEffect] = nil
            end)

            holdDots(enemy, timeStopEffect)
        end
    end))

    maid:Add(PassiveUtils:ConnectAttack(unit, "Default", function(damageInfo)
        if not hasActiveTimeStop() then
            return
        end

        local enemy = damageInfo.Enemy
        if not PassiveUtils:IsValidEnemy(enemy) then
            return
        end
        if not isEnemyTimeStopped(enemy) then
            return
        end

        unit:ApplyStatusEffect(enemy, "Fire", {
            ShoPassive1Burn = true
        })
    end))

    maid:Add(unit.StatusEffectApplied:Connect(function(enemy, statusEffect, params)
        if not params.ShoPassive1Burn then
            return
        end
        if statusEffect.EffectName ~= "Fire" then
            return
        end

        local currentIncrease = 0
        local attackId = statusEffect.AttackId

        statusEffect.Maid:Add(enemy:BeforeDamageTaken(function(damageInfo)
            if damageInfo.DamageType ~= "Fire" then
                return
            end
            if damageInfo.Unit ~= unit then
                return
            end
            if damageInfo.AttackId ~= attackId then
                return
            end
            if not damageInfo.Damage or damageInfo.Damage <= 0 then
                return
            end

            currentIncrease = math.min(currentIncrease + burnDamageIncrease, burnDamageCapacity)
            damageInfo.Damage += damageInfo.Damage * currentIncrease
        end))
    end))

    maid:Add(function()
        if unit and next(unit) and unit.ShoTimeStopBaseDuration == timeStopDuration then
            unit.ShoTimeStopBaseDuration = nil
        end

        table.clear(activeTimeStops)
    end)
end
