--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    ColorPicker/EffectColors  -  the colours already used around what a pick is for (the picker's
    "In this effect" row), so a colour is matched across emitters with one press.
      EffectColors.of(items, limit) -> { Color3 }: every Color3 and ColorSequence setting of each item
        and the part-icles beside it (its parent's configs), and a directly edited Trail's or Beam's
        Color; unique by hex, in order found, at most `limit` (EffectColors.MOST). A parent that is the
        Workspace or a service gives only the item's own colours.
    QueryDescendants finds the configs, so a big model costs one query, not a walk.
]]

local ColorMath = require(script.Parent.Parent.UIBuilder.ThemeModes.ColorMath)

local EffectColors = {}
EffectColors.MOST = 10

local CONFIG = "PartIcleProperties"

local function collect(found, seen, value, limit)
    local function add(color)
        if #found >= limit then
            return
        end
        local hex = ColorMath.toHex(color)
        if not seen[hex] then
            seen[hex] = true
            table.insert(found, color)
        end
    end
    if typeof(value) == "Color3" then
        add(value)
    elseif typeof(value) == "ColorSequence" then
        for _, keypoint in ipairs(value.Keypoints) do
            add(keypoint.Value)
        end
    end
end

-- An item's own colours: its config's settings, or a Trail's / Beam's Color edited
-- directly.
local function colorsOf(item, found, seen, limit)
    local config = item:FindFirstChild(CONFIG)
    if config then
        for _, value in pairs(config:GetAttributes()) do
            collect(found, seen, value, limit)
        end
    elseif item:IsA("Trail") or item:IsA("Beam") then
        collect(found, seen, item.Color, limit)
    end
end

-- The instance whose part-icles make an item's effect: its parent, unless that is the
-- Workspace or another service (its parent is the place).
local function effectOf(item)
    local parent = item.Parent
    if not parent or (parent.Parent and parent.Parent:IsA("DataModel")) then
        return nil
    end
    return parent
end

function EffectColors.of(items, limit)
    local found, seen = {}, {}
    local visited = {}
    for _, item in ipairs(items) do
        if not visited[item] then
            visited[item] = true
            colorsOf(item, found, seen, limit)
        end
    end
    for _, item in ipairs(items) do
        local effect = effectOf(item)
        if effect and not visited[effect] then
            visited[effect] = true
            for _, config in ipairs(effect:QueryDescendants("Configuration")) do
                if #found >= limit then
                    break
                end
                local owner = config.Parent
                if config.Name == CONFIG and owner and not visited[owner] then
                    visited[owner] = true
                    colorsOf(owner, found, seen, limit)
                end
            end
        end
        if #found >= limit then
            break
        end
    end
    return found
end

return EffectColors
