--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    The lockout window a blocked account sees (Auth.buildLockoutUI). Owns its ScreenGui so setup()
    and teardown() share one handle.

      require(Lockout)({ Auth = Auth, plugin = pluginn }) (init.server.lua)
        -> { showLockout(authResult, onVerified, onClose), destroyLockout() }
]]

return function(deps)
    local Auth = deps.Auth
    local pluginn = deps.plugin

    local Lockout = {}
    local _lockoutGui = nil

    function Lockout.showLockout(authResult, onVerified, onClose)
        if _lockoutGui then
            _lockoutGui:Destroy()
        end
        _lockoutGui = Auth.buildLockoutUI(authResult, pluginn, function()
            _lockoutGui = nil
            onVerified()
        end, function()
            _lockoutGui = nil
            onClose()
        end)
    end

    -- Teardown: the window goes if it is open.
    function Lockout.destroyLockout()
        if _lockoutGui then
            _lockoutGui:Destroy()
            _lockoutGui = nil
        end
    end

    return Lockout
end
