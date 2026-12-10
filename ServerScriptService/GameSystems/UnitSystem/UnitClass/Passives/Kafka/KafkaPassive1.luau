local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")

local PassiveUtils = require(ServerScriptService.GameSystems.UnitSystem.PassiveUtils)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

--[[
This unit has a $ControlMeter, starting at 0 (Capacity: {10}):

- Every attack adds +{1}
- Every takedown adds +{2}

At {3} stacks:

- Attack deals an additional instance of {4}% of this units current damage

At {5} stacks:

- Increase AoE Size by {6}%
- Immune to all status effect debuff

At {7} stacks:

- Decrease SPA by {8}%
- Increase Range by {9}%

At {10} stacks:

- Unlock $KafkaPassive2
]]

return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    local parameters = parameters or {}
    local attackGain = parameters[1] or 1
    local takedownGain = parameters[2] or 1
    local extraDamageRequirement = parameters[3] or 10
    local extraDamage = parameters[4] and parameters[4] / 100 or 1
    local aoeRequirement = parameters[5] or 25
    local aoeIncrease = parameters[6] and parameters[6] / 100 or 0.1
    local statRequirement = parameters[7] or 50
    local spaDecrease = parameters[8] and parameters[8] / 100 or 0.1
    local rangeIncrease = parameters[9] and parameters[9] / 100 or 0.1
    local meterCapacity = parameters[10] or 100

    local buffMaid = Maid.new()
    maid:Add(buffMaid)

    local controlMeter = unit:GetMeter("ControlMeter", {
        DisplayName = "Control Meter",
        MaxValue = meterCapacity,
        FillGradient = "Purple",
        Passive = parameters.Passive
    })
    maid:Add(controlMeter)

    local aoeBuff = nil
    local spaBuff = nil
    local rangeBuff = nil
    local passive2Unlocked = false
    local oldStatusEffectImmune = unit:GetAttribute("StatusEffectImmune")

    local function setBuff(taskName: string, buff, stat: string, value: number)
        if buff and next(buff) then
            if buff:GetValue() ~= value then
                buff:SetValue(value)
            end
            return buff
        end

        local newBuff = unit:ApplyBuff(unit, {
            Stat = stat,
            Type = "Multiply",
            Value = value,
            SourceText = "$" .. script.Name,
            StackId = `KafkaPassive1_{stat}`
        })
        buffMaid[taskName] = newBuff
        return newBuff
    end

    local function clearBuff(taskName: string, buff)
        if buff and next(buff) then
            buffMaid[taskName] = nil
        end
        return nil
    end

    local function updateThresholds()
        local stacks = controlMeter:GetValue()

        if stacks >= aoeRequirement then
            aoeBuff = setBuff("AOE", aoeBuff, "HitboxSize", aoeIncrease)
            unit:SetAttribute("StatusEffectImmune", true)
        else
            aoeBuff = clearBuff("AOE", aoeBuff)
            unit:SetAttribute("StatusEffectImmune", oldStatusEffectImmune)
        end

        if stacks >= statRequirement then
            spaBuff = setBuff("SPA", spaBuff, "SPA", -spaDecrease)
            rangeBuff = setBuff("Range", rangeBuff, "Range", rangeIncrease)
        else
            spaBuff = clearBuff("SPA", spaBuff)
            rangeBuff = clearBuff("Range", rangeBuff)
        end

        if not passive2Unlocked and controlMeter:IsMaxed() then
            passive2Unlocked = true

            local unboundPassive = "KafkaPassive2"
            for _, data in unit:GetEquipmentData() or {} do
                if data.Asset == "KafkaEquipment" then
                    unboundPassive = "KafkaEquipmentPassive2"
                    break
                end
            end

            unit:AddPassive(unboundPassive, true)
        end
    end

    maid:Add(unit.AttackStarted:Connect(function(_attackName, attackType)
        if attackType ~= "Default" then
            return
        end

        controlMeter:Add(attackGain)
    end :: UnitClass.AttackListener))
    maid:Add(unit:GetSignal("KafkaPassive3Attack"):Connect(function()
        controlMeter:Add(attackGain)
    end))

    maid:Add(unit.Takedown:Connect(function()
        controlMeter:Add(takedownGain)
    end))

    maid:Add(unit:AfterDamageDealt(function(damageInfo)
        if controlMeter:GetValue() < extraDamageRequirement then
            return
        end
        if not PassiveUtils:IsValidEnemy(damageInfo.Enemy) then
            return
        end

        local isDefaultAttack = damageInfo.AttackType == "Default"
        local isColossalRoar = damageInfo.SkillName == "KafkaPassive3"
        if not isDefaultAttack and not isColossalRoar then
            return
        end

        local damage = if isColossalRoar then (damageInfo.Damage or 0) * extraDamage else unit:GetDamage() * extraDamage
        if damage <= 0 then
            return
        end

        unit:DamageEnemy(damageInfo.Enemy, {
            Damage = damage,
            AttackType = "Extra",
            SkillName = script.Name
        })
    end))

    maid:Add(unit:BeforeStunApplied(function(stunData)
        if controlMeter:GetValue() < aoeRequirement then
            return
        end

        stunData.Duration = 0
    end))

    maid:Add(controlMeter.Changed:Connect(updateThresholds))
    maid:Add(controlMeter.Emptied:Connect(updateThresholds))
    maid:Add(function()
        unit:SetAttribute("StatusEffectImmune", oldStatusEffectImmune)
    end)
    updateThresholds()
end
