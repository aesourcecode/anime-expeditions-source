local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")

local RockLeeKit = require(script.Parent.RockLeeKit)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

--[[
This unit enters the fight with heavy training weights, limiting its potential:
- Increase SPA by +{1}%
]]

-- Disabled by $RockLeePassive2 while Gates 3 & 4 are released
return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    local parameters = parameters or {}
    local spaIncrease = parameters[1] and parameters[1] / 100 or 1

    local spaBuff = unit:ApplyBuff(unit, {
        Stat = "SPA",
        Type = "Multiply",
        Value = spaIncrease,
        SourceText = "$" .. script.Name,
        StackId = RockLeeKit.StackIds.TrainingWeightsSPA
    })
    if spaBuff then
        maid:Add(spaBuff)
    end
end
