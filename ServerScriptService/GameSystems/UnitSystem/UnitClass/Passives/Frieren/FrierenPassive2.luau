local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")
local Types = require(ReplicatedStorage.Shared.Types)

local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

--[[
    On Charge Reset:
    - Increase $FrierenPassive3 damage by {1}% (Capacity: {2})
]]

return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    local thread = task.spawn(function()
        local _owner = unit:GetOwner()
        local gameClass: Types.GameClass = unit.GameClass

        local bonusDamage = parameters[1] and parameters[1] / 100 or 0.1
        local maxCapacity = parameters[2] or 3

        local meter = unit:WaitForMeter("FrierenPassive1")
        local overchargeMeter = unit:GetMeter(script.Name, {
            MaxValue = maxCapacity,
            FillGradient = "Cyan",
            Passive = parameters.Passive
        }) -- stinky
        maid:Add(overchargeMeter)

        maid:Add(unit.AttributeChanged:Connect(function(attribute: string, value: number)
            if attribute ~= "FrierenPassive2CapacityOverride" then
                return
            end
            overchargeMeter:SetMax(value or maxCapacity)
        end))

        maid:Add(meter.Emptied:Connect(function()
            if overchargeMeter:GetValue() >= overchargeMeter:GetMaxValue() then
                return
            end
            overchargeMeter:Add(1)

            local buff = 1 + (overchargeMeter:GetValue() * bonusDamage)
            unit:SetAttribute("OverchargeMulti", buff)
        end))
    end)
    maid:Add(thread)
end
