local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")
local Types = require(ReplicatedStorage.Shared.Types)

local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

--[[
    When this unit get stunned and if a Mirage Clone exists:
    - Avoid stun
    - Swap position with Mirage Clone
]]

return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    local _owner = unit:GetOwner()
    local gameClass: Types.GameClass = unit.GameClass

    local function findMirage(): UnitClass.Class?
        for _, clone in unit.Clones do
            if clone.IsMirage then
                return clone
            end
        end
    end

    maid:Add(unit.Stunned:Connect(function()
        local mirage = findMirage()
        if not mirage then
            return
        end

        maid:Add(task.defer(function()
            if not unit:IsStunned() then
                return
            end

            local unitCFrame = unit:GetCFrame()
            local mirageCFrame = mirage:GetCFrame()

            unit:CleanseStun()
            unit:SetCFrame(mirageCFrame, true)
            mirage:SetCFrame(unitCFrame, true)
        end))
    end))
end
