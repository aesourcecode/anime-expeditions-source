local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")

local PassiveUtils = require(ServerScriptService.GameSystems.UnitSystem.PassiveUtils)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

--[[
When $Rewind is applied from $BurnsPassive1:

- Deal {1}% damage to all enemies within $BurnsZone1 {2} second cooldown

When an enemy reaches the $HeatStack capacity from $BurnsPassive1:

- $BurnsPassive3 deals {3}% increased damage to them
]]

return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    local parameters = parameters or {}
    local damageMulti = parameters[1] and parameters[1] / 100 or 1
    local cooldown = parameters[2] or 2
    local capacityDamageMulti = parameters[3] and parameters[3] / 100 or 0

    local onCooldown = false
    local capacityEnemies = {}
    local zone1 = nil

    local function connectBurnsZone1(newZone)
        if zone1 and next(zone1) then
            return
        end
        if not newZone or not next(newZone) then
            return
        end

        zone1 = newZone
        maid:Add(unit:GetSignal("BurnsHeatStackCapacityReached"):Connect(function(enemy, heatStackCapacity)
            if not PassiveUtils:IsValidEnemy(enemy) then
                return
            end

            if not capacityEnemies[enemy] then
                maid:Add(enemy.Destroyed:Once(function()
                    capacityEnemies[enemy] = nil
                end))
            end

            capacityEnemies[enemy] = heatStackCapacity
        end))

        maid:Add(unit:GetSignal("BurnsRewindApplied"):Connect(function()
            if onCooldown then
                return
            end
            onCooldown = true

            maid:Add(unit.TimeManager:Delay(cooldown, function()
                onCooldown = false
            end))

            local baseDamage = unit:GetDamage() * damageMulti

            for _, enemy in zone1.Inside do
                if not PassiveUtils:IsValidEnemy(enemy) then
                    continue
                end

                local damage = baseDamage
                local heatStackCapacity = capacityEnemies[enemy]
                if heatStackCapacity and enemy:GetStatusEffectCount("HeatStack") >= heatStackCapacity then
                    damage += baseDamage * capacityDamageMulti
                end

                unit:DamageEnemy(enemy, {
                    Damage = damage,
                    AttackType = "Extra",
                    SkillName = "IgnitionRelease"
                })
            end
        end))
    end

    connectBurnsZone1(unit.BurnsZone1)
    maid:Add(unit:GetSignal("BurnsZone1Ready"):Connect(connectBurnsZone1))

    maid:Add(function()
        table.clear(capacityEnemies)
    end)
end
