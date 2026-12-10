local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")

local PassiveUtils = require(ServerScriptService.GameSystems.UnitSystem.PassiveUtils)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

--[[
    Steal {1}% damage from all units in this unit's range for {1} seconds.
]]

local Ability = {}

function Ability.Start(unit: UnitClass.Class, parameters: {}, abilityMaid: Maid.Class)
    local stealMulti = parameters[1] and parameters[1] / 100 or 0.05
    local stealDuration = parameters[2] or 10
    local unitCap = parameters[3] or 3

    local additionalDamage = 0
    local activeBuffs = {}

    -- Cleanup
    abilityMaid:Destroy()

    -- Get units in range
    local unitList = unit:GetUnitsInRange()
    if not unitList or #unitList <= 0 then
        return "Unable to find units in range to copy!"
    end

    -- Sort units in range
    if #unitList > 1 then
        table.sort(unitList, function(a: UnitClass.Class, b: UnitClass.Class)
            local damageA = a:GetStat("Damage") or 0
            local damageB = b:GetStat("Damage") or 0
            return damageA > damageB
        end)
    end

    -- Debuff units in range
    for index, otherUnit in unitList do
        if index > unitCap then
            break
        end
        local stolenDamage = otherUnit:GetStat("Damage") * stealMulti
        if stolenDamage <= 0 then
            continue
        end
        additionalDamage += stolenDamage

        local newBuff = unit:ApplyBuff(otherUnit, {
            Stat = "Damage",
            Value = -stolenDamage,
            Type = "Add",
            Duration = stealDuration,
            SourceText = "$" .. script.Name
        })
        table.insert(activeBuffs, newBuff)
        newBuff.Maid:Add(function()
            PassiveUtils:RemoveFromArray(activeBuffs, newBuff)
        end)
    end

    -- Verify stolen damage
    if additionalDamage <= 0 then
        return "Unable to steal damage from units in range!"
    end

    -- Buff unit based on stolen damage
    local newBuff = unit:ApplyBuff(unit, {
        Stat = "Damage",
        Value = additionalDamage,
        Type = "Add",
        Duration = stealDuration,
        SourceText = "$" .. script.Name
    })
    table.insert(activeBuffs, newBuff)
    newBuff.Maid:Add(function()
        PassiveUtils:RemoveFromArray(activeBuffs, newBuff)
    end)
    abilityMaid:Add(activeBuffs)
end

return Ability
