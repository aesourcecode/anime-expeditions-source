--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    SelectionEditors: closes the Color editor and a row's colour picker, as a Cancel, when the items
    the type sections list change. init(ctx) -> { listed, closeStale }
    SelectionHandler takes listed() before it sorts a selection and calls closeStale(before) after.
    The same items listed again (an undo, a selection put back) keep them open: their Cancel would
    write the values of when they opened, and the picker's waypoint would drop what could be redone.
    The graph editor closes in SelectionHandler on every run. A pick that edits nothing selected (the
    theme editor's colours) opens with ColorPicker:Open's outlivesSelection and stays open.
    Writes the LIVE items an editor was opened for, through that editor's own Cancel.
]]

local PropertyCatalog = require(script.Parent.Modules.PropertyCatalog)

local SECTIONS = PropertyCatalog.SECTIONS

return function(ctx)
    local SelectionEditors = {}

    -- Every section's list as it is now, by ctx key. SelectionHandler replaces the lists
    -- and never empties one in place, so these stay what was listed.
    function SelectionEditors.listed()
        local lists = {}
        for _, entry in ipairs(SECTIONS) do
            lists[entry.key] = ctx[entry.key] or {}
        end
        return lists
    end

    local function changed(before)
        for _, entry in ipairs(SECTIONS) do
            local old = before[entry.key]
            local new = ctx[entry.key]
            if #old ~= #new then
                return true
            end
            for index, item in ipairs(new) do
                if old[index] ~= item then
                    return true
                end
            end
        end
        return false
    end

    -- Closes the Color editor (and a stop's picker with it) and a row's colour picker
    -- when a list differs from `before`.
    function SelectionEditors.closeStale(before)
        if not changed(before) then
            return
        end
        local gradient = ctx.colorGradientEditor
        if gradient and gradient:IsOpen() then
            gradient:Close()
        end
        local picker = ctx.colorPicker
        if picker and picker:IsBoundToSelection() then
            picker:Close()
        end
    end

    return SelectionEditors
end
