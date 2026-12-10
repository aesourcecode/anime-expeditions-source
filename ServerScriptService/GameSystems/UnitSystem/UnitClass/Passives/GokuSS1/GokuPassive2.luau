local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")

local PassiveUtils = require(ServerScriptService.GameSystems.UnitSystem.PassiveUtils)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

--[[
This unit has $GokuMeter, starting at 0. On $CriticalAttack:
- Increase $GokuMeter by {1}

If this unit is $Debuffed:
- Increase $GokuMeter by {2}

At {3} $GokuMeter stacks:
- Transform this unit into $GokuSuper

In $GokuSuper form:
- Apply $Stagger to all enemies in range
- This unit becomes immune to Status Effects
- Increase Damage by {4}%
- Increase Crit Damage by {5}%
- $GokuMeter will decrease by {6} every second

When $GokuMeter is depleted:
- Transform back into base
]]

local function getTransformationName(unit: UnitClass.Class)
    local transformationName = "GokuSS1Transformation"
    local skinName = unit:GetSkinName()

    if skinName == "GokuSS1BallinSkin" then
        transformationName = "GokuSS1BallinTransformation"
    end

    if skinName == "SummerGokuSkin" then
        transformationName = "SummerGokuTransformation"
    end

    return transformationName
end

return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    local critMeterIncrease = parameters[1] or 1
    local debuffMeterIncrease = parameters[2] or 2
    local maxStack = parameters[3] or 10
    local damageBuff = parameters[4] and parameters[4] / 100 or 0.1
    local critDamageBuff = parameters[5] or 0.1
    local meterDrain = parameters[6] or 1
    local meterDrainInterval = parameters[7] or 1

    local newMeter = unit:GetMeter(script.Name, {
        DisplayName = "Fighting Spirit",
        FillGradient = "Gold",
        Passive = parameters.Passive,
        MaxValue = maxStack
    })
    maid:Add(newMeter)

    maid:Add(unit.AttackStarted:Connect(function(skillName, attackType, damageInfo)
        if damageInfo.IsCrit then
            newMeter:Add(critMeterIncrease)
        end
    end))

    maid:Add(unit.Stunned:Connect(function()
        newMeter:Add(debuffMeterIncrease)
    end))

    maid:Add(unit.BuffReceived:Connect(
        (
                function(buffClass)
                    if not buffClass or not next(buffClass) then
                        return
                    end -- another handler may have destroyed it
                    if buffClass:IsDebuff() then
                        newMeter:Add(debuffMeterIncrease)
                    end
                end
            ) :: (UnitClass.Buff, UnitClass.Class) -> ()
    ))

    local transformationMaid = Maid.new()
    maid:Add(transformationMaid)

    local buffMaid = Maid.new()
    maid:Add(buffMaid)

    maid:Add(newMeter.Maxed:Connect(function()
        if unit:IsTransformed() then
            return
        end

        local transformationData = {
            TransformationName = getTransformationName(unit),
            SkillName = "Skill4",
            WaitForAttack = true,
            Maid = transformationMaid
        }

        local function callback()
            transformationMaid:Add(PassiveUtils:RunInterval(unit, meterDrainInterval, function()
                newMeter:Remove(meterDrain)
            end))

            PassiveUtils:CallOnEnemiesInRange(unit, nil, function(enemy)
                unit:ApplyStatusEffect(enemy, "Stagger")
            end)

            local oldValue = unit:IsStunImmune()
            unit:CleanseStun()
            unit:SetStunImmune(true)

            transformationMaid:Add(function()
                unit:SetStunImmune(oldValue)
            end)

            buffMaid:Add(unit:ApplyBuff(unit, {
                Stat = "Damage",
                Type = "Multiply",
                Value = damageBuff,
                SourceText = "$" .. script.Name
            }))

            buffMaid:Add(unit:ApplyBuff(unit, {
                Stat = "CritDamage",
                Type = "Add",
                Value = critDamageBuff,
                SourceText = "$" .. script.Name
            }))
        end

        unit:Transform(transformationData, callback)
    end))

    maid:Add(newMeter.Emptied:Connect(function()
        unit:ResetTransformation()
        buffMaid:Destroy()
        transformationMaid:Destroy()
    end))
end
