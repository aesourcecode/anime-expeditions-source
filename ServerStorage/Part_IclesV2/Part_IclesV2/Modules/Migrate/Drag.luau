--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    Migrate/Drag  -  moves an item's Drag from the plugin's first drag model to Roblox's
    (Part/DragModel) without changing how it moves: the number is rewritten (1 becomes 1.4427) and
    the config is marked, after which the runtime reads it the Roblox way.
      Drag.needs(item) -> boolean     an unmarked item whose drag is not 0: what Fix reports
      Drag.migrate(item) -> boolean   converts and marks; true when anything was written
    An unmarked item with no drag is marked silently; a marked item is never converted again.
    Mutates the LIVE item's config. Mesh Parts, Attachments and Models store "Drag", image particles
    "ImgDrag"; Lightning's and Rope's "Drag" is damping and is left alone.
]]

local DragModel = require(script.Parent.Parent.Part.DragModel)

local DRAG_KEYS = { "Drag", "ImgDrag" }
local CONFIG_NAME = "PartIcleProperties"

local Drag = {}

-- The config whose drag is particle drag, or nil.
local function particleConfig(item)
    if item:GetAttribute("IsLightning") or item:GetAttribute("IsRope") then
        return nil
    end
    return item:FindFirstChild(CONFIG_NAME)
end

function Drag.needs(item)
    local config = particleConfig(item)
    if not config or DragModel.isRoblox(config) then
        return false
    end
    for _, key in ipairs(DRAG_KEYS) do
        local drag = config:GetAttribute(key)
        if type(drag) == "number" and drag ~= 0 then
            return true
        end
    end
    return false
end

function Drag.migrate(item)
    local config = particleConfig(item)
    if not config or DragModel.isRoblox(config) then
        return false
    end
    for _, key in ipairs(DRAG_KEYS) do
        local drag = config:GetAttribute(key)
        if type(drag) == "number" and drag ~= 0 then
            config:SetAttribute(key, DragModel.toRoblox(drag))
        end
    end
    DragModel.mark(config)
    return true
end

return Drag
