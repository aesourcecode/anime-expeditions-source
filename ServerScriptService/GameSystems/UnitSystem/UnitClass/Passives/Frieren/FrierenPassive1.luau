local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")
local Types = require(ReplicatedStorage.Shared.Types)

local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

--[[
    On Attack:
    - Gain {1} Arcane Charge. (Capacity: {2})
    - Charges reset after exceeding capacity
]]

return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    local thread = task.spawn(function()
        local _owner = unit:GetOwner()
        local gameClass: Types.GameClass = unit.GameClass

        local chargesPerAttack = parameters[1] or 1
        local maxCapacity = parameters[2] or 15

        local newMeter = unit:GetMeter(script.Name, {
            MaxValue = maxCapacity, -- 100
            FillGradient = "Cyan",
            Passive = parameters.Passive
        })
        maid:Add(newMeter)

        maid:Add(unit.AttackEnded:Connect(function(skillName, attackType)
            if attackType ~= "Default" then
                return
            end
            newMeter:Add(chargesPerAttack)
        end :: UnitClass.AttackListener))

        maid:Add(newMeter.Maxed:Connect(function()
            newMeter:Empty()
        end))
    end)
    maid:Add(thread)
end
