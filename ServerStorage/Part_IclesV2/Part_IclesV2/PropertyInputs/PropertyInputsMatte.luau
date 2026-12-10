--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

-- PropertyInputsMatte: wires the Matte section. (deps) from PropertyInputs/init.

local GRAPH_KEYS = { "Brightness", "Transparency", "MaskEdgeBrightness", "FlipbookTime", "MaskFlipbookTime" }
local COLOR_KEYS = { "Color", "MaskEdgeColor" }
-- TypeDataMatte.BACK_FACES, VIEW_MODES and FLIPBOOK_MODES, as the dropdowns list them.
local BACK_FACES = { Auto = true, Off = true, X = true, Y = true, Z = true }
local VIEW_MODES = { Tilted = true, ["Semi Tilt"] = true, Middle = true, Front = true, ["On Top"] = true }
local FLIPBOOK_MODES = { None = true, OneShot = true, Loop = true, PingPong = true }

local function positiveNumber(text)
    local value = tonumber(text)
    if value and value > 0 then
        return value
    end
    return nil
end

return function(deps)
    local ctx = deps.ctx
    local C = deps.C
    local UI = deps.UI
    local Connections = deps.Connections
    local ChangeHistoryService = deps.ChangeHistoryService
    local readProp = deps.readProp
    local writeProp = deps.writeProp
    local safeRange = deps.safeRange

    local MT = UI.Matte
    if not MT then
        return
    end
    local function selectedMattes()
        return ctx.selectedMattes
    end

    C.cInput(MT, "Rate", tonumber, "MT")
    C.cInput(MT, "Lifetime", safeRange, "MT")
    C.cToggle(MT, "Enabled", "MT")
    C.cInput(MT, "TextureScale", positiveNumber, "MT")

    local function wireStringDropdown(ref, key, allowed)
        if not ref or not ref.setOnChanged then
            return
        end
        ref.setOnChanged(function()
            local items = { table.unpack(ctx.selectedMattes) }
            task.defer(function()
                local text = ref.dropdown.Text
                if not allowed[text] then
                    return
                end
                ChangeHistoryService:SetWaypoint("Part-Icles: Before Set Matte " .. key)
                for _, item in ipairs(items) do
                    writeProp(item, key, text)
                end
                ChangeHistoryService:SetWaypoint("Part-Icles: Set Matte " .. key)
            end)
        end)
    end
    wireStringDropdown(MT.BackFaces, "BackFaces", BACK_FACES)
    wireStringDropdown(MT.ViewMode, "ViewMode", VIEW_MODES)
    wireStringDropdown(MT.FlipbookMode, "FlipbookMode", FLIPBOOK_MODES)
    C.cInput(MT, "FlipbookFramerate", safeRange, "MT")
    C.cToggle(MT, "FlipbookStartRandom", "MT")
    C.cToggle(MT, "FlipbookReverse", "MT")

    C.cInput(MT, "MaskScale", positiveNumber, "MT")
    wireStringDropdown(MT.MaskFlipbookMode, "MaskFlipbookMode", FLIPBOOK_MODES)
    C.cInput(MT, "MaskFlipbookFramerate", safeRange, "MT")
    C.cToggle(MT, "MaskFlipbookStartRandom", "MT")
    C.cToggle(MT, "MaskFlipbookReverse", "MT")
    C.cToggle(MT, "Pool", "MT")

    -- Active pills: what an Inventory insert fills (InventoryWiring/MatteTargets reads
    -- the flags). ref.refresh() repaints from the first selected Matte; PopulateMatte
    -- calls it.
    local function wireActive(ref, key)
        local button = ref and ref.buttons and ref.buttons.Active
        if not button then
            return
        end
        local function paint()
            local theme = ctx.UIBuilder.Theme
            local first = ctx.selectedMattes[1]
            local on = first ~= nil and readProp(first, key) == true
            button.BackgroundColor3 = on and theme.Gold or theme.BlobBg
            button.BackgroundTransparency = on and 0 or theme.BlobAlpha
            button.TextColor3 = on and theme.PanelBg or theme.MutedGold
        end
        ref.refresh = paint
        -- What a click does, by name, for the Studio check: a script cannot press a
        -- button.
        ref.toggle = function()
            local items = { table.unpack(ctx.selectedMattes) }
            if #items == 0 then
                return
            end
            local on = not (readProp(items[1], key) == true)
            ChangeHistoryService:SetWaypoint("Part-Icles: Before Set Matte " .. key)
            for _, item in ipairs(items) do
                writeProp(item, key, on)
            end
            ChangeHistoryService:SetWaypoint("Part-Icles: Set Matte " .. key)
            paint()
        end
        Connections["MT_" .. key] = button.Activated:Connect(ref.toggle)
    end
    wireActive(MT.PictureActive, "PictureActive")
    wireActive(MT.MaskActive, "MaskActive")

    for _, key in ipairs(GRAPH_KEYS) do
        C.cGraphDots(MT, key, selectedMattes, readProp, writeProp)
        C.cGraphInline(MT, key, selectedMattes, writeProp, "MT_")
    end
    for _, key in ipairs(COLOR_KEYS) do
        C.cColorDots(MT, key, selectedMattes, readProp, writeProp)
        C.cColorInline(MT, key, selectedMattes, writeProp, "MT_")
        C.cColorSwatch(MT, key, selectedMattes, readProp, writeProp)
    end

    -- Stored on the config, and on each item at edit time (Matte/Field: a game script
    -- cannot put a texture on a plane).
    local function wireTexture(row, key)
        if not row or not row.input then
            return
        end
        Connections["MT_" .. key] = row.input.FocusLost:Connect(function()
            local items = { table.unpack(ctx.selectedMattes) }
            if #items == 0 then
                return
            end
            local text = row.input.Text
            local value = ""
            if string.match(text, "%S") then
                local id = string.match(text, "%d+")
                if not id then
                    row.input.Text = readProp(items[1], key) or ""
                    return
                end
                value = "rbxassetid://" .. id
            end
            row.input.Text = value
            ChangeHistoryService:SetWaypoint("Part-Icles: Before Set Matte " .. key)
            for _, item in ipairs(items) do
                writeProp(item, key, value)
            end
            for _, item in ipairs(items) do
                if item.Parent then
                    ctx.Part:SyncMatteField(item)
                end
            end
            ChangeHistoryService:SetWaypoint("Part-Icles: Set Matte " .. key)
        end)
    end
    wireTexture(MT.Texture, "Texture")
    wireTexture(MT.MaskTexture, "MaskTexture")
end
