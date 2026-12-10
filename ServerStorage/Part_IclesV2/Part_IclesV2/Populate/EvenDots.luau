--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

-- Populate/EvenDots: the per-axis EvenDistribution dots. (Theme, readProp) ->
-- refresh(typeRef, baseKey, items)
return function(Th, readProp)
    -- On or off when the selection agrees, dimmed when it does not, off when nothing is
    -- selected.
    return function(typeRef, baseKey, items)
        local ref = typeRef and typeRef[baseKey]
        if not ref or not ref.evenButtons then
            return
        end
        for _, dot in pairs(ref.evenButtons) do
            local attrName = dot:GetAttribute("_evenAttr")
            if not attrName then
                continue
            end
            if #items == 0 then
                dot:SetAttribute("_even", false)
                dot.BackgroundColor3 = Th.DarkGold
                dot.BackgroundTransparency = 0.4
                continue
            end
            local first = readProp(items[1], attrName) == true
            local mixed = false
            for i = 2, #items do
                if (readProp(items[i], attrName) == true) ~= first then
                    mixed = true
                    break
                end
            end
            if mixed then
                dot:SetAttribute("_even", false)
                dot.BackgroundColor3 = Th.MutedGold
                dot.BackgroundTransparency = 0.5
            else
                dot:SetAttribute("_even", first)
                dot.BackgroundColor3 = first and Th.BrightGold or Th.DarkGold
                dot.BackgroundTransparency = first and 0 or 0.4
            end
        end
    end
end
