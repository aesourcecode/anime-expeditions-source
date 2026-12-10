--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

-- Populate/PopulateContainer: (Populate, helpers) -> sets
-- Populate.populateContainers(items).
local GRAPH_KEYS = {
    "DriveRate",
    "DriveScale",
    "DriveTimescale",
    "DriveBrightness",
    "DriveLightInfluence",
    "DriveLightEmission",
    "DriveTransparency"
}
-- Rows with an "Apply to" asterisk (TypeDataContainer.SKIP_ROWS).
local APPLY_ROWS = {
    "DriveRate",
    "DriveScale",
    "DriveTimescale",
    "DriveBrightness",
    "DriveSpread",
    "DriveLightInfluence",
    "DriveLightEmission",
    "DriveColor",
    "DriveTransparency"
}
local CONFIG_NAME = "PartIcleProperties"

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
    local getInstancePath = helpers.getInstancePath
    local getEmitParent = helpers.getEmitParent
    local setEmitType = helpers.setEmitType

    function Populate.populateContainers(items)
        if not UI or not UI.Container or #items == 0 then
            return
        end
        local refs = UI.Container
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

        -- The graph of the selected axis pill.
        local spread = refs.DriveSpread
        if spread and spread.input then
            local primary = spread.getPrimary and spread.getPrimary()
            if primary then
                local graph, mixed = getCommonFromItems(items, function(item)
                    return readProp(item, primary)
                end)
                if mixed then
                    spread.input.Text = "~"
                else
                    populateGraphInput(spread, graph)
                end
            else
                spread.input.Text = ""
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

        local mode, modeMixed = getCommonFromItems(items, function(item)
            return readProp(item, "Mode")
        end)
        if refs.Mode and refs.Mode.dropdown then
            refs.Mode.dropdown.Text = modeMixed and "~" or (mode or "Absolute")
        end

        local color, colorMixed = getCommonFromItems(items, function(item)
            return readProp(item, "DriveColor")
        end)
        if colorMixed then
            if refs.DriveColor and refs.DriveColor.input then
                refs.DriveColor.input.Text = "~"
            end
            if refs.DriveColor and refs.DriveColor.swatch then
                refs.DriveColor.swatch.BackgroundColor3 = Color3.new(1, 1, 1)
            end
        else
            populateColorInput(refs.DriveColor, color)
        end
        local colorMode, colorModeMixed = getCommonFromItems(items, function(item)
            return readProp(item, "ColorMode")
        end)
        if refs.ColorMode and refs.ColorMode.dropdown then
            refs.ColorMode.dropdown.Text = colorModeMixed and "~" or (colorMode or "Recolor")
        end

        -- An asterisk reads "*" while its property reaches every kind and "-" once one is
        -- left out.
        for _, rowKey in ipairs(APPLY_ROWS) do
            local ref = refs[rowKey]
            if ref and ref.configBtn then
                local leftOut = false
                for _, item in ipairs(items) do
                    local config = item:FindFirstChild(CONFIG_NAME)
                    local skipped = config and config:GetAttribute(rowKey .. "Skip")
                    if type(skipped) == "string" and skipped ~= "" then
                        leftOut = true
                        break
                    end
                end
                ref.configBtn.Text = leftOut and "-" or "*"
            end
        end

        if refs.EmitParent and refs.EmitParent.label then
            refs.EmitParent.label.Text = getInstancePath(getEmitParent(items[1]))
        end
    end
end
