local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")
local Types = require(ReplicatedStorage.Shared.Types)

local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

--[[
When this unit has a $SkillPoint, instead of attacking, the strongest unit in range:
- Decrease SPA by {1}% for {3} seconds
- Increase Attack Speed by {2}% for {3} seconds

If $SparklePassive2 is already applied to selected unit:
- Apply to the next strongest unit instead
]]

local function findStrongestUnit(unit: UnitClass.Class): UnitClass.Class
    local unitsInRange = unit:GetUnitsInRange()

    local strongest = nil
    local maxDamage = 0

    for _, otherUnit in unitsInRange do
        if otherUnit:HasTag("SparkleBuff") then
            continue
        end
        if otherUnit:IsFarm() or otherUnit:IsClone() then
            continue
        end

        local otherUnitDamage = otherUnit:GetDamage()
        if otherUnitDamage > maxDamage then
            maxDamage = otherUnitDamage
            strongest = otherUnit
        end
    end

    return strongest
end

local function buffStrongest(unit: UnitClass.Class, otherUnit: UnitClass.Class, parameters: {}, maid: Maid.Class)
    local buffData = {
        [1] = {
            Stat = "SPA",
            Type = "Multiply",
            Value = parameters[1] and -(parameters[1] / 100) or -0.1
        },
        [2] = {
            Stat = "AttackSpeed",
            Type = "Multiply",
            Value = parameters[2] and parameters[2] / 100 or 0.1
        }
    }

    local tagBuff = nil
    for _, buff in buffData do
        local newBuff = unit:ApplyBuff(otherUnit, {
            Stat = buff.Stat,
            Type = buff.Type,
            Value = buff.Value,
            Duration = parameters[3] or 10,
            SourceText = "$" .. script.Name
        })
        -- A veto (e.g. a stat lock) refuses only that part and returns nil; the rest
        -- still applies
        if not newBuff then
            continue
        end

        maid:Add(newBuff)
        tagBuff = tagBuff or newBuff
    end

    -- Same duration for every part, so the first applied part ending clears the tag
    if tagBuff then
        otherUnit:AddTag("SparkleBuff")
        tagBuff.Maid:Add(function()
            otherUnit:RemoveTag("SparkleBuff")
        end)
    end
end

return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    local _owner = unit:GetOwner()
    local gameClass: Types.GameClass = unit.GameClass

    local passive1Params = unit:GetPassiveParameters("SparklePassive1")
    local counter = unit:WaitForCounter("SparklePassive1")
    local counterGain = passive1Params[1] or 1
    if not counter then
        return
    end

    local ignoreDamage = false

    maid:Add(unit:BeforeDamageDealt(function(damageInfo)
        if ignoreDamage then
            damageInfo.Damage = 0
        end
    end))

    maid:Add(unit.AttackStarted:Connect(function(skillName, attackType, damageInfo)
        if attackType ~= "Default" then
            return
        end

        local strongest = findStrongestUnit(unit)
        if strongest and counter:GetValue() > 0 then
            buffStrongest(unit, strongest, parameters, maid)

            unit:StopAttack()
            unit:GetSignal("Passive1BuffApplied"):Fire()

            counter:Remove(1)
            ignoreDamage = true
        else
            counter:Add(counterGain)
        end
    end))

    maid:Add(unit.AttackEnded:Connect(function()
        ignoreDamage = false
    end :: UnitClass.AttackListener))
end
