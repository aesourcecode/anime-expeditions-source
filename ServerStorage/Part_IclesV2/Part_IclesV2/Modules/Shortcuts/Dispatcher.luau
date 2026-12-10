--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    Dispatcher  -  ShortcutKey shared dispatch

    The one path from a shortcut to its action's handler (Runtime calls it). Runs implemented
    actions only, and drops a repeat within 50 ms, of the same action or any, in case a key repeat
    gets through Runtime's focus gates.
      create(ctx) -> {dispatch(actionId)}; Bootstrap keeps it on ctx.ShortcutsDispatcher.
]]

local Log = require(script.Parent.Parent.Part.Log)

local Dispatcher = {}

local DEDUP_WINDOW = 0.05

function Dispatcher.create(ctx)
    local self = {}
    local _lastFire = {} -- per actionId
    -- nil, not 0, so the first dispatch is not dropped while os.clock() is under the
    -- window.
    local _lastAnyFire = nil -- across actions

    function self.dispatch(actionId)
        if type(actionId) ~= "string" or actionId == "" then
            return
        end
        local Actions = ctx.Actions
        local def = Actions and Actions[actionId]
        -- Stub actions never run, whatever the caller checked.
        if not def or def.implemented ~= true then
            return
        end
        local now = os.clock()
        local last = _lastFire[actionId]
        if last and (now - last) < DEDUP_WINDOW then
            return
        end
        if _lastAnyFire and (now - _lastAnyFire) < DEDUP_WINDOW then
            return
        end
        _lastFire[actionId] = now
        _lastAnyFire = now
        local ok, err = pcall(def.handler, ctx)
        if not ok then
            Log.warn(("[Part-Icles Shortcuts] handler error for %q: %s"):format(actionId, tostring(err)))
        end
    end

    return self
end

return Dispatcher
