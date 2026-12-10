local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")

local PassiveUtils = require(ServerScriptService.GameSystems.UnitSystem.PassiveUtils)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

--[[
This unit has $DemonMeter, starting at 0. (Capacity: {2})

While at least 1 enemy is affected by $DemonHead:

- Gain {1} $DemonMeter every second

For each $DemonMeter:

- Decrease SPA by {3}%
- Increase Attack Speed by {4}%
]]

return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    local parameters = parameters or {}
    local stackGain = parameters[1] or 1
    local stackCapacity = parameters[2] or 10
    local spaDecrease = parameters[3] and parameters[3] / 100 or 0.1
    local attackSpeedIncrease = parameters[4] and parameters[4] / 100 or 0.1

    local spaBuff = nil
    local attackSpeedBuff = nil
    local buffMaid = Maid.new()
    maid:Add(buffMaid)

    local meter = unit:GetMeter("DemonMeter", {
        DisplayName = "Demon Meter",
        MaxValue = stackCapacity,
        FillGradient = "Legendary",
        Passive = parameters.Passive
    })
    maid:Add(meter)

    local function setMeter(value: number)
        local difference = value - meter:GetValue()
        if difference == 0 then
            return
        end

        meter:Add(difference)
    end

    local function clearBuffs()
        spaBuff = nil
        attackSpeedBuff = nil
        buffMaid.SPA = nil
        buffMaid.AttackSpeed = nil
    end

    local function resetDemonMeter()
        setMeter(0)
        clearBuffs()
    end

    local function hasDemonHeadEnemy(): boolean
        for enemy in unit.DemonHeadEnemies or {} do
            if not PassiveUtils:IsValidEnemy(enemy) then
                continue
            end
            return true
        end
        return false
    end

    local function updateBuffs()
        local stacks = meter:GetValue()
        if stacks <= 0 then
            clearBuffs()
            return
        end

        local spaValue = -(stacks * spaDecrease)
        local attackSpeedValue = stacks * attackSpeedIncrease

        if spaBuff and next(spaBuff) then
            spaBuff:SetValue(spaValue)
        else
            spaBuff = unit:ApplyBuff(unit, {
                Stat = "SPA",
                Type = "Multiply",
                Value = spaValue,
                SourceText = "$" .. script.Name,
                StackId = "ShinraPassive2_SPA"
            })
            buffMaid.SPA = spaBuff
        end

        if attackSpeedBuff and next(attackSpeedBuff) then
            attackSpeedBuff:SetValue(attackSpeedValue)
        else
            attackSpeedBuff = unit:ApplyBuff(unit, {
                Stat = "AttackSpeed",
                Type = "Multiply",
                Value = attackSpeedValue,
                SourceText = "$" .. script.Name,
                StackId = "ShinraPassive2_AttackSpeed"
            })
            buffMaid.AttackSpeed = attackSpeedBuff
        end
    end

    maid:Add(PassiveUtils:RunInterval(unit, 1, function()
        if not hasDemonHeadEnemy() then
            return
        end
        meter:Add(stackGain)
    end))

    maid:Add(meter.Changed:Connect(updateBuffs))
    maid:Add(unit:GetSignal("ResetDemonMeter"):Connect(resetDemonMeter))
    updateBuffs()
end
