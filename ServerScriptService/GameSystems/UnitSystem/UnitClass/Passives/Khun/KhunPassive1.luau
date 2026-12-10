local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")
local Types = require(ReplicatedStorage.Shared.Types)

local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

--[[
    Every {1} seconds:
    - Gain {2} ability charge (Capacity: {3})
    $KhunCubes will deal {4}% of this unit's current damage per attack
]]

return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    local _owner = unit:GetOwner()
    local gameClass: Types.GameClass = unit.GameClass

    local interval = parameters[1] or 5
    local increment = parameters[2] or 1
    local chargeCapacity = parameters[3] or 10

    local newMeter = unit:GetMeter(script.Name, {
        DisplayName = "Ability Charges",
        MaxValue = chargeCapacity,
        FillGradient = "Blue",
        Passive = parameters.Passive
    })
    maid:Add(newMeter)

    local newTimer = unit:GetTimer(script.Name, {
        Interval = interval,
        FillGradient = "Blue",
        Passive = parameters.Passive
    })
    maid:Add(newTimer)

    maid:Add(newTimer.Ticked:Connect(function()
        newMeter:Add(increment)
    end))

    maid:Add(newMeter.Changed:Connect(function()
        if newMeter:IsMaxed() then
            newTimer:Pause()
        elseif newTimer:IsPaused() then
            newTimer:Resume()
        end
    end))
end
