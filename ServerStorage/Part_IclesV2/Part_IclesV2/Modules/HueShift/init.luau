--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    HueShift  -  the Hue tool's work: turns the hue and shifts saturation and value of every colour of
    a snapshotted selection (hue in turns -0.5..0.5, saturation and value -1..1; maths in ColorMath).
      shiftColorSequence(sequence, hue, saturation, value, mayAddPoints) -> ColorSequence
      shiftColor(color, hue, saturation, value) -> Color3
      applyToSnapshots / applyToBlender(snapshots, hue, saturation, value)
      snapshotTints(items, highlights) -> tints; applyToTints(tints, hue, saturation, value); restoreTints(tints)
    Mutates the LIVE items, always from the snapshot's colours. QOL takes and restores the snapshots,
    QOLWiring the tints. A colour gains keypoints where its blend would drift, up to 20; Blender
    states keep theirs, as blending two states merges their times (Graph.BlendColorGraphWithTime)
    within those 20. Requires TypeRegistry and ColorMath only.
]]

local TypeRegistry = require(script.Parent.Part.TypeRegistry)
local ColorMath = require(script.ColorMath)
local Tints = require(script.Tints)

-- ColorSequence.new throws above this many keypoints.
local MOST_KEYPOINTS = 20

local HueShift = {}

function HueShift.shiftColorSequence(sequence, hue, saturation, value, mayAddPoints)
    if typeof(sequence) ~= "ColorSequence" then
        return sequence
    end
    local keypoints = sequence.Keypoints
    local points = table.create(#keypoints)
    for index, keypoint in ipairs(keypoints) do
        local color = keypoint.Value
        points[index] = { keypoint.Time, color.R, color.G, color.B }
    end

    local most = mayAddPoints and MOST_KEYPOINTS or #points
    local shifted = ColorMath.shiftGradient(points, hue, saturation, value, most)
    local result = table.create(#shifted)
    for index, point in ipairs(shifted) do
        result[index] = ColorSequenceKeypoint.new(point[1], Color3.new(point[2], point[3], point[4]))
    end
    return ColorSequence.new(result)
end

function HueShift.shiftColor(color, hue, saturation, value)
    return Color3.new(ColorMath.shift(color.R, color.G, color.B, hue, saturation, value))
end

-- A colour whose keypoints carry bezier handles keeps its keypoints: the handles are
-- stored by keypoint index.
local function hasHandles(snapshot, propertyName)
    local handles = snapshot._bezierHandles
    return handles ~= nil and handles[propertyName .. "_BezierHandles"] ~= nil
end

function HueShift.applyToSnapshots(snapshots, hue, saturation, value)
    for item, snapshot in pairs(snapshots) do
        if not item.Parent then
            continue
        end
        if item:IsA("ParticleEmitter") then
            local original = snapshot._peColor
            if typeof(original) == "ColorSequence" then
                local mayAdd = not hasHandles(snapshot, "Color")
                pcall(function()
                    item.Color = HueShift.shiftColorSequence(original, hue, saturation, value, mayAdd)
                end)
            end
        else
            -- Every ColorSequence of the snapshot is shifted, whatever the property is
            -- called: Color, TintColor, FillColor, ImageColor3 and the rest, with no list
            -- to keep in step.
            for propertyName, original in pairs(snapshot) do
                if typeof(original) == "ColorSequence" then
                    local mayAdd = not hasHandles(snapshot, propertyName)
                    TypeRegistry.write(
                        item,
                        propertyName,
                        HueShift.shiftColorSequence(original, hue, saturation, value, mayAdd)
                    )
                end
            end
        end
    end
end

function HueShift.applyToBlender(blenderSnapshots, hue, saturation, value)
    for _, states in pairs(blenderSnapshots) do
        for _, state in ipairs(states) do
            if state.config and state.config.Parent then
                pcall(function()
                    state.config:SetAttribute(
                        "Color",
                        HueShift.shiftColorSequence(state.origColor, hue, saturation, value, false)
                    )
                end)
            end
        end
    end
end

HueShift.snapshotTints = Tints.collect
HueShift.restoreTints = Tints.restore

function HueShift.applyToTints(tints, hue, saturation, value)
    Tints.apply(tints, function(sequence, mayAddPoints)
        return HueShift.shiftColorSequence(sequence, hue, saturation, value, mayAddPoints)
    end, function(color)
        return HueShift.shiftColor(color, hue, saturation, value)
    end)
end

return HueShift
