local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")

local AlucardPassive3 = require(script.Parent.AlucardPassive3)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

--[[
The Ultimate Undead: This unit can regenerate from any Status Effect and Debuff,
decreasing their duration by {1}%. This unit has built-in access to Unit Moving. On usage:
- Transform into mist, instantly relocating to the selected position
- Disable Unit Moving for {2} seconds

For Path Summons created by this unit, spawn at the end of its range. When this unit gets
a kill:
- Summon a Vampire for {3}% of this unit's damage (Cap: {4}) If this unit gets a takedown
  instead:
- Summon a Ghoul for {5}% of this unit's damage (Cap: {6})

Uncleansable stuns (e.g. Rock Lee's exhaustion) aren't reduced. Unit Moving is blocked in
Tournament and Tower of God. Vampires and Ghouls have Health equal to their Damage and
standard summon speed; nothing spawns while that summon type is at its cap.

Replaces $AlucardPassive3 (Vampire 50% / Cap 4, Ghoul 15% / Cap 12)
]]

local DEFAULT_PARAMETERS = { 99, 7, 50, 4, 15, 12 }

return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    -- Per value, since a parameters table is always passed (missing sheet values fall
    -- back to these, not $AlucardPassive3's)
    local parameters = table.clone(parameters or {})
    for index, value in DEFAULT_PARAMETERS do
        if parameters[index] == nil then
            parameters[index] = value
        end
    end
    return AlucardPassive3(unit, parameters, maid, script.Name)
end
