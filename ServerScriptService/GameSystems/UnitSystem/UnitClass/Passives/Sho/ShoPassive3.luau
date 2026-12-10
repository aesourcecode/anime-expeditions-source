local HttpService = game:GetService("HttpService")
local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")

local PassiveUtils = require(ServerScriptService.GameSystems.UnitSystem.PassiveUtils)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

--[[
For every enemy killed during $TimeStop:

- Increase $TimeStop duration by {1} second
- Gain a stack of $FlameFeather (Capacity: {2})

On next $TimeStop activation:

- Consume all $FlameFeather stacks

For each stack consumed, this unit's next attack:

- Apply an instance of $Fire per consumed stack
]]

return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    local parameters = parameters or {}
    local timeStopIncrease = parameters[1] or 1
    local featherCapacity = parameters[2] or 10
    local gameClass = unit.GameClass
    local activeTimeStops = {}
    local activeTimeStopCount = 0
    local pendingBurnStacks = 0
    local burnAttackCount = 0
    local burnStacksForAttack = 0
    local killedEnemies = {}

    if not gameClass then
        return
    end

    local featherCounter = unit:GetCounter("FlameFeather", {
        DisplayName = "Flame Feathers",
        MaxValue = featherCapacity,
        FillGradient = "Red",
        Passive = parameters.Passive
    })
    maid:Add(featherCounter)

    local function consumeFeathers()
        local featherStacks = featherCounter:GetValue()
        if featherStacks <= 0 then
            return
        end

        pendingBurnStacks += featherStacks
        featherCounter:Empty()
    end

    local function trackTimeStop(statusEffect)
        if activeTimeStops[statusEffect] then
            return
        end

        activeTimeStops[statusEffect] = true
        activeTimeStopCount += 1

        local function cleanupTimeStop()
            if not activeTimeStops[statusEffect] then
                return
            end

            activeTimeStops[statusEffect] = nil
            activeTimeStopCount = math.max(activeTimeStopCount - 1, 0)
            if activeTimeStopCount <= 0 then
                table.clear(killedEnemies)
            end
        end

        statusEffect.Maid:Add(cleanupTimeStop)

        local enemy = statusEffect.Target
        if enemy and next(enemy) then
            statusEffect.Maid:Add(enemy.Destroyed:Once(cleanupTimeStop))
        end
    end

    maid:Add(unit:GetSignal("ShoTimeStopStarted"):Connect(consumeFeathers))

    maid:Add(unit.StatusEffectApplied:Connect(function(_enemy, statusEffect)
        if statusEffect.EffectName ~= "TimeStop" then
            return
        end

        trackTimeStop(statusEffect)
    end))

    maid:Add(gameClass.EnemyKilled:Connect(function(_player, enemy)
        if activeTimeStopCount <= 0 then
            return
        end
        if killedEnemies[enemy] then
            return
        end

        local enemyWasTimeStopped = false
        for statusEffect in activeTimeStops do
            if not statusEffect or not next(statusEffect) then
                continue
            end
            if statusEffect.Target ~= enemy then
                continue
            end

            enemyWasTimeStopped = true
            break
        end
        if not enemyWasTimeStopped then
            return
        end

        killedEnemies[enemy] = true
        featherCounter:Add(1)

        for statusEffect in activeTimeStops do
            if not statusEffect or not next(statusEffect) then
                continue
            end

            local baseDuration = unit.ShoTimeStopBaseDuration or statusEffect.Duration
            local maxDuration = baseDuration + featherCapacity * timeStopIncrease
            statusEffect.Duration = math.min(statusEffect.Duration + timeStopIncrease, maxDuration)
        end
    end))

    maid:Add(PassiveUtils:ConnectAttack(unit, "Default", function(damageInfo, attackCount)
        if burnAttackCount ~= attackCount then
            burnAttackCount = attackCount
            burnStacksForAttack = pendingBurnStacks
            pendingBurnStacks = 0
        end

        if burnStacksForAttack <= 0 then
            return
        end

        local enemy = damageInfo.Enemy
        if not PassiveUtils:IsValidEnemy(enemy) then
            return
        end

        for _ = 1, burnStacksForAttack do
            unit:ApplyStatusEffect(enemy, "Fire", {
                IgnoreCooldown = true,
                CooldownId = HttpService:GenerateGUID(false)
            })
        end
    end))

    maid:Add(function()
        table.clear(activeTimeStops)
        table.clear(killedEnemies)
    end)
end
