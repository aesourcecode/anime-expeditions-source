--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

-- Populate/PopulateDistortion: (Populate, helpers) -> sets
-- Populate.populateDistortions(items). Shows the rows of the FieldKind, as
-- PropertyInputsDistortion does on a change; a mixed selection shows every row.
local ROW_GATES = {
    Wavelength = { Ripple = true, Wave = true },
    Speed = { Ripple = true, Wave = true, Noise = true },
    Direction = { Wave = true, Noise = true },
    NoiseScale = { Noise = true },
    LensRadius = { Bulge = true, Pinch = true }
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
    local setAttrDropdown = helpers.setAttrDropdown
    local setEmitType = helpers.setEmitType
    local EventsPopulate = helpers.EventsPopulate
    local evHelpers = helpers.evHelpers

    function Populate.populateDistortions(items)
        if not UI or not UI.Distortion or #items == 0 then
            return
        end
        local D = UI.Distortion

        for _, k in ipairs({ "Amplitude", "Transparency", "Timescale" }) do
            local gv, gm = getCommonFromItems(items, function(it)
                return readProp(it, k)
            end)
            if gm then
                if D[k] and D[k].input then
                    D[k].input.Text = "~"
                end
            else
                populateGraphInput(D[k], gv)
            end
        end

        local lt, ltV = getCommonFromItems(items, function(it)
            return readProp(it, "Lifetime")
        end)
        setInputRange(D.Lifetime, lt, ltV)
        for _, k in ipairs({
            "Rate",
            "Wavelength",
            "Speed",
            "Direction",
            "NoiseScale",
            "LensRadius",
            "Falloff",
            "Strength",
            "Amplify",
            "Resolution"
        }) do
            local v, vV = getCommonFromItems(items, function(it)
                return readProp(it, k)
            end)
            setInputValue(D[k], v, vV)
        end
        local kf, kfV = getCommonFromItems(items, function(it)
            return readProp(it, "TotalKeyFrames")
        end)
        setInputValue(D.Keyframes, kf, kfV)

        local en, enV = getCommonFromItems(items, function(it)
            return readProp(it, "Enabled")
        end)
        if D.Enabled and D.Enabled.toggle then
            if enV then
                setToggleMixed(D.Enabled.toggle)
            else
                setToggleState(D.Enabled.toggle, en or false)
            end
        end
        local ao, aoV = getCommonFromItems(items, function(it)
            return readProp(it, "AllowOverdrive")
        end)
        if D.AllowOverdrive and D.AllowOverdrive.toggle then
            if aoV then
                setToggleMixed(D.AllowOverdrive.toggle)
            else
                setToggleState(D.AllowOverdrive.toggle, ao == true)
            end
        end

        local mode = setAttrDropdown(D.EmissionMode, items, "EmissionMode", "Emit")
        setEmitType(D, items)
        local isAnim = mode == "Animate"
        if D.Enabled and D.Enabled.row then
            D.Enabled.row.Visible = not isAnim
        end
        if D.Rate and D.Rate.row then
            D.Rate.row.Visible = not isAnim
        end
        local loop, loopV = getCommonFromItems(items, function(it)
            return it:GetAttribute("AnimateLoop") or false
        end)
        if D.AnimateLoop and D.AnimateLoop.toggle then
            if loopV then
                setToggleMixed(D.AnimateLoop.toggle)
            else
                setToggleState(D.AnimateLoop.toggle, loop or false)
            end
            D.AnimateLoop.row.Visible = isAnim
        end

        local fk, fkV = getCommonFromItems(items, function(it)
            return readProp(it, "FieldKind")
        end)
        if D.FieldKind and D.FieldKind.dropdown then
            D.FieldKind.dropdown.Text = fkV and "~" or (fk or "Ripple")
        end
        for key, kinds in pairs(ROW_GATES) do
            if D[key] and D[key].row then
                D[key].row.Visible = fkV or kinds[fk or "Ripple"] == true
            end
        end
        local em, emV = getCommonFromItems(items, function(it)
            return readProp(it, "EpicenterMode")
        end)
        if D.EpicenterMode and D.EpicenterMode.dropdown then
            D.EpicenterMode.dropdown.Text = emV and "~" or (em or "WorldPoint")
        end

        EventsPopulate.populate(D, items, evHelpers)
    end
end
