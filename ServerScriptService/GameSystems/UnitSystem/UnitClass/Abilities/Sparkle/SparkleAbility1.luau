local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")
local Types = require(ReplicatedStorage.Shared.Types)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

local CooldownClass = require(ServerScriptService.GameSystems.CooldownSystem.CooldownClass)
local PassiveUtils = require(ServerScriptService.GameSystems.UnitSystem.PassiveUtils)

--[[
On use:
- Fill $SkillPoints to the capacity
- Reduce this units SPA by {1}% until all $SkillPoints are used Every unit in range:
- Gains {2}% Damage for {3} seconds
]]

local Ability = {}

-- Auto waits for a full meter, so failed tries don't touch the cooldown every retry
function Ability.CanAutoUse(unit: UnitClass.Class): boolean
    local meter = unit:GetMeter("SparklePassive3")
    return meter ~= nil and meter:IsMaxed()
end

function Ability.Start(unit: UnitClass.Class, parameters: {}, abilityMaid: Maid.Class, cooldown: CooldownClass.Class)
    local _owner = unit:GetOwner()
    local gameClass: Types.GameClass = unit.GameClass

    local meter = unit:WaitForMeter("SparklePassive3")
    if not meter or not meter:IsMaxed() then
        return false
    end
    meter:Empty()

    local buffSource = script.Name
    local counter = unit:WaitForCounter("SparklePassive1")
    if not counter then
        return
    end
    counter:Fill()

    local attackParams: UnitClass.AttackParams = {
        Damage = 0,
        Range = 0,
        HitboxType = "Full",
        AttackType = "Extra",
        IgnoreTarget = true
    }
    unit:StopAttack()
    unit:QueueAttack("Skill4", attackParams, -2)

    -- Self buff
    local buff = unit:ApplyBuff(unit, {
        Stat = "SPA",
        Type = "Multiply",
        Value = parameters[1] and -(parameters[1] / 100) or -0.1,
        SourceText = "$" .. script.Name
    })
    abilityMaid:Add(buff)

    abilityMaid:Add(counter.Emptied:Connect(function()
        buff:Destroy()
    end))

    -- Other buff
    PassiveUtils:CallOnUnitsInRange(unit, nil, function(otherUnit)
        if otherUnit.SparkleAbilityBuff and next(otherUnit.SparkleAbilityBuff) then
            otherUnit.SparkleAbilityBuff:Destroy()
            otherUnit.SparkleAbilityBuff = nil
        end

        local newBuff = unit:ApplyBuff(otherUnit, {
            Stat = "Damage",
            Type = "Multiply",
            Value = parameters[2] and (parameters[2] / 100) or 0.1,
            SourceText = "$" .. script.Name,
            Duration = parameters[3] or 5
        })
        otherUnit.SparkleAbilityBuff = newBuff
        abilityMaid:Add(newBuff)
    end)
end

return Ability
