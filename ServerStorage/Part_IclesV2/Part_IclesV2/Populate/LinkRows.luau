--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

-- Populate/LinkRows: a type's Link rows (picker, Link, Link Mode, Link Axes). The picker
-- shows what the Link source resolves to (the instance, <camera> or <none>), never a
-- stored pick the runtime ignores. An item without LinkSource reads its Link ObjectValue,
-- as GetData does. helpers = { getCommonFromItems, getInstancePath, getLink,
-- setAttrDropdown, refreshLinkAxes }
local function linkSourceOf(item)
    local source = item:GetAttribute("LinkSource")
    if source then
        return source
    end
    local link = item:FindFirstChild("Link")
    return (link and link:IsA("ObjectValue") and link.Value) and "Object" or "None"
end

return function(typeRef, items, helpers)
    local getCommonFromItems = helpers.getCommonFromItems
    local source, sourceMixed = getCommonFromItems(items, linkSourceOf)

    if typeRef.Link and typeRef.Link.label then
        local text = "<none>"
        if sourceMixed then
            text = "~"
        elseif source == "Object" then
            local pick, pickMixed = getCommonFromItems(items, helpers.getLink)
            text = pickMixed and "~" or helpers.getInstancePath(pick)
        elseif source == "Camera" then
            text = "<camera>"
        end
        typeRef.Link.label.Text = text
    end

    helpers.setAttrDropdown(typeRef.LinkMode, items, "LinkMode", "Follow")
    helpers.refreshLinkAxes(typeRef, items)

    if typeRef.LinkSource and typeRef.LinkSource.dropdown then
        typeRef.LinkSource.dropdown.Text = sourceMixed and "~" or (source or "-")
    end
end
