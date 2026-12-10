local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")
local Types = require(ReplicatedStorage.Shared.Types)

local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

--[[
    Increase unit damage by {1}% whilst $transformed.
]]

return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    local _owner = unit:GetOwner()
    local gameClass: Types.GameClass = unit.GameClass

    local damageMulti = parameters[1] and parameters[1] / 100 or 0.1
    local buff = nil

    maid:Add(unit.Transformed:Connect(function(transformationName)
        if buff and next(buff) and not transformationName then
            buff:Destroy()
            buff = nil
            return
        end

        if not buff or not next(buff) then
            buff = unit:ApplyBuff(unit, {
                Stat = "Damage",
                Type = "Multiply",
                Value = damageMulti,
                SourceText = "$" .. script.Name
            })
            maid:Add(buff)
        end
    end))
end
