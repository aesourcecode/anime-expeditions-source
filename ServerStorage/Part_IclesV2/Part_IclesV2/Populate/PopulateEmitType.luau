--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    PopulateEmitType: the Type row (Auto / Burst) of a type's Emission section, from the item
    attribute EmitMode (absent is Auto). PropertyInputsEmitType writes it.
      setEmitType(typeRefs, items); the row hides while every item is in Animate mode, which plays
      the one RenderTemplate and never bursts.
]]

return function(typeRefs, items)
    local rowRef = typeRefs and typeRefs.EmitMode
    if not rowRef or not rowRef.dropdown then
        return
    end

    local shown = nil
    local allAnimate = #items > 0
    for _, item in ipairs(items) do
        local emitType = "Auto"
        if item:GetAttribute("EmitMode") == "Burst" then
            emitType = "Burst"
        end
        if shown == nil then
            shown = emitType
        elseif shown ~= emitType then
            shown = "~"
        end
        if item:GetAttribute("EmissionMode") ~= "Animate" then
            allAnimate = false
        end
    end

    rowRef.dropdown.Text = shown or "Auto"
    if rowRef.row then
        rowRef.row.Visible = not allAnimate
    end
end
