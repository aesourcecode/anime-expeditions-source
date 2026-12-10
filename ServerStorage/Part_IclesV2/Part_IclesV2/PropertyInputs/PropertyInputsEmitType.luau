--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    PropertyInputsEmitType: the Type row (Auto / Burst) of every type's Emission section.
    It writes the item attribute EmitMode, read by Part/Lifecycle's Enable loop (transformed items)
    and Part/Particles.fireEmitter (native emitters). Auto is the attribute's absence.
    Populate/PopulateEmitType fills the row.
]]

return function(deps)
    local ctx = deps.ctx
    local UI = deps.UI
    local ChangeHistoryService = deps.ChangeHistoryService

    -- PropertyCatalog.TYPE_ITEM_KEYS: its names are also UI's type ref names.
    for typeName, selectionKey in pairs(deps.typeItemKeys) do
        local typeRefs = UI[typeName]
        local rowRef = typeRefs and typeRefs.EmitMode
        if rowRef and rowRef.setOnChanged and rowRef.dropdown then
            rowRef.setOnChanged(function()
                -- The deferred write goes to what was selected at the click.
                local targets = table.clone(ctx[selectionKey] or {})
                task.defer(function()
                    local text = rowRef.dropdown.Text
                    if text ~= "Auto" and text ~= "Burst" then
                        return
                    end
                    local stored = nil
                    if text == "Burst" then
                        stored = "Burst"
                    end
                    ChangeHistoryService:SetWaypoint("Part-Icles: Before Set Emit Type")
                    for _, target in ipairs(targets) do
                        target:SetAttribute("EmitMode", stored)
                    end
                    ChangeHistoryService:SetWaypoint("Part-Icles: Set Emit Type")
                end)
            end)
        end
    end
end
