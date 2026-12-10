local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")
local Types = require(ReplicatedStorage.Shared.Types)

local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

--[[
    This unit has a meter
    On hit and when buffing a unit:

    - Gain {1} meter (Capacity: {2})
    Once meter is filled, can use $SparkleAbility1
]]

return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    local _owner = unit:GetOwner()
    local gameClass: Types.GameClass = unit.GameClass

    local meterGain = parameters[1] or 1
    local meterCap = parameters[2] or 10

    local newMeter = unit:GetMeter(script.Name, {
        DisplayName = "Showtime Meter",
        MaxValue = meterCap,
        FillGradient = "KitsuneRed",
        Passive = parameters.Passive,
        Hidden = true
    })
    maid:Add(newMeter)

    maid:Add(unit.AttackStarted:Connect(function()
        newMeter:Add(meterGain)
    end :: UnitClass.AttackListener))

    maid:Add(unit:GetSignal("Passive1BuffApplied"):Connect(function()
        newMeter:Add(meterGain)
    end))
end
