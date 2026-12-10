local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")

local PassiveUtils = require(ServerScriptService.GameSystems.UnitSystem.PassiveUtils)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

--[[
This unit's $Poison will:
- Deal {1}% increased damage per tick

If an enemy is inside $CrocodilePassive1 or $CrocodileAbility1:
- $Poison will deal {2}% increased damage per tick (Capacity: {4}%)

When $CrocodilePassive1 reaches {3}% range:
- Apply extra stack of $Poison while the enemy remains inside
]]

return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    local tracked = {}
    local insideMulti = {}
    local poisonMulti = parameters[1] and parameters[1] / 100 or 0.1
    local poisonInsideMulti = parameters[2] and parameters[2] / 100 or 2
    local maxSize = parameters[3] and parameters[3] / 100 or 1
    local poisonCapacity = parameters[4] and parameters[4] / 100 or 3
    local cooldownId = `{script.Name}_{unit.ID}`

    maid:Add(task.spawn(function()
        local passive1Zone = unit.Passive1Zone
        local startTime = os.time()

        -- Ensure this shit exist
        while true do
            if os.time() - startTime >= 10 then
                warn(`[{script.Name}] Unable to find zone`)
                break
            end
            if passive1Zone and next(passive1Zone) then
                break
            end
            if not unit or not next(unit) then
                break
            end
            passive1Zone = unit.Passive1Zone
            task.wait()
        end

        if not passive1Zone or not next(passive1Zone) then
            warn(`[{script.Name}] unable to find zone`)
            return
        end

        maid:Add(unit:BeforeStatusEffectApplied(function(effectParams)
            if effectParams.EffectName ~= "Poison" then
                return
            end
            if not effectParams.Damage or effectParams.Damage <= 0 then
                return
            end

            effectParams.Damage += effectParams.Damage * poisonMulti
        end))

        maid:Add(PassiveUtils:RunInterval(unit, 0.5, function()
            if passive1Zone:GetSizeMultiplier() < maxSize then
                return
            end

            for _, enemy in passive1Zone.Inside do
                unit:ApplyStatusEffect(enemy, "Poison", { CooldownId = cooldownId })
            end
        end, unit.MatchTimeManager))

        local function trackEnemyInside(enemy: UnitClass.Enemy)
            if tracked[enemy] then
                return
            end

            insideMulti[enemy] = 0 -- damage info is reset upon every damage, so we need to store itf

            tracked[enemy] = enemy:BeforeDamageTaken(function(damageInfo)
                if damageInfo.DamageType ~= "Poison" then
                    return
                end
                if not damageInfo.Damage or damageInfo.Damage <= 0 then
                    return
                end

                if not damageInfo.Unit or not damageInfo.Unit:GetUnitName():find("Crocodile") then
                    return
                end

                local baseDamage = damageInfo.CrocodileBaseDamage or damageInfo.Damage
                damageInfo.CrocodileBaseDamage = baseDamage

                local currentMulti = insideMulti[enemy] or 0
                local newMulti = math.min(currentMulti + poisonInsideMulti, poisonCapacity)
                insideMulti[enemy] = newMulti

                local appliedMulti = damageInfo.CrocodileInsideMulti or 0
                local totalMulti = math.min(appliedMulti + newMulti, poisonCapacity)
                if totalMulti <= appliedMulti then
                    return
                end

                damageInfo.CrocodileInsideMulti = totalMulti
                damageInfo.Damage += baseDamage * (totalMulti - appliedMulti)
            end)
        end

        local function untrackEnemyInside(enemy: UnitClass.Enemy)
            if tracked[enemy] then
                tracked[enemy]()
                tracked[enemy] = nil
            end
            insideMulti[enemy] = nil
        end

        maid:Add(passive1Zone.Entered:Connect(function(enemy: UnitClass.Enemy)
            trackEnemyInside(enemy)
        end))

        maid:Add(passive1Zone.Exited:Connect(function(enemy: UnitClass.Enemy)
            untrackEnemyInside(enemy)
        end))

        for _, enemy in table.clone(passive1Zone.Inside) do -- CrocodilePassive1 clones as well
            trackEnemyInside(enemy)
        end

        maid:Add(function()
            for enemy, _ in insideMulti do
                untrackEnemyInside(enemy)
            end

            table.clear(tracked)
        end)
    end))
end
