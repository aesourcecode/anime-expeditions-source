--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

-- Populate/PopulateSound: (Populate, helpers) -> sets Populate.populateSounds(items).
return function(Populate, helpers)
    local UI = helpers.UI
    local readProp = helpers.readProp
    local getCommonFromItems = helpers.getCommonFromItems
    local setInputValue = helpers.setInputValue
    local setInputRange = helpers.setInputRange
    local populateGraphInput = helpers.populateGraphInput
    local setToggleState = helpers.setToggleState
    local setToggleMixed = helpers.setToggleMixed
    local getInstancePath = helpers.getInstancePath
    local getEmitParent = helpers.getEmitParent
    local EventsPopulate = helpers.EventsPopulate
    local evHelpers = helpers.evHelpers
    local setEmitType = helpers.setEmitType

    local function populateToggle(ref, items, key)
        if not ref or not ref.toggle then
            return
        end
        local value, mixed = getCommonFromItems(items, function(it)
            return readProp(it, key)
        end)
        if mixed then
            setToggleMixed(ref.toggle)
        else
            setToggleState(ref.toggle, value == true)
        end
    end

    function Populate.populateSounds(items)
        if not UI or not UI.Sound or #items == 0 then
            return
        end
        local SND = UI.Sound
        setEmitType(SND, items)

        for _, k in ipairs({ "Volume", "PlaybackSpeed", "Timescale" }) do
            local gv, gm = getCommonFromItems(items, function(it)
                return readProp(it, k)
            end)
            if gm then
                if SND[k] and SND[k].input then
                    SND[k].input.Text = "~"
                end
            else
                populateGraphInput(SND[k], gv)
            end
        end

        local lt, ltV = getCommonFromItems(items, function(it)
            return readProp(it, "Lifetime")
        end)
        setInputRange(SND.Lifetime, lt, ltV)
        for _, key in ipairs({ "Rate", "StartOffset", "RollOffMin", "RollOffMax" }) do
            local v, vV = getCommonFromItems(items, function(it)
                return readProp(it, key)
            end)
            setInputValue(SND[key], v, vV)
        end
        local kf, kfV = getCommonFromItems(items, function(it)
            return readProp(it, "TotalKeyFrames")
        end)
        setInputValue(SND.Keyframes, kf, kfV)
        populateToggle(SND.Enabled, items, "Enabled")
        populateToggle(SND.Looped, items, "Looped")
        populateToggle(SND.Local2D, items, "Local2D")
        if SND.EmitParent and SND.EmitParent.label then
            SND.EmitParent.label.Text = getInstancePath(getEmitParent(items[1]))
        end

        EventsPopulate.populate(SND, items, evHelpers)
    end
end
