--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    Shortcuts  -  Part-Icles V5 ShortcutKey System

    Keyboard shortcuts for plugin actions, bound in the Settings panel's Shortcuts page.
      Bindings: the stored settings and their checks (leader key, combos; a modifier alone is refused).
      Wiring: the Shortcuts panel and its key capture, require(Wiring)(deps).
      Bootstrap: attach(deps) wires the panel buttons, loads the settings, starts Runtime.
      Runtime: start(deps) -> {stop}; matches key presses to actions.
      Dispatcher: runs an action once per press.
      PluginActions: a no-op; Studio PluginActions would get around the leader key.
    Mac labels (Cmd for Meta) follow the plugin setting DisplayCmdAsMeta, read when the panel opens;
    it has no panel toggle:
      plugin:SetSetting("DisplayCmdAsMeta", true)
]]

-- Yields between requires so the submodules start across frames, not in one.
local Bindings = require(script.Bindings)
task.wait()
local Wiring = require(script.Wiring)
task.wait()
local Bootstrap = require(script.Bootstrap)
task.wait()
local Runtime = require(script.Runtime)
task.wait()
local PluginActions = require(script.PluginActions)
task.wait()
local Dispatcher = require(script.Dispatcher)
task.wait()

return {
    Bindings = Bindings,
    Wiring = Wiring,
    Bootstrap = Bootstrap,
    Runtime = Runtime,
    PluginActions = PluginActions,
    Dispatcher = Dispatcher
}
