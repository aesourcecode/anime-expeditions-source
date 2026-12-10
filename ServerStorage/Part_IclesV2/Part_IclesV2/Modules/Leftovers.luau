--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    Leftovers  -  removes what a plugin instance that ended without its teardown left behind.
    Studio aborts a plugin.Unloading handler at its first yield, and with deferred signals may not
    run it at all, so a reloaded plugin can leave unsaved helpers for the next one to clear.
      Leftovers.sweep(camera, guiHost) -> how many were removed
    setup (init.server.lua) calls it before it builds anything. It removes the viewport helper
    folders under the camera (ForceGizmo, MotionPreview) and the texture pin guis in the gui host
    (Part/TexturePin). A runtime required from the command bar loses its pins.
    Mutates: unsaved instances of those classes and names only. A saved one is somebody else's.
]]

local Leftovers = {}

local HELPER_FOLDERS = { ForceGizmo = true, MotionPreview = true }
local PIN_GUI = "PartIclesTexturePin"

-- Destroys the unsaved children of `parent` that `isOurs` picks; returns how many.
local function removeFrom(parent, isOurs)
    if not parent then
        return 0
    end
    local removed = 0
    for _, child in ipairs(parent:GetChildren()) do
        if not child.Archivable and isOurs(child) then
            child:Destroy()
            removed += 1
        end
    end
    return removed
end

function Leftovers.sweep(camera, guiHost)
    local folders = removeFrom(camera, function(child)
        return child:IsA("Folder") and HELPER_FOLDERS[child.Name] == true
    end)
    local guis = removeFrom(guiHost, function(child)
        return child:IsA("ScreenGui") and child.Name == PIN_GUI
    end)
    return folders + guis
end

return Leftovers
