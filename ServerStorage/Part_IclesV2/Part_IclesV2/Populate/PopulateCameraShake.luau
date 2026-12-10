--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

-- Populate/PopulateCameraShake: (Populate, helpers) -> sets
-- Populate.populateCameraShakes(items).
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

    function Populate.populateCameraShakes(items)
        if not UI or not UI.CameraShake or #items == 0 then
            return
        end
        local S = UI.CameraShake

        for _, k in ipairs({ "ShakeAmplitude", "ShakeRotAmplitude", "ShakeFrequency", "Timescale" }) do
            local gv, gm = getCommonFromItems(items, function(it)
                return readProp(it, k)
            end)
            if gm then
                if S[k] and S[k].input then
                    S[k].input.Text = "~"
                end
            else
                populateGraphInput(S[k], gv)
            end
        end

        local lt, ltV = getCommonFromItems(items, function(it)
            return readProp(it, "Lifetime")
        end)
        setInputRange(S.Lifetime, lt, ltV)
        local rate, rateV = getCommonFromItems(items, function(it)
            return readProp(it, "Rate")
        end)
        setInputValue(S.Rate, rate, rateV)
        local fo, foV = getCommonFromItems(items, function(it)
            return readProp(it, "ShakeFalloff")
        end)
        setInputValue(S.ShakeFalloff, fo, foV)
        local kf, kfV = getCommonFromItems(items, function(it)
            return readProp(it, "TotalKeyFrames")
        end)
        setInputValue(S.Keyframes, kf, kfV)

        local en, enV = getCommonFromItems(items, function(it)
            return readProp(it, "Enabled")
        end)
        if S.Enabled and S.Enabled.toggle then
            if enV then
                setToggleMixed(S.Enabled.toggle)
            else
                setToggleState(S.Enabled.toggle, en or false)
            end
        end

        local mode = setAttrDropdown(S.EmissionMode, items, "EmissionMode", "Emit")
        setEmitType(S, items)
        local isAnim = mode == "Animate"
        if S.Enabled and S.Enabled.row then
            S.Enabled.row.Visible = not isAnim
        end
        if S.Rate and S.Rate.row then
            S.Rate.row.Visible = not isAnim
        end
        local loop, loopV = getCommonFromItems(items, function(it)
            return it:GetAttribute("AnimateLoop") or false
        end)
        if S.AnimateLoop and S.AnimateLoop.toggle then
            if loopV then
                setToggleMixed(S.AnimateLoop.toggle)
            else
                setToggleState(S.AnimateLoop.toggle, loop or false)
            end
            S.AnimateLoop.row.Visible = isAnim
        end

        EventsPopulate.populate(S, items, evHelpers)
    end
end
