--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

-- Populate/PopulateForce: (Populate, helpers) -> sets Populate.populateForces(items).
local NUMBER_KEYS = {
    "Rate",
    "Range",
    "Inner",
    "Width",
    "Height",
    "Angle",
    "Falloff",
    "TravelTime",
    "Lift",
    "Spin",
    "Pull",
    "Variation",
    "Turbulence",
    "SizeResponse",
    "Drag",
    "TurbulenceFrequency",
    "AfterDelay",
    "Pieces",
    "PushAlong",
    "PushApart",
    "CutNoise",
    "CutNoiseScale"
}
local RANGE_KEYS = { "Lifetime", "PositionEvenCycle", "RotationEvenCycle" }
local GRAPH_KEYS = { "Strength", "Timescale", "Speed", "AccelStrength", "MotionTurbulence" }
-- Row key -> the property it shows, for the dropdowns of the mesh's Spawn and Motion
-- rows.
local MODE_ROWS = {
    PosMode = "PosMode",
    RotOrder = "RotOrder",
    DirMode = "DirMode",
    DisplacementMode = "DisplacementMode",
    RotMode = "RotMode",
    MoveDirection = "MoveDirection"
}
-- The axis rows: one input for the axes picked on the row, refreshed by the row itself.
local AXIS_ROWS = { "Pos", "Rot", "PosOffset", "RotSpeed" }
-- Row -> the shapes that use it. A row not listed is used by every shape.
local SHAPE_ROWS = {
    Direction = { Cone = true, Linear = true, Vortex = true },
    Width = { Linear = true },
    Height = { Linear = true, Vortex = true },
    Angle = { Cone = true },
    Spin = { Vortex = true },
    Pull = { Vortex = true },
    Cut = { Linear = true },
    PushAlong = { Linear = true },
    PushApart = { Linear = true },
    CutNoise = { Linear = true },
    CutNoiseScale = { Linear = true }
}

