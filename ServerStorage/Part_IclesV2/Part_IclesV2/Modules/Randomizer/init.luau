--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    Rolls random values for the selected items' properties, previews them, then applies or reverts.
      Rules: bounds per property and a generator per value type.
      Writer: writes one rolled value to an item.
      Cancel: reverts only the properties the Randomizer wrote.
      Wiring: the panel's state machine, a factory Bootstrap calls with its deps.
      Bootstrap: attach(deps) wires the toolbar and panel buttons.
]]

-- Yields between requires so the submodules start across frames, not in one.
local Rules = require(script.RandomizerRules)
task.wait()
local Writer = require(script.RandomizerWriter)
task.wait()
local Cancel = require(script.Cancel)
task.wait()
local Wiring = require(script.RandomizerWiring)
task.wait()
local Bootstrap = require(script.Bootstrap)
task.wait()

return {
    Rules = Rules,
    Writer = Writer,
    Cancel = Cancel,
    Wiring = Wiring,
    Bootstrap = Bootstrap
}
