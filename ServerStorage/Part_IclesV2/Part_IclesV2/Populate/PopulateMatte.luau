--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

-- Populate/PopulateMatte: (Populate, helpers) -> sets Populate.populateMattes(items).
local GRAPH_KEYS = { "Brightness", "Transparency", "MaskEdgeBrightness", "FlipbookTime", "MaskFlipbookTime" }
local COLOR_KEYS = { "Color", "MaskEdgeColor" }

return function(Populate, helpers)
    local UI = helpers.UI
    local readProp = helpers.readProp
    local getCommonFromItems = helpers.getCommonFromItems
    local setInputValue = helpers.setInputValue
    local setInputRange = helpers.setInputRange
    local populateGraphInput = helpers.populateGraphInput
    local populateColorInput = helpers.populateColorInput
    local setToggleState = helpers.setToggleState
    local setToggleMixed = helpers.setToggleMixed
    local setEmitType = helpers.setEmitType

    function Populate.populateMattes(items)
        if not UI or not UI.Matte or #items == 0 then
            return
        end
        local refs = UI.Matte
        setEmitType(refs, items)

        for _, key in ipairs(GRAPH_KEYS) do
            local graph, mixed = getCommonFromItems(items, function(item)
                return readProp(item, key)
            end)
            if mixed then
                if refs[key] and refs[key].input then
                    refs[key].input.Text = "~"
                end
            else
                populateGraphInput(refs[key], graph)
            end
        end

        local lifetime, lifetimeMixed = getCommonFromItems(items, function(item)
            return readProp(item, "Lifetime")
        end)
        setInputRange(refs.Lifetime, lifetime, lifetimeMixed)
        local rate, rateMixed = getCommonFromItems(items, function(item)
            return readProp(item, "Rate")
        end)
        setInputValue(refs.Rate, rate, rateMixed)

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

        local texture, textureMixed = getCommonFromItems(items, function(item)
            return readProp(item, "Texture")
        end)
        setInputValue(refs.Texture, texture or "", textureMixed)
        local scale, scaleMixed = getCommonFromItems(items, function(item)
            return readProp(item, "TextureScale")
        end)
        setInputValue(refs.TextureScale, scale, scaleMixed)
        local backFaces, backFacesMixed = getCommonFromItems(items, function(item)
            return readProp(item, "BackFaces")
        end)
        if refs.BackFaces and refs.BackFaces.dropdown then
            refs.BackFaces.dropdown.Text = backFacesMixed and "~" or (backFaces or "Auto")
        end
        local viewMode, viewModeMixed = getCommonFromItems(items, function(item)
            return readProp(item, "ViewMode")
        end)
        if refs.ViewMode and refs.ViewMode.dropdown then
            refs.ViewMode.dropdown.Text = viewModeMixed and "~" or (viewMode or "Tilted")
        end

        -- The picture's flipbook and the mask's have the same four rows.
        for _, prefix in ipairs({ "Flipbook", "MaskFlipbook" }) do
            local modeKey = prefix .. "Mode"
            local mode, modeMixed = getCommonFromItems(items, function(item)
                return readProp(item, modeKey)
            end)
            if refs[modeKey] and refs[modeKey].dropdown then
                refs[modeKey].dropdown.Text = modeMixed and "~" or (mode or "OneShot")
            end
            local rateKey = prefix .. "Framerate"
            local framerate, framerateMixed = getCommonFromItems(items, function(item)
                return readProp(item, rateKey)
            end)
            setInputRange(refs[rateKey], framerate, framerateMixed)
        end
        local maskTexture, maskTextureMixed = getCommonFromItems(items, function(item)
            return readProp(item, "MaskTexture")
        end)
        setInputValue(refs.MaskTexture, maskTexture or "", maskTextureMixed)
        local maskScale, maskScaleMixed = getCommonFromItems(items, function(item)
            return readProp(item, "MaskScale")
        end)
        setInputValue(refs.MaskScale, maskScale, maskScaleMixed)
        for _, key in ipairs({ "PictureActive", "MaskActive" }) do
            if refs[key] and refs[key].refresh then
                refs[key].refresh()
            end
        end
        for _, key in ipairs({
            "FlipbookStartRandom",
            "FlipbookReverse",
            "MaskFlipbookStartRandom",
            "MaskFlipbookReverse",
            "Pool"
        }) do
            local on, onMixed = getCommonFromItems(items, function(item)
                return readProp(item, key)
            end)
            if refs[key] and refs[key].toggle then
                if onMixed then
                    setToggleMixed(refs[key].toggle)
                else
                    setToggleState(refs[key].toggle, on or false)
                end
            end
        end

        for _, key in ipairs(COLOR_KEYS) do
            local color, colorMixed = getCommonFromItems(items, function(item)
                return readProp(item, key)
            end)
            if colorMixed then
                if refs[key] and refs[key].input then
                    refs[key].input.Text = "~"
                end
                if refs[key] and refs[key].swatch then
                    refs[key].swatch.BackgroundColor3 = Color3.new(1, 1, 1)
                end
            else
                populateColorInput(refs[key], color)
            end
        end
    end
end
