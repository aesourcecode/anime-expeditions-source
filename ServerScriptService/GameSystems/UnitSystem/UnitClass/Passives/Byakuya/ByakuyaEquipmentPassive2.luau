local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")

local ByakuyaPassive2 = require(script.Parent.ByakuyaPassive2)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

--[[
When this unit attacks an enemy afflicted with $Dismember, gains:

- +{1}% Damage
- +{2}% Range

If $Dismember was applied by a $BleachCategory unit, instead gains:

- +{3}% Damage
- +{4}% Range
]]

return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    return ByakuyaPassive2(unit, parameters, maid, script.Name)
end
