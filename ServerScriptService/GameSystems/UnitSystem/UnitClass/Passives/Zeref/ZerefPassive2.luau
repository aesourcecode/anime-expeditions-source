local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")
local Types = require(ReplicatedStorage.Shared.Types)

local PassiveUtils = require(ServerScriptService.GameSystems.UnitSystem.PassiveUtils)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

--[[
    This unit has $BlackMagic meter, starting at 0.
    - When $BlackMagic Meter is increasing this unit will be in "Caring State"
    - When $BlackMagic Meter is decreasing this unit will be in "Cold state"

    Caring state:
    - Every {1} seconds this unit walks increases this meter by {2}
    - Deal {3}% of this unit's current damage in {4}% of his range

    Cold State:
    - Every {5} seconds this unit walks decrease this meter by {6}
    - Deal {7}% of this unit's current damage in {8}% of his range
]]

local function getValues(unit: UnitClass.Class, parameters: {})
    local currentState = unit:GetAttribute("ZerefState")
    local base = {
        Interval = 1,
        Increment = 1,
        DamageMulti = 0.1,
        RangeMulti = 0.1
    }

    if currentState == "Caring" then
        base.Interval = parameters[1] or base.Interval
        base.Increment = parameters[2] or base.Increment
        base.DamageMulti = parameters[3] and parameters[3] / 100 or base.DamageMulti
        base.RangeMulti = parameters[4] and parameters[4] / 100 or base.RangeMulti
    end

    if currentState == "Cold" then
        base.Interval = parameters[5] or base.Interval
        base.Increment = parameters[6] and -parameters[6] or -base.Increment
        base.DamageMulti = parameters[7] and parameters[7] / 100 or base.DamageMulti
        base.RangeMulti = parameters[8] and parameters[8] / 100 or base.RangeMulti
    end

    return base
end

return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    local _owner = unit:GetOwner()
    local gameClass: Types.GameClass = unit.GameClass

    local stateMaid = Maid.new()
    maid:Add(stateMaid)

    local newMeter = unit:GetMeter(script.Name, {
        DisplayName = "Black Magic",
        MaxValue = 100, -- 100
        FillGradient = "ZerefBlack",
        Passive = parameters.Passive
    })
    maid:Add(newMeter)

    local function changeState(newState: string)
        -- Cleanup
        stateMaid:Destroy()

        -- Set new state attribute
        unit:SetAttribute("ZerefState", newState)

        -- Get values
        local newValues = getValues(unit, parameters)

        -- Connect Damage and meter increment. The summon is in the world, so it ticks on
        -- match time
        stateMaid:Add(PassiveUtils:RunInterval(unit, newValues.Interval, function()
            local summon: UnitClass.Enemy = unit:GetMetaValue("ZerefSummon")
            if not summon then
                return
            end

            newMeter:Add(newValues.Increment)

            local range = unit:GetStat("Range") * newValues.RangeMulti
            local damage = unit:GetDamage() * newValues.DamageMulti
            local origin = summon:GetCFrame()

            local isCrit = PassiveUtils:RollCrit(unit)
            local finalDamage = isCrit and unit:GetCritDamage(damage) or damage
            local attakParams = { Damage = finalDamage, AttackType = "Ability", IsCrit = isCrit }
            PassiveUtils:DamageEnemiesFromPosition(unit, range, origin, attakParams)

            local oldRange = summon:GetAttribute("ZerefZone")
            if oldRange ~= range then
                summon:SetAttribute("ZerefZone", range)
            end
        end, unit.MatchTimeManager))
    end

    changeState("Caring")
    maid:Add(newMeter.Maxed:Connect(function()
        changeState("Cold")
    end))

    maid:Add(newMeter.Emptied:Connect(function()
        changeState("Caring")
    end))
end
