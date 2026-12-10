local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")

local AlucardPassive2 = require(script.Parent.AlucardPassive2)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

--[[
Humanity's Trump Card

All $Bleed and $Bleed​-related $PathTraps that exist in this unit's range have their
source changed to this unit. All $Bleed that is sourced from this unit is enhanced,
increasing its damage factor by {1}%, and cannot be affected by other units.

All $Bleed​-related $Path Traps in this unit's range have their properties enhanced:
- Radius increased by {2}%
- Duration increased by {3}s
- Damage increased by {4}%

On attacking an enemy afflicted with $Bleed:
- This unit will consume all $Bleed stacks, increasing their tick rate to instantly
  complete
- If this unit consumes $Bleed stacks, for both this unit and the unit whom originally
  applied the stack, +{5}% Damage

Replaces $AlucardPassive2 (10% factor, +45% Damage)
]]

local DEFAULT_PARAMETERS = { 10, 25, 2, 25, 45 }

return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    -- Per value, since a parameters table is always passed (missing sheet values fall
    -- back to these, not $AlucardPassive2's)
    local parameters = table.clone(parameters or {})
    for index, value in DEFAULT_PARAMETERS do
        if parameters[index] == nil then
            parameters[index] = value
        end
    end
    return AlucardPassive2(unit, parameters, maid, script.Name)
end
