local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")
local Types = require(ReplicatedStorage.Shared.Types)

local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

--[[
    Everytime this unit crit, decrease SPA by {1}% for {2} sec (Cap of {3}%).
]]

return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    local _owner = unit:GetOwner()
    local gameClass: Types.GameClass = unit.GameClass

    local spaBuff = parameters[1] and parameters[1] / 100 or 0.1
    local spaBuffCap = parameters[3] and parameters[3] / 100 or 0.3
    local buffDuration = parameters[2] or 1

    local activeBuffs = {}

    maid:Add(unit.AttackStarted:Connect(function(skillName, attackType, attackInfo)
        local isCrit = attackInfo.IsCrit
        if not isCrit then
            return
        end
        if #activeBuffs * spaBuff >= spaBuffCap then
            return
        end

        local newBuff = unit:ApplyBuff(unit, {
            Stat = "SPA",
            Value = -spaBuff,
            Duration = buffDuration,
            SourceText = "$" .. script.Name
        })
        table.insert(activeBuffs, newBuff)
        maid:Add(newBuff)

        newBuff.Maid:Add(function()
            local index = table.find(activeBuffs, newBuff)
            if index then
                table.remove(activeBuffs, index)
            end
        end)
    end))
end
