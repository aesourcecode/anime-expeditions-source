local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")

local PassiveUtils = require(ServerScriptService.GameSystems.UnitSystem.PassiveUtils)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)
local ZoneClass = require(ServerScriptService.GameSystems.ZoneSystem.ZoneClass)

--[[
Every {1} seconds:

- This unit's next attack applies a $DemonHead radius on an enemy for {2} seconds

Enemies inside $DemonHead's radius:

- Take {3}% increased damage from this unit

$DemonHead:

- When this unit attacks an enemy inside its radius, apply 1 instance of $EnhancedBurn
- $EnhancedBurn deals {4}% damage in {5} ticks over {6} seconds
- Stores all $EnhancedBurn damage dealt while active
]]

return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    local parameters = parameters or {}
    local interval = parameters[1] or 1
    local demonHeadDuration = parameters[2] or 5
    local damageIncrease = parameters[3] and parameters[3] / 100 or 0.1
    local burnDamage = parameters[4] and parameters[4] / 100 or 0.1
    local burnTicks = parameters[5] or 1
    local burnDuration = parameters[6] or 1
    local gameClass = unit.GameClass

    local attackReady = false
    local activeZone = nil
    local activeDemonHead = nil

    unit.DemonHeadEnemies = unit.DemonHeadEnemies or {}
    unit.DemonHeadStoredDamage = 0

    local function setStoredDamage(demonHead)
        if activeDemonHead ~= demonHead then
            return
        end
        if not unit or not next(unit) then
            return
        end

        unit.DemonHeadStoredDamage = demonHead.StoredDamage
    end

    local function addStoredDamage(statusEffect, demonHead)
        if not demonHead then
            return
        end

        demonHead.StoredDamage += statusEffect:GetTickDamage() * (statusEffect.Ticks or 0)
        setStoredDamage(demonHead)
    end

    local function createDemonHead(targetEnemy)
        if not PassiveUtils:IsValidEnemy(targetEnemy) then
            return
        end

        local demonHeadStatus = unit:ApplyStatusEffect(targetEnemy, "DemonHead", {
            Duration = demonHeadDuration,
            IgnoreCooldown = true
        })
        if not demonHeadStatus then
            return
        end

        local demonHeadMaid = Maid.new()
        local damageConnections = {}
        maid.DemonHead = demonHeadMaid
        table.clear(unit.DemonHeadEnemies)
        unit:GetSignal("DemonHeadChanged"):Fire()

        local zone = ZoneClass.New({
            Owner = unit,
            Name = "DemonHead",
            CFrame = targetEnemy:GetCFrame(),
            Size = 5,
            Color = Color3.fromRGB(226, 70, 38)
        })
        zone:ConnectTargets(gameClass)
        demonHeadMaid:Add(zone)
        activeZone = zone
        activeDemonHead = {
            Target = targetEnemy,
            StatusEffect = demonHeadStatus,
            StoredDamage = 0,
            Zone = zone
        }
        unit.DemonHeadStoredDamage = 0

        demonHeadMaid:Add(PassiveUtils:RunInterval(unit, 0.1, function()
            if not PassiveUtils:IsValidEnemy(targetEnemy) then
                return
            end

            zone:SetProperty("CFrame", targetEnemy:GetCFrame())
        end, unit.MatchTimeManager))

        local function removeDamageIncrease(enemy)
            local cleanup = damageConnections[enemy]
            if not cleanup then
                return
            end

            cleanup()
            damageConnections[enemy] = nil
            unit.DemonHeadEnemies[enemy] = nil
            unit:GetSignal("DemonHeadChanged"):Fire()
        end

        local function applyDamageIncrease(enemy)
            if damageConnections[enemy] then
                return
            end
            if not PassiveUtils:IsValidEnemy(enemy) then
                return
            end

            unit.DemonHeadEnemies[enemy] = true
            unit:GetSignal("DemonHeadChanged"):Fire()

            damageConnections[enemy] = enemy:BeforeDamageTaken(function(damageInfo)
                if damageInfo.Unit ~= unit then
                    return
                end
                if not damageInfo.Damage or damageInfo.Damage <= 0 then
                    return
                end

                damageInfo.Damage += damageInfo.Damage * damageIncrease
            end)
        end

        demonHeadMaid:Add(zone.Entered:Connect(applyDamageIncrease))
        demonHeadMaid:Add(zone.Exited:Connect(removeDamageIncrease))

        for _, enemy in gameClass.Enemies do
            if not zone:IsInRange(enemy) then
                continue
            end
            applyDamageIncrease(enemy)
        end

        demonHeadMaid:Add(unit.MatchTimeManager:Delay(demonHeadDuration, function()
            local demonMeter = unit.Meters.DemonMeter
            local demonMeterMaxed = demonMeter and next(demonMeter) and demonMeter:IsMaxed()
            local storedDamage = activeDemonHead and activeDemonHead.StoredDamage or 0

            unit:GetSignal("DemonHeadExpired"):Fire(zone:GetCFrame(), storedDamage, demonMeterMaxed)

            if activeDemonHead then
                activeDemonHead.StoredDamage = 0
                setStoredDamage(activeDemonHead)
            end

            maid.DemonHead = nil
        end))

        demonHeadMaid:Add(function()
            if activeZone == zone then
                activeZone = nil
                activeDemonHead = nil
            end

            for enemy, cleanup in damageConnections do
                cleanup()
                damageConnections[enemy] = nil
            end
            table.clear(unit.DemonHeadEnemies)
            unit:GetSignal("DemonHeadChanged"):Fire()

            if demonHeadStatus and next(demonHeadStatus) then
                demonHeadStatus:Destroy()
            end
        end)
    end

    local timer = unit:GetTimer(script.Name, {
        Interval = interval,
        FillGradient = "Legendary",
        Passive = parameters.Passive
    })
    maid:Add(timer)

    maid:Add(timer.Ticked:Connect(function()
        attackReady = true
    end))

    maid:Add(unit.AttackStarted:Connect(function(_attackName, attackType, attackInfo)
        if attackType ~= "Default" then
            return
        end
        if not attackReady then
            return
        end

        local attackInfo = attackInfo or {}
        local targetEnemy = attackInfo.TargetId and unit:GetEnemyFromId(attackInfo.TargetId)
        if not PassiveUtils:IsValidEnemy(targetEnemy) then
            return
        end

        attackReady = false
        createDemonHead(targetEnemy)
    end))

    -- Once per enemy per attack (multi-tick skills fire AfterDamageDealt each tick)
    local burnAttackId = nil
    local burnedEnemies = {}

    maid:Add(unit:AfterDamageDealt(function(damageInfo)
        if damageInfo.AttackType ~= "Default" then
            return
        end
        if not activeZone then
            return
        end

        local enemy = damageInfo.Enemy
        if not PassiveUtils:IsValidEnemy(enemy) then
            return
        end
        if not activeZone:IsInRange(enemy) then
            return
        end

        if damageInfo.AttackId ~= burnAttackId then
            burnAttackId = damageInfo.AttackId
            table.clear(burnedEnemies)
        end
        if burnedEnemies[enemy] then
            return
        end
        burnedEnemies[enemy] = true

        local statusEffect = unit:ApplyStatusEffect(enemy, "EnhancedBurn", {
            Scaling = burnDamage,
            Ticks = burnTicks,
            Duration = burnDuration,
            IgnoreCooldown = true
        })
        if not statusEffect then
            return
        end

        addStoredDamage(statusEffect, activeDemonHead)
    end))

    maid:Add(function()
        if unit.DemonHeadEnemies then
            table.clear(unit.DemonHeadEnemies)
        end
        unit.DemonHeadStoredDamage = nil
    end)
end
