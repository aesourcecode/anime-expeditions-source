local PassiveUtils = require("@game/ServerScriptService/GameSystems/UnitSystem/PassiveUtils")
local UnitClass = require("@game/ServerScriptService/GameSystems/UnitSystem/UnitClass")

local WhitebeardKit = {}

local rageTargets: { [UnitClass.Class]: UnitClass.Class } = setmetatable({}, { __mode = "kv" }) :: any

function WhitebeardKit.SetRageTarget(unit: UnitClass.Class, rageTarget: UnitClass.Class?)
    rageTargets[unit] = rageTarget
end

function WhitebeardKit.GetRageTarget(unit: UnitClass.Class): UnitClass.Class?
    local rageTarget = rageTargets[unit]
    if PassiveUtils:IsValidUnit(rageTarget) and not rageTarget.IsDestroying then
        return rageTarget
    end
    return nil
end

return WhitebeardKit
