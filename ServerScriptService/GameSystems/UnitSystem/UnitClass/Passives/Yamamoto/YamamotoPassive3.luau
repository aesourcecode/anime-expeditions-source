local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local GeneralUtils = require(ReplicatedStorage.Shared.Utils)
local Maid = require("@packages/Maid")
local Types = require(ReplicatedStorage.Shared.Types)

local PassiveUtils = require(ServerScriptService.GameSystems.UnitSystem.PassiveUtils)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

--[[
On enemy $Takedown:
- This unit will transform the enemy into a $Skeleton (Capacity: {1})

Each $Skeleton will act as a $PathTrap:
- When touched by an enemy, deal {2}% of this unit's current damage
- Explode and apply $Fire to enemies within {3} range

Each $Skeleton summoned will:
- Increase this unit's damage by {4}%
]]

return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    local owner = unit:GetOwner()
    local gameClass: Types.GameClass = unit.GameClass

    local summonsCap = parameters[1] or 10
    local summonDamageMultiplier = parameters[2] and parameters[2] / 100 or 0.1
    local explosionRange = parameters[3] or 5
    local damageIncrease = parameters[4] and parameters[4] / 100 or 0.1

    local currentBuff = nil
    local gameClass = unit.GameClass
    unit.SpawnedSkeletons = {}

    local function updateBuff()
        local buffValue = damageIncrease * math.min(#unit.SpawnedSkeletons, summonsCap)

        if not currentBuff then
            currentBuff = unit:ApplyBuff(unit, {
                Stat = "Damage",
                Type = "Multiply",
                Value = buffValue,
                SourceText = "$" .. script.Name
            })
            return
        end

        if currentBuff and buffValue <= 0 then
            currentBuff:Destroy()
            currentBuff = nil
            return
        end

        if currentBuff and currentBuff:GetValue() ~= buffValue then
            currentBuff:SetValue(buffValue)
        end
    end

    local function spawnSummon(enemy: UnitClass.Enemy, spawnCFrame: CFrame)
        local summonInfo = {
            Name = "Burnt Skeleton",
            ModelName = "YamamotoSkelet",
            DeadEffect = "Emit",

            IgnoreHitDamage = true,
            Health = 100,
            Damage = 0,
            Speed = 0,
            Summoner = unit.ID,
            Owner = owner,
            ForcedCFrame = spawnCFrame * CFrame.new(0, 1.5, 0)
        }

        maid:Add(task.defer(function()
            if #unit.SpawnedSkeletons >= summonsCap then
                return
            end
            local newSummon: UnitClass.Enemy = gameClass:SpawnSummon(summonInfo, owner)
            if not newSummon then
                return
            end
            maid:Add(newSummon)

            table.insert(unit.SpawnedSkeletons, newSummon)
            updateBuff()

            newSummon.Maid:Add(function()
                local index = table.find(unit.SpawnedSkeletons, newSummon)
                if not index then
                    return
                end
                table.remove(unit.SpawnedSkeletons, index)
            end)

            maid:Add(newSummon.Touched:Once(function(touchedEnemy)
                PassiveUtils:CallOnEnemiesInRange(
                    unit,
                    { Origin = spawnCFrame, Range = explosionRange },
                    function(otherEnemy)
                        unit:ApplyStatusEffect(otherEnemy, "Fire")
                        unit:DamageEnemy(otherEnemy, {
                            Damage = unit:GetDamage() * summonDamageMultiplier,
                            AttackType = "Extra"
                        })
                    end
                )
                newSummon:Destroy()
            end))
        end))
    end

    local function onEnemyDied(enemy)
        if not enemy or not next(enemy) then
            return
        end
        -- Roaming Infernals are not lane enemies and cannot leave path traps.
        if enemy:HasTag("InfernalMechanic") then
            return
        end
        local assistedUnits = enemy:GetAssistedUnits()
        if not assistedUnits[unit] then
            return
        end

        local enemyCFrame = enemy:GetCFrame()
        if GeneralUtils:GetMagnitude(enemyCFrame, unit:GetCFrame(), true) > unit:GetStat("Range") then
            return
        end
        spawnSummon(enemy, enemyCFrame)
    end

    maid:Add(function()
        if currentBuff and next(currentBuff) then
            currentBuff:Destroy()
            currentBuff = nil
        end
    end)

    for _, enemy in gameClass.Enemies do
        if not enemy or not next(enemy) then
            continue
        end

        maid:Add(enemy.Died:Once(function()
            onEnemyDied(enemy)
        end))
    end

    maid:Add(gameClass.EnemyAdded:Connect(function(enemy)
        if not enemy or not next(enemy) then
            return
        end

        maid:Add(enemy.Died:Once(function()
            onEnemyDied(enemy)
        end))
    end))
end
