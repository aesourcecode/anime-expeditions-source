local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")

local PassiveUtils = require(ServerScriptService.GameSystems.UnitSystem.PassiveUtils)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

--[[
Every {1} seconds, any unit within this unit's range will have its Range increased by {2}%
for {3} seconds

For every unit buffed by $GriffithSilverPassive1 and $GriffithSilverPassive2 (Capacity:
{4}):
- Increase this unit's Critical Chance by {5}%
- Increase this unit's Critical Damage by {6}%
- Increase this unit's Range by {7}%
]]

return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    local parameters = parameters or {}
    local interval = parameters[1] or 5
    local rangeIncrease = parameters[2] and parameters[2] / 100 or 0.1
    local buffDuration = parameters[3] or 5
    local buffCapacity = parameters[4] or 5
    local critChanceIncrease = parameters[5] or 5
    local critDamageIncrease = parameters[6] or 5
    local selfRangeIncrease = parameters[7] and parameters[7] / 100 or 0.05
    local rangeBuffs = {}
    local selfBuffs = {}
    local selfBuffMaid = Maid.new()
    maid:Add(selfBuffMaid)

    local function getBuffedCount(): number
        local count = 0
        local passive1Buffs = unit.SilverP1Buffed or {}

        for targetUnit, buff in rangeBuffs do
            if buff and next(buff) and passive1Buffs[targetUnit] then
                count += 1
            end
        end
        return math.min(count, buffCapacity)
    end

    local function updateSelfBuffs()
        local buffedCount = getBuffedCount()
        local buffData = {
            CritChance = {
                Type = "Add",
                Value = buffedCount * critChanceIncrease
            },
            CritDamage = {
                Type = "Add",
                Value = buffedCount * critDamageIncrease
            },
            Range = {
                Type = "Multiply",
                Value = buffedCount * selfRangeIncrease
            }
        }

        for statName, data in buffData do
            local value = data.Value
            local currentBuff = selfBuffs[statName]

            if value > 0 then
                if currentBuff and next(currentBuff) then
                    if currentBuff:GetValue() ~= value then
                        currentBuff:SetValue(value)
                    end
                    continue
                end

                local newBuff = unit:ApplyBuff(unit, {
                    Stat = statName,
                    Type = data.Type,
                    Value = value,
                    SourceText = "$" .. script.Name
                })
                selfBuffs[statName] = newBuff
                selfBuffMaid[statName] = newBuff
                continue
            end

            selfBuffs[statName] = nil
            selfBuffMaid[statName] = nil
        end
    end

    local function applyRangeBuff(targetUnit: UnitClass.Class)
        local currentBuff = rangeBuffs[targetUnit]
        local hadBuff = currentBuff and next(currentBuff)
        if hadBuff then
            rangeBuffs[targetUnit] = nil
            currentBuff:Destroy()
        end

        local rangeBuff = unit:ApplyBuff(targetUnit, {
            Stat = "Range",
            Type = "Multiply",
            Value = rangeIncrease,
            Duration = buffDuration,
            SourceText = "$" .. script.Name,
            StackId = "GriffithSilverPassive2_Range"
        })

        if not rangeBuff or not next(rangeBuff) then
            if hadBuff then
                updateSelfBuffs()
            end
            return
        end

        rangeBuffs[targetUnit] = rangeBuff
        updateSelfBuffs()

        rangeBuff.Maid:Add(function()
            if rangeBuffs[targetUnit] ~= rangeBuff then
                return
            end

            rangeBuffs[targetUnit] = nil
            updateSelfBuffs()
        end)
    end

    local function buffUnitsInRange()
        for _, targetUnit in PassiveUtils:GetUnitsInRange(unit) do
            applyRangeBuff(targetUnit)
        end
    end

    local timer = unit:GetTimer(script.Name, {
        Interval = interval,
        FillGradient = "Water",
        Passive = parameters.Passive
    })
    maid:Add(timer)

    maid:Add(timer.Ticked:Connect(function()
        buffUnitsInRange()
    end))

    maid:Add(unit:GetSignal("SilverP1BuffChanged"):Connect(updateSelfBuffs))

    maid:Add(function()
        local buffs = {}

        for _, buff in rangeBuffs do
            table.insert(buffs, buff)
        end

        for _, buff in buffs do
            if buff and next(buff) then
                buff:Destroy()
            end
        end

        table.clear(rangeBuffs)
        table.clear(selfBuffs)
    end)
end
