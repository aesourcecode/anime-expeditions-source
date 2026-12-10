local Maid = require("@packages/Maid")
local TableUtils = require("@game/ReplicatedStorage/Shared/Utils/Table")

local UnitClass = require("@game/ServerScriptService/GameSystems/UnitSystem/UnitClass")
local theNameOfThisEraIsMe = require("./WhitebeardPassive1")

return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    local parameters = parameters or {}
    local chargeTime = parameters[3]
    local stunDuration = parameters[5]

    return theNameOfThisEraIsMe(unit, TableUtils.Merge(parameters, { [5] = chargeTime, [6] = stunDuration }), maid)
end
