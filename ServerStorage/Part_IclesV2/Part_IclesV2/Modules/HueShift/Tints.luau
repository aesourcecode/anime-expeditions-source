--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    HueShift/Tints  -  the colours of a selection that are not type properties, as a flat list the
    Hue tool can shift and put back:
      - a transformed Part's decal layers (each Decal / Texture in its RenderTemplate): the LayerColor
        graph when it has one, and its Color3 (Part/DecalLayers reads the graph, else the Color3)
      - plain Highlights (never transformed): FillColor and OutlineColor, selected or anywhere under
        a transformed item
      Tints.collect(items, highlights) -> tints
      Tints.apply(tints, shiftSequence, shiftColor)   writes every tint shifted from its original
      Tints.restore(tints)                            writes the originals back
    A tint is { instance, attribute | property, original, mayAddPoints }.
    Mutates the LIVE decals and Highlights (a RenderTemplate is the item's source, not a clone).
    A Highlight under a nested transformed item is left to that item's own entry.
]]

local TypeRegistry = require(script.Parent.Parent.Part.TypeRegistry)

local TEMPLATE_NAME = "RenderTemplate"
local LAYER_COLOR = "LayerColor"
-- Bezier handles of a layer graph are stored on its decal, as the graph is
-- (PopulateDecals); a colour that has them keeps its keypoints, because handles are
-- indexed by keypoint.
local LAYER_COLOR_HANDLES = LAYER_COLOR .. "_BezierHandles"

local Tints = {}

local function isPlainHighlight(instance)
    return instance:IsA("Highlight") and instance:FindFirstChild(TypeRegistry.CONFIG_NAME) == nil
end

local function addHighlight(tints, seen, highlight)
    if seen[highlight] then
        return
    end
    seen[highlight] = true
    table.insert(tints, { instance = highlight, property = "FillColor", original = highlight.FillColor })
    table.insert(tints, { instance = highlight, property = "OutlineColor", original = highlight.OutlineColor })
end

-- Plain Highlights anywhere under `parent`, without entering a nested transformed item.
local function addHighlightsUnder(tints, seen, parent)
    for _, child in ipairs(parent:GetChildren()) do
        if child:GetAttribute("Transformed") then
            continue
        end
        if isPlainHighlight(child) then
            addHighlight(tints, seen, child)
        end
        addHighlightsUnder(tints, seen, child)
    end
end

local function addDecalLayers(tints, item, template)
    for _, child in ipairs(template:GetChildren()) do
        if child:IsA("Decal") or child:IsA("Texture") then
            local graph = child:GetAttribute(LAYER_COLOR)
            if typeof(graph) == "ColorSequence" then
                local hasHandles = child:GetAttribute(LAYER_COLOR_HANDLES) ~= nil
                table.insert(tints, {
                    instance = child,
                    attribute = LAYER_COLOR,
                    original = graph,
                    mayAddPoints = not hasHandles
                })
            end
            table.insert(tints, { instance = child, property = "Color3", original = child.Color3 })
        end
    end
end

function Tints.collect(items, highlights)
    local tints = {}
    local seen = {}
    for _, item in ipairs(items) do
        local template = item:FindFirstChild(TEMPLATE_NAME)
        if template and item:IsA("BasePart") then
            addDecalLayers(tints, item, template)
        end
        addHighlightsUnder(tints, seen, item)
    end
    for _, highlight in ipairs(highlights) do
        if isPlainHighlight(highlight) then
            addHighlight(tints, seen, highlight)
        end
    end
    return tints
end

local function write(tint, value)
    local instance = tint.instance
    if not instance.Parent then
        return
    end
    if tint.attribute then
        instance:SetAttribute(tint.attribute, value)
    else
        instance[tint.property] = value
    end
end

function Tints.apply(tints, shiftSequence, shiftColor)
    for _, tint in ipairs(tints) do
        if tint.attribute then
            write(tint, shiftSequence(tint.original, tint.mayAddPoints))
        else
            write(tint, shiftColor(tint.original))
        end
    end
end

function Tints.restore(tints)
    for _, tint in ipairs(tints) do
        write(tint, tint.original)
    end
end

return Tints