return function(Populate, helpers)
    local UI = helpers.UI
    local readProp = helpers.readProp
    local getCommonFromItems = helpers.getCommonFromItems
    local setInputValue = helpers.setInputValue
    local setInputRange = helpers.setInputRange
    local populateGraphInput = helpers.populateGraphInput
    local setToggleState = helpers.setToggleState
    local setToggleMixed = helpers.setToggleMixed
    local setDropdown = helpers.setDropdown
    local setEmitType = helpers.setEmitType
    local setInputVec = helpers.setInputVec
    local getInstancePath = helpers.getInstancePath
    local refreshEvenDots = helpers.refreshEvenDots
    local applyCycleVisibility = helpers.applyCycleVisibility

    -- The mesh's Spawn, Motion and Link rows (BuildPropertiesForce), filled as
    -- populateParts fills them, under the Force's keys.
    local function populateMotion(refs, items)
        for rowKey, property in pairs(MODE_ROWS) do
            setDropdown(refs[rowKey], items, function(item)
                return readProp(item, property)
            end)
        end
        local spread, spreadMixed = getCommonFromItems(items, function(item)
            return readProp(item, "SpreadAngle")
        end)
        setInputVec(refs.SpreadAngle, spread, spreadMixed, 2)
        local acceleration, accelerationMixed = getCommonFromItems(items, function(item)
            return readProp(item, "Acceleration")
        end)
        setInputVec(refs.Acceleration, acceleration, accelerationMixed, 3)

        local reversed, reversedMixed = getCommonFromItems(items, function(item)
            return readProp(item, "InvertMotion")
        end)
        if refs.InvertMotion and refs.InvertMotion.toggle then
            if reversedMixed then
                setToggleMixed(refs.InvertMotion.toggle)
            else
                setToggleState(refs.InvertMotion.toggle, reversed or false)
            end
        end

        local toward = refs.AccelerationTowardsInstance
        if toward and toward.toggle then
            local on, onMixed = getCommonFromItems(items, function(item)
                return readProp(item, "AccelerationTowardsInstance")
            end)
            if onMixed then
                setToggleMixed(toward.toggle)
            else
                setToggleState(toward.toggle, on or false)
            end
            if toward.fields then
                toward.fields.Visible = (not onMixed) and on == true
            end
        end
        if refs.AccelTarget and refs.AccelTarget.label then
            local target, targetMixed = getCommonFromItems(items, Populate.getAccelTarget)
            refs.AccelTarget.label.Text = targetMixed and "~" or getInstancePath(target)
        end

        for _, rowKey in ipairs(AXIS_ROWS) do
            if refs[rowKey] and refs[rowKey].refresh then
                refs[rowKey].refresh()
            end
        end
        refreshEvenDots(refs, "Rot", items)
        refreshEvenDots(refs, "Pos", items)
        applyCycleVisibility(refs, items, readProp)
        helpers.populateLinkRows(refs, items, helpers.linkRowHelpers)
    end

    function Populate.populateForces(items)
        if not UI or not UI.Force or #items == 0 then
            return
        end
        local refs = UI.Force
        setEmitType(refs, items)

        local enabled, enabledMixed = getCommonFromItems(items, function(item)
            return readProp(item, "Enabled")
        end)
        if refs.Enabled and refs.Enabled.toggle then
            if enabledMixed then
                setToggleMixed(refs.Enabled.toggle)
            else
                setToggleState(refs.Enabled.toggle, enabled or false)
            end
        end
        for _, key in ipairs(RANGE_KEYS) do
            local range, rangeMixed = getCommonFromItems(items, function(item)
                return readProp(item, key)
            end)
            setInputRange(refs[key], range, rangeMixed)
        end
        for _, key in ipairs(NUMBER_KEYS) do
            local value, mixed = getCommonFromItems(items, function(item)
                return readProp(item, key)
            end)
            setInputValue(refs[key], value, mixed)
        end
        for _, key in ipairs(GRAPH_KEYS) do
            local graph, graphMixed = getCommonFromItems(items, function(item)
                return readProp(item, key)
            end)
            if graphMixed then
                if refs[key] and refs[key].input then
                    refs[key].input.Text = "~"
                end
            else
                populateGraphInput(refs[key], graph)
            end
        end
        populateMotion(refs, items)

        local group, groupMixed = getCommonFromItems(items, function(item)
            return readProp(item, "Group")
        end)
        if refs.Group and refs.Group.input then
            refs.Group.input.Text = groupMixed and "~" or (group or "")
        end
        setDropdown(refs.Direction, items, function(item)
            return readProp(item, "EmissionDirection")
        end)

        local shape, shapeMixed = getCommonFromItems(items, function(item)
            return readProp(item, "Shape")
        end)
        if refs.Shape and refs.Shape.dropdown then
            refs.Shape.dropdown.Text = shapeMixed and "~" or (shape or "Sphere")
        end
        local actsAs, actsAsMixed = getCommonFromItems(items, function(item)
            return readProp(item, "ActsAs")
        end)
        if refs.ActsAs and refs.ActsAs.dropdown then
            refs.ActsAs.dropdown.Text = actsAsMixed and "~" or (actsAs or "Impulse")
        end
        local after, afterMixed = getCommonFromItems(items, function(item)
            return readProp(item, "After")
        end)
        if refs.After and refs.After.dropdown then
            refs.After.dropdown.Text = afterMixed and "~" or (after or "Reactor's")
        end
        local cut, cutMixed = getCommonFromItems(items, function(item)
            return readProp(item, "Cut")
        end)
        if refs.Cut and refs.Cut.dropdown then
            refs.Cut.dropdown.Text = cutMixed and "~" or (cut or "Off")
        end

        -- A row shows when the shape uses it; with several shapes selected every row
        -- shows.
        for key, shapes in pairs(SHAPE_ROWS) do
            if refs[key] and refs[key].row then
                refs[key].row.Visible = shapeMixed or shapes[shape or "Sphere"] == true
            end
        end
        -- Only a Continuous force has gusts. Lifetime always shows: it is the length of a
        -- Continuous force and of an Impulse that travels, which any Motion or Link row
        -- can make it.
        if refs.Turbulence and refs.Turbulence.row then
            refs.Turbulence.row.Visible = actsAsMixed or actsAs == "Continuous"
        end
        -- Lift angles an Impulse's kick and is a Vortex's share along its axis; no other
        -- flow uses it.
        if refs.Lift and refs.Lift.row then
            refs.Lift.row.Visible = actsAsMixed or shapeMixed or actsAs ~= "Continuous" or shape == "Vortex"
        end
    end
end
