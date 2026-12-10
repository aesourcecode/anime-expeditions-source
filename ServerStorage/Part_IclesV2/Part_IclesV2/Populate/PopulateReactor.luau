--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

-- Populate/PopulateReactor: the Reactors section, and the same rows in the Meshes
-- section's Reactor group (BuildPropertiesReactorRows.forPartIcle). (Populate, helpers)
-- -> sets Populate.populateReactors(items) and Populate.populateReacting(items).

-- The runtime (ctx.Part): cuts a selected Reactor's shards ahead.
local Particle = require(script.Parent.Parent.Modules.Part)
local ReactorPieces = require(script.Parent.Parent.Modules.Part.Reactor.Pieces)
local ReactorShards = require(script.Parent.Parent.Modules.Part.Reactor.Shards)
-- The Hit Filter row's summary, as the Events section fills its own.
local EventsPopulate = require(script.Parent.EventsPopulate)

-- The pattern that is cracked ground; GetDataRig.readReacting changes it for an emitted
-- copy, which is never a ground.
local GROUND_PATTERN = "Cracks"
local COPY_PATTERN = "Around hit"

return function(Populate, helpers)
    local UI = helpers.UI
    local readProp = helpers.readProp
    local getCommonFromItems = helpers.getCommonFromItems
    local setInputValue = helpers.setInputValue
    local setInputRange = helpers.setInputRange
    local setToggleState = helpers.setToggleState
    local setToggleMixed = helpers.setToggleMixed
    local getInstancePath = helpers.getInstancePath

    local function picked(item, name)
        local holder = item:FindFirstChild(name)
        if holder and holder:IsA("ObjectValue") then
            return holder.Value
        end
        return nil
    end

    -- The rows a Reactor and a reacting mesh both have: their values and which show.
    -- shownPattern(pattern) is the text the Pattern row shows for a stored pattern.
    local function fillShared(refs, items, shownPattern)
        for _, key in ipairs({ "Hold", "HoldSpread", "Pieces", "MaxPieces", "MaxAirTime", "AfterDelay", "AfterTime" }) do
            local value, mixed = getCommonFromItems(items, function(item)
                return readProp(item, key)
            end)
            setInputValue(refs[key], value, mixed)
        end
        for _, key in ipairs({ "Gravity", "Bounciness", "Friction", "TumbleSpeed" }) do
            local range, mixed = getCommonFromItems(items, function(item)
                return readProp(item, key)
            end)
            setInputRange(refs[key], range, mixed)
        end

        local group, groupMixed = getCommonFromItems(items, function(item)
            return readProp(item, "Group")
        end)
        if refs.Group and refs.Group.input then
            refs.Group.input.Text = groupMixed and "~" or (group or "")
        end

        local after, afterMixed = getCommonFromItems(items, function(item)
            return readProp(item, "After")
        end)
        if refs.After and refs.After.dropdown then
            refs.After.dropdown.Text = afterMixed and "~" or (after or "Stay")
        end
        local breakMode, breakMixed = getCommonFromItems(items, function(item)
            return readProp(item, "Break")
        end)
        if refs.Break and refs.Break.dropdown then
            refs.Break.dropdown.Text = breakMixed and "~" or (breakMode or "None")
        end
        local pattern, patternMixed = getCommonFromItems(items, function(item)
            return shownPattern(readProp(item, "ShardPattern"))
        end)
        if refs.ShardPattern and refs.ShardPattern.dropdown then
            refs.ShardPattern.dropdown.Text = patternMixed and "~" or (pattern or "Even")
        end
        -- Pieces counts blocks as well as shards; only shards have a Pattern.
        local shards = breakMixed or breakMode == "Shards"
        if refs.Pieces and refs.Pieces.row then
            refs.Pieces.row.Visible = shards or breakMode == "Blocks"
        end
        if refs.ShardPattern and refs.ShardPattern.row then
            refs.ShardPattern.row.Visible = shards
        end

        -- Stay has no delay and takes no time.
        local timed = afterMixed or (after ~= nil and after ~= "Stay")
        for _, key in ipairs({ "AfterDelay", "AfterTime" }) do
            if refs[key] and refs[key].row then
                refs[key].row.Visible = timed
            end
        end
    end

    local function asStored(pattern)
        return pattern
    end
    local function asACopyTakesIt(pattern)
        if pattern == GROUND_PATTERN then
            return COPY_PATTERN
        end
        return pattern
    end

    -- The Meshes section's Reactor group: the switch, the rows under it while it is on
    -- (shown when the meshes differ), and the group itself, hidden while every mesh is in
    -- Animate, which never reacts. Called by populateParts on every fill.
    function Populate.populateReacting(items)
        local refs = UI and UI.Part
        local switch = refs and refs.Reacts
        if not switch or not switch.toggle or #items == 0 then
            return
        end

        local reacts, reactsMixed = getCommonFromItems(items, function(item)
            return readProp(item, "Reacts") == true
        end)
        if reactsMixed then
            setToggleMixed(switch.toggle)
        else
            setToggleState(switch.toggle, reacts == true)
        end
        if switch.fields then
            switch.fields.Visible = reactsMixed or reacts == true
        end
        fillShared(refs, items, asACopyTakesIt)

        -- A reacting mesh is judged now (Reactor/Shards.judge), as a selected Reactor is,
        -- so the engine's answer is in before the first Force.
        for _, item in ipairs(items) do
            local template = item:FindFirstChild("RenderTemplate")
            if template and template:IsA("BasePart") and readProp(item, "Reacts") == true then
                for _, part in ipairs(ReactorPieces.parts(template)) do
                    ReactorShards.judge(part)
                end
            end
        end

        -- The group's frame, kept by BuildProperties (W.buildTypeSection's third value).
        local group = UI.MeshGroups and UI.MeshGroups.Reactor
        if group then
            local allAnimate = true
            for _, item in ipairs(items) do
                if item:GetAttribute("EmissionMode") ~= "Animate" then
                    allAnimate = false
                    break
                end
            end
            group.Visible = not allAnimate
        end
    end

    function Populate.populateReactors(items)
        if not UI or not UI.Reactor or #items == 0 then
            return
        end
        local refs = UI.Reactor

        fillShared(refs, items, asStored)
        for _, key in ipairs({ "ScatterCount", "ScatterSpacing", "ScatterSeed" }) do
            local value, mixed = getCommonFromItems(items, function(item)
                return readProp(item, key)
            end)
            setInputValue(refs[key], value, mixed)
        end
        local size, sizeMixed = getCommonFromItems(items, function(item)
            return readProp(item, "ScatterSize")
        end)
        setInputRange(refs.ScatterSize, size, sizeMixed)
        EventsPopulate.populateHitFilter(refs.HitFilter, items)

        -- Shards are cut now and again when a cut setting changes (this runs on both), so
        -- the first Force finds them ready. Nothing happens for a Reactor that does not
        -- break into shards.
        for _, item in ipairs(items) do
            Particle:PrepareReactor(item)
        end

        local collapse, collapseMixed = getCommonFromItems(items, function(item)
            return readProp(item, "Collapse")
        end)
        if refs.Collapse and refs.Collapse.toggle then
            if collapseMixed then
                setToggleMixed(refs.Collapse.toggle)
            else
                setToggleState(refs.Collapse.toggle, collapse ~= false)
            end
        end

        local shape, shapeMixed = getCommonFromItems(items, function(item)
            return readProp(item, "ScatterShape")
        end)
        if refs.ScatterShape and refs.ScatterShape.dropdown then
            refs.ScatterShape.dropdown.Text = shapeMixed and "~" or (shape or "Box")
        end
        local hollow, hollowMixed = getCommonFromItems(items, function(item)
            return readProp(item, "ScatterHollow")
        end)
        setInputValue(refs.ScatterHollow, hollow, hollowMixed)
        if refs.ScatterHollow and refs.ScatterHollow.row then
            refs.ScatterHollow.row.Visible = shapeMixed or shape == "Circle"
        end

        local turn, turnMixed = getCommonFromItems(items, function(item)
            return readProp(item, "ScatterTurn")
        end)
        if refs.ScatterTurn and refs.ScatterTurn.dropdown then
            refs.ScatterTurn.dropdown.Text = turnMixed and "~" or (turn or "Upright")
        end
        -- The first selected Reactor's pick, or what Scatter.fill takes when nothing is
        -- picked.
        local unpicked = { ScatterSource = "its own parts", ScatterRegion = "around it" }
        for key, fallback in pairs(unpicked) do
            if refs[key] and refs[key].label then
                local choice = picked(items[1], key)
                if choice then
                    refs[key].label.Text = getInstancePath(choice)
                else
                    refs[key].label.Text = fallback
                end
            end
        end
    end
end
