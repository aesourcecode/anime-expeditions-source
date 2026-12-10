local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")
local Types = require(ReplicatedStorage.Shared.Types)

local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

--[[
If the same weapon is rolled {1} times in a row:
- Activate Bored Jester

Bored Jester:
- Reduce the Jester Roll timer by {2} seconds
- Increase the current weapon's damage by {3}%
- Prevent the current weapon from being rolled again
]]

return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    local _owner = unit:GetOwner()
    local gameClass: Types.GameClass = unit.GameClass

    local requiredRolls = parameters[1] or 3
    local timerReduction = parameters[2] or 5
    local damageIncrease = unit:GetPassiveValue(parameters, 3, true, 0.5)

    local lastWeapon = nil
    local streak = 0

    maid:Add(unit:GetSignal("RollWeapon"):Connect(function(rolledWeapon)
        if not rolledWeapon then
            return
        end

        if rolledWeapon == lastWeapon then
            streak += 1
        else
            lastWeapon = rolledWeapon
            streak = 1
        end

        if streak < requiredRolls then
            return
        end
        streak = 0

        local transformationMaid: Maid.Class = unit.KiteTransformationMaid
        if not transformationMaid then
            return
        end

        local timer = unit:GetTimer("KitePassive1")
        if timer and next(timer) then
            local baseInterval = timer:GetInterval()
            timer:SetInterval(math.max(baseInterval - timerReduction, 1))

            transformationMaid:Add(function()
                if timer and next(timer) then
                    timer:SetInterval(baseInterval)
                end
            end)
        end

        transformationMaid:Add(unit:ApplyBuff(unit, {
            Stat = "Damage",
            Type = "Multiply",
            Value = damageIncrease,
            SourceText = "$" .. script.Name
        }))

        local weaponIndex = table.find(unit.WeaponList, rolledWeapon)
        if weaponIndex then
            table.remove(unit.WeaponList, weaponIndex)
            transformationMaid:Add(function()
                if not table.find(unit.WeaponList, rolledWeapon) then
                    table.insert(unit.WeaponList, rolledWeapon)
                end
            end)
        end
    end))
end
