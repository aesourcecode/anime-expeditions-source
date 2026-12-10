--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    The Settings panel's toggles (Auto-Update, Snap Panels In View, Console Output, Workspaces), each
    saved as a plugin setting, on by default. (ctx), from QOLWiring.
]]

local WidgetsMod = require(script.Parent.Modules.UIBuilder.Widgets)
local Log = require(script.Parent.Modules.Part.Log)
local Workspaces = require(script.Parent.Modules.Workspaces)

return function(ctx)
    local UI = ctx.UI
    local Connections = ctx.Connections
    local pluginn = ctx.plugin

    -- Reads `settingKey` (on by default), then passes every change to `apply` and the
    -- setting.
    local function wireToggle(toggle, settingKey, apply)
        if not toggle then
            return
        end
        local saved = pluginn:GetSetting(settingKey)
        if saved == nil then
            saved = true
        end
        local on = saved == true
        if apply then
            apply(on)
        end
        toggle:SetAttribute("IsOn", on)
        Connections[settingKey .. "Toggle"] = toggle:GetAttributeChangedSignal("IsOn"):Connect(function()
            local now = toggle:GetAttribute("IsOn") == true
            if apply then
                apply(now)
            end
            pluginn:SetSetting(settingKey, now)
        end)
    end

    -- Off lets panels be parked off-screen (Widgets.resolveOverlap's clamp).
    wireToggle(UI.EdgeSnapToggle, "EdgeSnap", function(on)
        WidgetsMod.EdgeSnapEnabled = on
    end)
    -- Every Log.print and Log.warn of the plugin and the runtime; error() still shows.
    wireToggle(UI.ConsoleOutputToggle, "ConsoleOutput", function(on)
        Log.enabled = on
    end)
    -- OFF brings every overlay the switcher hid back and stops the "/", "=" and "-" keys.
    wireToggle(UI.WorkspacesToggle, "Workspaces", function(on)
        Workspaces.setEnabled(on)
    end)
end
