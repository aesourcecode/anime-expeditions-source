local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")

local PassiveUtils = require(ServerScriptService.GameSystems.UnitSystem.PassiveUtils)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

--[[
This unit has $GriffithFemtoMeter, starting at 0. (Capacity: {1})

If an enemy survives $Distortion's damage:

- Inflict enemy with $GriffithFemtoMark for {6} seconds
- Gain {2} $GriffithFemtoMeter

For every enemy in range with $GriffithFemtoMark:

- Increase this unit's damage by {4}%
- Increase this unit's range by {5}%

$GriffithFemtoMark cannot stack. Enemies inflicted with $GriffithFemtoMark will take {3}%
increased damage from this unit.
]]

return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    local parameters = parameters or {}
    local meterCapacity = parameters[1] or 100
    local meterGain = parameters[2] or 1
    local markDamageIncrease = parameters[3] and parameters[3] / 100 or 0.1
    local damageIncrease = parameters[4] and parameters[4] / 100 or 0.1
    local rangeIncrease = parameters[5] and parameters[5] / 100 or 0.1
    local markDuration = parameters[6]

    local markedEnemies = {}
    local buffMaid = Maid.new()
    local damageBuff = nil
    local rangeBuff = nil
    local cleaningUp = false
    maid:Add(buffMaid)

    local meter = unit:GetMeter("GriffithFemtoMeter", {
        DisplayName = "Fated Meter",
        MaxValue = meterCapacity,
        FillGradient = "BrightPurple",
        Passive = parameters.Passive
    })
    maid:Add(meter)

    local function getMarkedCount(): number
        local count = 0
        local enemiesInRange = {}

        for _, enemy in unit:GetEnemiesInRange() do
            enemiesInRange[enemy] = true
        end

        for enemy, statusEffect in markedEnemies do
            if statusEffect and next(statusEffect) and enemiesInRange[enemy] and PassiveUtils:IsValidEnemy(enemy) then
                count += 1
            end
        end
        return count
    end

    local function setBuff(taskName: string, buff, statName: string, value: number)
        if value > 0 then
            if buff and next(buff) then
                if buff:GetValue() ~= value then
                    buff:SetValue(value)
                end
                return buff
            end

            local newBuff = unit:ApplyBuff(unit, {
                Stat = statName,
                Type = "Multiply",
                Value = value,
                SourceText = "$" .. script.Name
            })
            buffMaid[taskName] = newBuff
            return newBuff
        end

        buffMaid[taskName] = nil
        return nil
    end

    local function updateBuffs()
        if cleaningUp then
            return
        end

        local markedCount = getMarkedCount()
        damageBuff = setBuff("Damage", damageBuff, "Damage", markedCount * damageIncrease)
        rangeBuff = setBuff("Range", rangeBuff, "Range", markedCount * rangeIncrease)
    end

    local function clearMark(enemy, statusEffect)
        if markedEnemies[enemy] ~= statusEffect then
            return
        end
        markedEnemies[enemy] = nil
        updateBuffs()
    end

    local function removeUnitMarks(enemy)
        if not PassiveUtils:IsValidEnemy(enemy) then
            return
        end

        local statusEffects = {}
        for _, statusEffect in enemy.StatusEffects do
            if statusEffect.EffectName ~= "GriffithFemtoMark" then
                continue
            end
            if statusEffect.Source ~= unit.ID then
                continue
            end

            table.insert(statusEffects, statusEffect)
        end

        for _, statusEffect in statusEffects do
            if statusEffect and next(statusEffect) then
                statusEffect:Destroy()
            end
        end
    end

    maid:Add(unit:GetSignal("GriffithFemtoDistortionSurvived"):Connect(function(enemy)
        if not PassiveUtils:IsValidEnemy(enemy) then
            return
        end
        if markedEnemies[enemy] and next(markedEnemies[enemy]) then
            return
        end

        local statusEffect = unit:ApplyStatusEffect(enemy, "GriffithFemtoMark", {
            Duration = markDuration
        })
        if not statusEffect then
            return
        end

        markedEnemies[enemy] = statusEffect
        meter:Add(meterGain)
        updateBuffs()

        statusEffect.Maid:Add(enemy:BeforeDamageTaken(function(damageInfo)
            if damageInfo.Unit ~= unit then
                return
            end
            if not damageInfo.Damage or damageInfo.Damage <= 0 then
                return
            end

            damageInfo.Damage += damageInfo.Damage * markDamageIncrease
        end))

        statusEffect.Maid:Add(enemy.Destroyed:Once(function()
            clearMark(enemy, statusEffect)
        end))
        statusEffect.Maid:Add(function()
            clearMark(enemy, statusEffect)
        end)
    end))

    maid:Add(PassiveUtils:RunInterval(unit, 0.5, updateBuffs))

    maid:Add(function()
        cleaningUp = true

        for _, enemy in unit.GameClass.Enemies do
            removeUnitMarks(enemy)
        end

        table.clear(markedEnemies)
    end)
end
