--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    PopulateDecals: the Decals section, one entry per decal layer on the selected Parts'
    RenderTemplate (runtime: Part/DecalLayers; settings are Layer* attributes on each decal).
    (ctx, Populate, C) -> wraps Populate.populateParts so the list rebuilds with every Part fill, and
    sets Populate.populateDecals(items).
    Edits reach the same-named decal on every selected item; a layer's Bezier handles are on its
    decal. LayerActive marks an Inventory insert target (InventoryFlipbookDetail reads it).
    Every layer's rows share their keys (LayerColor ...), so each row carries editorTitle for its
    editors' titles, and a layer's refs table is kept while the same items are listed: an editor
    opened from a row reaches the row in the panel now (Connectors reads typeRef[key] when it runs).
]]

local ClipSlots = require(script.Parent.Modules.ClipSlots)

return function(ctx, Populate, C)
    local UI = ctx.UI
    local Theme = ctx.UIBuilder.Theme
    local ChangeHistoryService = ctx.ChangeHistoryService
    local Migrate = ctx.Migrate
    local TypeRegistry = ctx.TypeRegistry
    local util = ctx.util
    local Widgets = require(script.Parent.Modules.UIBuilder.Widgets)

    local FLIP_MODES = { "Inherit", "OneShot", "Loop", "PingPong", "None" }

    -- In the order the Clipboard lists them too (ClipSlots): its Layer 2 is this list's
    -- #2.
    local function decalsOf(item)
        return ClipSlots.slotsOf("Decal", item)
    end

    local function decalNamed(item, name)
        for _, decal in ipairs(decalsOf(item)) do
            if decal.Name == name then
                return decal
            end
        end
        return nil
    end

    local function forAllDecals(items, name, fn)
        for _, item in ipairs(items) do
            local decal = decalNamed(item, name)
            if decal then
                fn(decal)
            end
        end
    end

    -- The flipbook choices: sub-folders of the first item's MeshFlipbooks.
    local function flipbookNames(item)
        local names = {}
        local folder = item:FindFirstChild("MeshFlipbooks")
        if folder then
            for _, child in ipairs(folder:GetChildren()) do
                if child:IsA("Folder") then
                    table.insert(names, child.Name)
                end
            end
        end
        table.sort(names)
        return names
    end

    local function uniqueDecalName(items)
        local n = 0
        while true do
            n += 1
            local candidate = n == 1 and "Decal" or ("Decal" .. n)
            local taken = false
            for _, item in ipairs(items) do
                if decalNamed(item, candidate) then
                    taken = true
                    break
                end
            end
            if not taken then
                return candidate
            end
        end
    end

    -- Unset means 0, the authored Color3 or 1, as the runtime reads it; the Clipboard
    -- copies the same.
    local function layerValue(decal, key)
        return ClipSlots.shown("Decal", decal, key)
    end

    local function layerGetter(name)
        return function(item, key)
            local decal = decalNamed(item, name)
            return decal and layerValue(decal, key) or nil
        end
    end
    local function layerSetter(name)
        return function(item, key, value)
            local decal = decalNamed(item, name)
            if decal then
                decal:SetAttribute(key, value)
            end
        end
    end

    -- One undo step on every selected item's same-named decal.
    local function writeAll(items, name, key, value, label)
        ChangeHistoryService:SetWaypoint("Part-Icles: Before " .. label)
        forAllDecals(items, name, function(decal)
            decal:SetAttribute(key, value)
        end)
        ChangeHistoryService:SetWaypoint("Part-Icles: " .. label)
    end

    local function addGraphRow(body, refs, items, name, key, label, order, layerTitle)
        refs[key] = {}
        local row = Widgets.makeRow(body, label, function(p)
            local r = Widgets.makeGraphRow(key, nil)
            r.frame.Parent = p
            refs[key] = r
            return r.frame
        end, order)
        refs[key].row = row
        refs[key].editorTitle = label .. " " .. layerTitle
        local first = decalNamed(items[1], name)
        if first then
            util.populateGraphInput(refs[key], layerValue(first, key))
        end
        local getItems = function()
            return items
        end
        -- Each layer's handles on its own decal: the layers share their keys.
        local function layerDecal(item)
            return decalNamed(item, name)
        end
        C.cGraphDots(refs, key, getItems, layerGetter(name), layerSetter(name), layerDecal)
        C.cGraphInline(refs, key, getItems, layerSetter(name), "DL_" .. name .. "_", layerDecal)
    end

    local function addColorRow(body, refs, items, name, key, label, order, layerTitle)
        refs[key] = {}
        local row = Widgets.makeRow(body, label, function(p)
            local r = Widgets.makeColorRow(key, nil)
            r.frame.Parent = p
            refs[key] = r
            return r.frame
        end, order)
        refs[key].row = row
        refs[key].editorTitle = layerTitle
        local first = decalNamed(items[1], name)
        if first then
            util.populateColorInput(refs[key], layerValue(first, key))
        end
        local getItems = function()
            return items
        end
        C.cColorDots(refs, key, getItems, layerGetter(name), layerSetter(name))
        C.cColorInline(refs, key, getItems, layerSetter(name), "DL_" .. name .. "_")
        C.cColorSwatch(refs, key, getItems, layerGetter(name), layerSetter(name))
    end

    -- toValue maps the chosen text to the attribute value (nil clears it).
    local function addDropdownRow(body, items, name, key, label, options, current, order, toValue)
        local setOnChanged
        Widgets.makeRow(body, label, function(p)
            local _, frame, soc = Widgets.makeDropdown(key, nil, options, current)
            frame.Parent = p
            setOnChanged = soc
            return frame
        end, order)
        setOnChanged(function(text)
            writeAll(items, name, key, toValue(text), "Decal " .. label)
        end)
    end

    -- Empty clears the attribute, so the layer inherits the part's setting.
    local function addRangeRow(body, items, name, key, label, order)
        local input
        Widgets.makeRow(body, label, function(p)
            local tb, frame = Widgets.makeInput(key, nil, "", "min, max (inherit)")
            frame.Parent = p
            input = tb
            return frame
        end, order)
        local first = decalNamed(items[1], name)
        local current = first and first:GetAttribute(key)
        if typeof(current) == "NumberRange" then
            input.Text = string.format("%.4g, %.4g", current.Min, current.Max)
        end
        local saved = input.Text
        input.Focused:Connect(function()
            saved = input.Text
        end)
        input.FocusLost:Connect(function()
            local text = input.Text
            if text == "" then
                writeAll(items, name, key, nil, "Decal " .. label)
                return
            end
            local range = util.safeRange(text)
            if not range then
                input.Text = saved
                util.flashInvalid(input)
                return
            end
            writeAll(items, name, key, range, "Decal " .. label)
            input.Text = string.format("%.4g, %.4g", range.Min, range.Max)
        end)
    end

    -- Shows the layer's value, else the part's Flipbook setting.
    local function addToggleRow(body, items, name, key, label, inheritKey, order)
        local tog
        Widgets.makeRow(body, label, function(p)
            local t, wrap = Widgets.makeToggleInBlob(key, nil)
            wrap.Parent = p
            tog = t
            return wrap
        end, order)
        local first = decalNamed(items[1], name)
        local value = first and first:GetAttribute(key)
        if value == nil then
            value = TypeRegistry.read(items[1], inheritKey) == true
        end
        tog:SetAttribute("IsOn", value == true)
        tog:GetAttributeChangedSignal("IsOn"):Connect(function()
            writeAll(items, name, key, tog:GetAttribute("IsOn") == true, "Decal " .. label)
        end)
    end

    -- Every layer's row refs, by layer name, for the items the list was last built for.
    local rowRefs = { items = {}, byLayer = {} }

    -- The last build's table while the items are the same; a new one for other items, so
    -- an editor still open for those cannot write here.
    local function refsFor(items, name)
        local same = #rowRefs.items == #items
        for index, item in ipairs(items) do
            if rowRefs.items[index] ~= item then
                same = false
                break
            end
        end
        if not same then
            rowRefs.items = table.clone(items)
            rowRefs.byLayer = {}
        end
        local refs = rowRefs.byLayer[name]
        if not refs then
            refs = {}
            rowRefs.byLayer[name] = refs
        end
        return refs
    end

    local function makeHeader(section, decal, items, rebuild)
        local name = decal.Name
        local head = Widgets.makeBlob("Header", section, UDim2.new(1, 0, 0, 22))
        head.LayoutOrder = 0
        local arrow = Instance.new("TextLabel")
        arrow.Name = "Arrow"
        arrow.BackgroundTransparency = 1
        arrow.Text = "\u{25BC}"
        arrow.TextColor3 = Theme.DarkGold
        arrow.Font = Theme.Font
        arrow.TextSize = 8
        arrow.Size = UDim2.new(0, 14, 1, 0)
        arrow.Position = UDim2.new(0, 4, 0, 0)
        arrow.Parent = head
        local title = Instance.new("TextLabel")
        title.Name = "Title"
        title.BackgroundTransparency = 1
        title.Text = name
        title.TextColor3 = Theme.Gold
        title.Font = Theme.Font
        title.TextSize = 10
        title.TextXAlignment = Enum.TextXAlignment.Left
        title.TextTruncate = Enum.TextTruncate.AtEnd
        title.Size = UDim2.new(1, -110, 1, 0)
        title.Position = UDim2.new(0, 18, 0, 0)
        title.Parent = head
        -- An Inventory insert fills every active layer, or adds a layer when none is.
        local active = Instance.new("TextButton")
        active.Name = "Active"
        active.Text = "Active"
        active.Font = Theme.Font
        active.TextSize = 9
        active.Size = UDim2.new(0, 44, 0, 16)
        active.Position = UDim2.new(1, -68, 0.5, -8)
        active.BorderSizePixel = 0
        active.AutoButtonColor = false
        active.ZIndex = 3
        active.Parent = head
        Widgets.addCorner(active, UDim.new(0, 8))
        Widgets.addStroke(active)
        local function paintActive()
            local on = decal:GetAttribute("LayerActive") == true
            active.BackgroundColor3 = on and Theme.Gold or Theme.BlobBg
            active.BackgroundTransparency = on and 0 or Theme.BlobAlpha
            active.TextColor3 = on and Theme.PanelBg or Theme.MutedGold
        end
        paintActive()
        active.Activated:Connect(function()
            local on = not (decal:GetAttribute("LayerActive") == true)
            writeAll(items, name, "LayerActive", on or nil, "Decal Active")
            paintActive()
        end)
        local remove = Instance.new("TextButton")
        remove.Name = "Remove"
        remove.BackgroundTransparency = 1
        remove.Text = "\u{00D7}"
        remove.TextColor3 = Theme.Red
        remove.Font = Theme.Font
        remove.TextSize = 14
        remove.Size = UDim2.new(0, 16, 1, 0)
        remove.Position = UDim2.new(1, -18, 0, 0)
        remove.ZIndex = 3
        remove.Parent = head
        remove.Activated:Connect(function()
            ChangeHistoryService:SetWaypoint("Part-Icles: Before Remove Decal")
            -- Taken out, not destroyed: Studio's undo gives back only what was not
            -- destroyed.
            forAllDecals(items, name, function(d)
                d.Parent = nil
            end)
            ChangeHistoryService:SetWaypoint("Part-Icles: Remove Decal")
            rebuild()
        end)
        local toggle = Instance.new("TextButton")
        toggle.Name = "Toggle"
        toggle.BackgroundTransparency = 1
        toggle.Text = ""
        toggle.Size = UDim2.new(1, -72, 1, 0)
        toggle.Parent = head
        return arrow, toggle
    end

    -- The first item's layers; writes reach the same-named decals.
    function Populate.populateDecals(items)
        local list = UI.DecalList
        if not list then
            return
        end
        for _, child in ipairs(list:GetChildren()) do
            if child:IsA("Frame") then
                child:Destroy()
            end
        end
        if #items == 0 then
            return
        end
        -- Older items convert once, deferred so the config write fills the panel after
        -- this pass.
        local legacy = {}
        for _, item in ipairs(items) do
            if Migrate.DecalLayers.needs(item) then
                table.insert(legacy, item)
            end
        end
        if #legacy > 0 then
            task.defer(function()
                ChangeHistoryService:SetWaypoint("Part-Icles: Before Decal Layers")
                for _, item in ipairs(legacy) do
                    Migrate.DecalLayers.migrate(item)
                end
                ChangeHistoryService:SetWaypoint("Part-Icles: Decal Layers")
            end)
            return
        end
        local first = items[1]
        local decals = decalsOf(first)
        -- The Clipboard and Shifter list as many layers as the selection has (ClipSlots).
        if ctx.refreshClipShifterSlots then
            ctx.refreshClipShifterSlots()
        end
        local flipOptions = { "Auto", "None" }
        for _, folderName in ipairs(flipbookNames(first)) do
            table.insert(flipOptions, folderName)
        end
        local function rebuild()
            Populate.populateDecals(items)
        end
        if #items > 1 then
            local mismatch = false
            for i = 2, #items do
                for _, decal in ipairs(decals) do
                    if not decalNamed(items[i], decal.Name) then
                        mismatch = true
                        break
                    end
                end
                if mismatch then
                    break
                end
            end
            if mismatch then
                local banner = Widgets.makeBlob("MismatchBanner", list, UDim2.new(1, 0, 0, 20))
                banner.LayoutOrder = -1
                Widgets.makeLabel(
                    "L",
                    banner,
                    "Mixed decals  -  edits reach items that have the same layer",
                    Theme.MutedGold,
                    Theme.Font,
                    9
                )
            end
        end
        for index, decal in ipairs(decals) do
            local name = decal.Name
            local section = Instance.new("Frame")
            section.Name = "Layer" .. index
            section.BackgroundTransparency = 1
            section.Size = UDim2.new(1, 0, 0, 0)
            section.AutomaticSize = Enum.AutomaticSize.Y
            section.LayoutOrder = index
            section.Parent = list
            Widgets.addListLayout(section, 0)
            local arrow, toggle = makeHeader(section, decal, items, rebuild)
            local body = Instance.new("Frame")
            body.Name = "Body"
            body.BackgroundTransparency = 1
            body.Size = UDim2.new(1, 0, 0, 0)
            body.AutomaticSize = Enum.AutomaticSize.Y
            body.LayoutOrder = 1
            body.Parent = section
            Widgets.addListLayout(body, 3)
            Widgets.addPadding(body, 4, 4, 4, 4)
            toggle.Activated:Connect(function()
                body.Visible = not body.Visible
                arrow.Text = body.Visible and "\u{25BC}" or "\u{25B6}"
            end)
            local refs = refsFor(items, name)
            local layerTitle = "#" .. index .. " " .. name
            addGraphRow(body, refs, items, name, "LayerTransparency", "Transparency", 1, layerTitle)
            addColorRow(body, refs, items, name, "LayerColor", "Color", 2, layerTitle)
            addGraphRow(body, refs, items, name, "LayerBrightness", "Brightness", 3, layerTitle)
            local flipCurrent = decal:GetAttribute("LayerFlipbook")
            if flipCurrent == nil or flipCurrent == "" then
                flipCurrent = "Auto"
            end
            addDropdownRow(body, items, name, "LayerFlipbook", "Flipbook", flipOptions, flipCurrent, 4, function(text)
                if text == "Auto" then
                    return nil
                end
                return text
            end)
            addDropdownRow(
                body,
                items,
                name,
                "LayerFlipbookMode",
                "Mode",
                FLIP_MODES,
                decal:GetAttribute("LayerFlipbookMode") or "Inherit",
                5,
                function(text)
                    if text == "Inherit" then
                        return nil
                    end
                    return text
                end
            )
            addRangeRow(body, items, name, "LayerFlipbookFramerate", "Framerate", 6)
            addToggleRow(body, items, name, "LayerFlipbookStartRandom", "Start Random", "FlipbookStartRandom", 7)
            addToggleRow(body, items, name, "LayerFlipbookReverse", "Reverse", "FlipbookReverse", 8)
        end
    end

    -- A hidden Front decal on every selected RenderTemplate, shown through its own layer
    -- graph.
    if UI.DecalAddBtn then
        UI.DecalAddBtn.Activated:Connect(function()
            local items = ctx.selectedParts or {}
            if #items == 0 then
                return
            end
            local name = uniqueDecalName(items)
            ChangeHistoryService:SetWaypoint("Part-Icles: Before Add Decal")
            for _, item in ipairs(items) do
                local rt = item:FindFirstChild("RenderTemplate")
                if rt and not decalNamed(item, name) then
                    local decal = Instance.new("Decal")
                    decal.Name = name
                    decal.Face = Enum.NormalId.Front
                    decal.Transparency = 1
                    decal:SetAttribute("LayerTransparency", NumberSequence.new(0))
                    decal.Parent = rt
                end
            end
            ChangeHistoryService:SetWaypoint("Part-Icles: Add Decal")
            Populate.populateDecals(items)
        end)
    end

    local basePopulateParts = Populate.populateParts
    Populate.populateParts = function(items)
        basePopulateParts(items)
        Populate.populateDecals(items)
    end
end
