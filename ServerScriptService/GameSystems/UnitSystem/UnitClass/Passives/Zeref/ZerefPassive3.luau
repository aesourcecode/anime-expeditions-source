local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")
local Types = require(ReplicatedStorage.Shared.Types)

local PassiveUtils = require(ServerScriptService.GameSystems.UnitSystem.PassiveUtils)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

--[[
    If this unit changes State:
    - Increase Critical Chance by {1}% (Capacity: {2}%)
]]

return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    local _owner = unit:GetOwner()
    local gameClass: Types.GameClass = unit.GameClass

    local critIncrease = parameters[1] or 1
    local critCap = parameters[2] or 10

    local stateCount = 0
    local currentBuff: UnitClass.Buff? = nil
    local oldState = unit:GetAttribute("ZerefState")

    local function updateBuff()
        local newValue = math.min(critIncrease * stateCount, critCap)

        if not currentBuff and newValue > 0 then
            currentBuff = unit:ApplyBuff(unit, {
                Stat = "CritChance",
                Type = "Add",
                Value = newValue,
                SourceText = "$" .. script.Name
            })
            maid:Add(currentBuff)
            return
        end

        if currentBuff and currentBuff:GetValue() ~= newValue then
            currentBuff:SetValue(newValue)
            return
        end
    end

    maid:Add(PassiveUtils:OnAttributeChanged(unit, "ZerefState", function()
        local newState = unit:GetAttribute("ZerefState")

        if newState == nil or oldState == newState then
            return
        end

        if oldState ~= nil then
            stateCount += 1
            updateBuff()
        end

        oldState = newState
    end))
end
