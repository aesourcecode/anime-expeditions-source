--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

-- Populate/LinkAxes: the per-axis link pills (LinkPosX ... LinkRotZ on the item; absent
-- means inherit). Mixed across items shows muted.
return function(typeRef, items)
    local ref = typeRef and typeRef.LinkAxes
    if not ref or not ref.buttons then
        return
    end
    for attrName in pairs(ref.buttons) do
        if #items == 0 then
            ref.setState(attrName, true)
            continue
        end
        local first = items[1]:GetAttribute(attrName) ~= false
        local mixed = false
        for i = 2, #items do
            if (items[i]:GetAttribute(attrName) ~= false) ~= first then
                mixed = true
                break
            end
        end
        if mixed then
            ref.setState(attrName, nil)
        else
            ref.setState(attrName, first)
        end
    end
end
