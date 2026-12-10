--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    Sections, expandable groups, the slider and the collapse button. Loaded by Widgets.luau; adds them to W.
]]

local UserInputService = game:GetService("UserInputService")
local C = require(script.Parent.Constants)
local BuildPacer = require(script.Parent.BuildPacer)
local TypeScale = require(script.Parent.TypeScale)
local PanelSizes = require(script.Parent.PanelSizes)
local T = C.T
local LAYOUT = C.LAYOUT

return function(W)
    local addCorner, addStroke, addPadding, addListLayout = W.addCorner, W.addStroke, W.addPadding, W.addListLayout
    -- Call W.getUISConnections() fresh at each site - reset() replaces the table.

    -- Read-only path display for EmitParent
    function W.makePathLabel(name, parent)
        local f = W.makeBlob(name .. "Wrap", parent)
        W.lay(f, "Size", function()
            return UDim2.new(1, -LAYOUT.ContentOffset, 0, LAYOUT.RowHeight)
        end)
        local lbl = Instance.new("TextLabel")
        lbl.Name = name
        lbl.BackgroundTransparency = 1
        lbl.Text = "none"
        lbl.TextColor3 = T.DarkGold
        lbl.Font = T.Font
        lbl.TextSize = 9
        lbl.TextXAlignment = Enum.TextXAlignment.Left
        lbl.TextTruncate = Enum.TextTruncate.AtEnd
        lbl.Size = UDim2.new(1, -8, 1, 0)
        lbl.Position = UDim2.new(0, 4, 0, 0)
        lbl.Parent = f
        if not C.MODE.Structure.Classic then
            -- Same text size and inset as the fields around it.
            TypeScale.style(lbl, "Value")
            W.layProps(lbl, function()
                return {
                    Position = UDim2.new(0, LAYOUT.FieldPad, 0, 0),
                    Size = UDim2.new(1, -LAYOUT.FieldPad * 2, 1, 0)
                }
            end)
        end
        return lbl, f
    end

    -- One floating dots menu per Build, moved on each open.
    function W.buildDotsMenu(screenGui)
        if not C.MODE.Structure.Classic then
            -- PropertyInputsPE reads the menu's width from its Size and finds "Paste" by
            -- name.
            local popup = W.makeMenu(screenGui, "DotsMenu", PanelSizes.of("DotsMenu"))
            popup.ZIndex = 20
            return {
                CopyBtn = W.makeMenuItem(popup, "Copy", "Copy graph", 0),
                PasteBtn = W.makeMenuItem(popup, "Paste", "Paste graph", 1),
                ResetBtn = W.makeMenuItem(popup, "Reset", "Reset default", 2),
                Menu = popup
            }
        end
        local menu = Instance.new("Frame")
        menu.Name = "DotsMenu"
        menu.BackgroundColor3 = T.PanelBg
        menu.BackgroundTransparency = 0.05
        menu.Size = UDim2.new(0, 90, 0, 0)
        menu.AutomaticSize = Enum.AutomaticSize.Y
        menu.Visible = false
        menu.ZIndex = 20
        menu.Parent = screenGui
        addCorner(menu)
        addStroke(menu)
        addPadding(menu, 3, 3, 3, 3)
        addListLayout(menu, 2)

        local refs = {}
        local function makeMenuItem(name, text, lo)
            local btn = Instance.new("TextButton")
            btn.Name = name
            btn.BackgroundColor3 = T.BlobBg
            btn.BackgroundTransparency = T.BlobAlpha
            btn.Text = text
            btn.TextColor3 = T.MutedGold
            btn.Font = T.Font
            btn.TextSize = 9
            btn.Size = UDim2.new(1, 0, 0, 18)
            btn.BorderSizePixel = 0
            btn.LayoutOrder = lo
            btn.AutoButtonColor = true
            btn.Parent = menu
            addCorner(btn, UDim.new(0, 3))
            table.insert(W.getThemed().blobs, btn)
            return btn
        end
        refs.CopyBtn = makeMenuItem("Copy", "Copy graph", 0)
        refs.PasteBtn = makeMenuItem("Paste", "Paste graph", 1)
        refs.ResetBtn = makeMenuItem("Reset", "Reset default", 2)
        refs.Menu = menu
        return refs
    end

    -- Per-user collapsed state of Properties sections, keyed "<Type>/<Section>" (plugin
    -- setting).
    local _sectionStore = {}
    local _sectionPlugin = nil
    function W.loadSectionState(pluginn)
        _sectionPlugin = pluginn
        local ok, saved = pcall(function()
            return pluginn:GetSetting("PropSectionCollapsed")
        end)
        _sectionStore = (ok and type(saved) == "table") and saved or {}
    end
    local function saveSectionState()
        if _sectionPlugin then
            pcall(function()
                _sectionPlugin:SetSetting("PropSectionCollapsed", _sectionStore)
            end)
        end
    end

    -- Line chevron for a collapse arrow. `arrow` keeps its "▼" / "▶" text as state,
    -- hidden; the chevron turns to match. With triangle chevrons (the Chevron structure)
    -- the arrow's own text shows.
    function W.attachChevron(arrow)
        local chevron = Instance.new("TextLabel")
        chevron.Name = "Chevron"
        chevron.BackgroundTransparency = 1
        chevron.Text = "\u{203A}"
        chevron.Size = UDim2.new(1, 0, 1, 0)
        TypeScale.style(chevron, "Chevron")
        W.paint(chevron, "TextColor3", "TextSecondary")
        chevron.Parent = arrow
        W.paint(arrow, "TextColor3", "TextLabel")
        W.layEach(arrow, function(inst)
            local triangle = C.MODE.Structure.Chevron == "Triangle"
            inst.TextTransparency = triangle and 0 or 1
            chevron.Visible = not triangle
            TypeScale.style(inst, triangle and "Triangle" or "Chevron")
        end)

        local function turn()
            chevron.Rotation = arrow.Text == "▼" and 90 or 0
        end
        arrow:GetPropertyChangedSignal("Text"):Connect(turn)
        turn()
        return chevron
    end

    local function refreshRules(parent)
        local sections = {}
        for _, child in ipairs(parent:GetChildren()) do
            if child:IsA("Frame") and child.Visible and child:FindFirstChild("TopRule") then
                table.insert(sections, child)
            end
        end
        table.sort(sections, function(first, second)
            return first.LayoutOrder < second.LayoutOrder
        end)
        local structure = C.MODE.Structure
        for index, section in ipairs(sections) do
            local kind = section.TopRule:GetAttribute("_ruleKind")
            local shown = kind == "type" and structure.TypeRule > 0
                or kind == "group" and structure.GroupDivider == true
            section.TopRule.Visible = shown and index > 1
        end
    end

    -- Rule above a section, at the top of a spacer: a type section's is TypeRule thick, a
    -- group's one pixel. Made outside Classic; the structure shows them (refreshRules).
    local function addTopRule(container, parent, kind)
        local spacer = Instance.new("Frame")
        spacer.Name = "TopRule"
        spacer.BackgroundTransparency = 1
        spacer.LayoutOrder = -1
        spacer:SetAttribute("_ruleKind", kind)
        spacer.Parent = container

        local line = Instance.new("Frame")
        line.Name = "Line"
        line.BorderSizePixel = 0
        W.paint(line, "BackgroundColor3", kind == "type" and "Rule" or "Divider")
        line.Parent = spacer
        W.layEach(spacer, function(inst)
            if kind == "type" then
                inst.Size = UDim2.new(1, 0, 0, LAYOUT.TypeGap / 2 + 4)
                line.Size = UDim2.new(1, 0, 0, C.MODE.Structure.TypeRule)
            else
                inst.Size = UDim2.new(1, 0, 0, 1)
                line.Size = UDim2.new(1, 0, 0, 1)
            end
            refreshRules(parent)
        end)

        container:GetPropertyChangedSignal("Visible"):Connect(function()
            refreshRules(parent)
        end)
        container:GetPropertyChangedSignal("LayoutOrder"):Connect(function()
            refreshRules(parent)
        end)
        task.defer(refreshRules, parent)
    end

    -- A section's outer frame, named "<name>Section" with Header.Title: the colour
    -- editors' live line finds a row's type section by it (ColorPicker/Controls).
    local function makeSectionContainer(parent, sectionName, order)
        local container = Instance.new("Frame")
        container.Name = sectionName:gsub("%s+", "") .. "Section"
        container.BackgroundTransparency = 1
        container.Size = UDim2.new(1, 0, 0, 0)
        container.AutomaticSize = Enum.AutomaticSize.Y
        container.LayoutOrder = order
        container.Parent = parent
        addListLayout(container, 0)
        return container
    end

    -- A section's body and the header button that folds it; the arrow's text is the
    -- state.
    local function makeSectionBody(container, head, arrow, startCollapsed, persistKey)
        local body = Instance.new("Frame")
        body.Name = "Body"
        body.BackgroundTransparency = 1
        body.Size = UDim2.new(1, 0, 0, 0)
        body.AutomaticSize = Enum.AutomaticSize.Y
        body.LayoutOrder = 1
        body.Visible = not startCollapsed
        body.Parent = container

        local toggle = Instance.new("TextButton")
        toggle.Name = "Toggle"
        toggle.BackgroundTransparency = 1
        toggle.Text = ""
        toggle.Size = UDim2.new(1, 0, 1, 0)
        toggle.Parent = head
        toggle.Activated:Connect(function()
            body.Visible = not body.Visible
            arrow.Text = body.Visible and "▼" or "▶"
            if persistKey then
                _sectionStore[persistKey] = not body.Visible
                saveSectionState()
            end
        end)
        return body
    end

    -- The Classic section: a filled header box with a triangle arrow, for types and
    -- groups alike.
    local function makeClassicSection(parent, sectionName, order, startCollapsed, persistKey)
        local container = makeSectionContainer(parent, sectionName, order)

        local head = W.makeBlob("Header", container, UDim2.new(1, 0, 0, LAYOUT.GroupHead))
        head.LayoutOrder = 0

        local arrow = Instance.new("TextLabel")
        arrow.Name = "Arrow"
        arrow.BackgroundTransparency = 1
        arrow.Text = startCollapsed and "▶" or "▼"
        arrow.TextColor3 = T.DarkGold
        arrow.Size = UDim2.new(0, 14, 1, 0)
        arrow.Position = UDim2.new(0, 4, 0, 0)
        TypeScale.style(arrow, "Chevron")
        arrow.Parent = head

        local title = Instance.new("TextLabel")
        title.Name = "Title"
        title.BackgroundTransparency = 1
        title.Text = sectionName
        title.TextColor3 = T.Gold
        title.TextXAlignment = Enum.TextXAlignment.Left
        title.Size = UDim2.new(1, -20, 1, 0)
        title.Position = UDim2.new(0, 18, 0, 0)
        TypeScale.style(title, "Group")
        title.Parent = head

        local body = makeSectionBody(container, head, arrow, startCollapsed, persistKey)
        addListLayout(body, "RowGap")
        addPadding(body, 4, 4, 4, 4)
        return container, body, head
    end

    -- Collapsible section: level 1 is a type section, else a group in one; persistKey
    -- keeps its state. PropertiesTabs/Pages looks up Header / Arrow / Title / Toggle /
    -- Body by name.
    function W.makeSection(parent, sectionName, order, startCollapsed, persistKey, level)
        BuildPacer.step()
        local structure = C.MODE.Structure
        local isType = level == 1
        if persistKey and _sectionStore[persistKey] ~= nil then
            startCollapsed = _sectionStore[persistKey] == true
        end
        if structure.Classic then
            return makeClassicSection(parent, sectionName, order, startCollapsed, persistKey)
        end

        local container = makeSectionContainer(parent, sectionName, order)

        addTopRule(container, parent, isType and "type" or "group")

        local head = Instance.new("Frame")
        head.Name = "Header"
        head.BorderSizePixel = 0
        head.LayoutOrder = 0
        W.paint(head, "BackgroundColor3", "Band")
        addCorner(head)
        W.layProps(head, function()
            local current = C.MODE.Structure
            local banded = isType and current.TypeHeader == "Band" or not isType and current.GroupHeader == "Band"
            return {
                Size = UDim2.new(1, 0, 0, isType and LAYOUT.TypeHead or LAYOUT.GroupHead),
                BackgroundTransparency = banded and 0 or 1
            }
        end)
        head.Parent = container

        local arrow = Instance.new("TextLabel")
        arrow.Name = "Arrow"
        arrow.BackgroundTransparency = 1
        arrow.Text = startCollapsed and "▶" or "▼"
        arrow.Parent = head
        W.attachChevron(arrow)

        local title = Instance.new("TextLabel")
        title.Name = "Title"
        title.BackgroundTransparency = 1
        title.Text = sectionName
        title.TextXAlignment = Enum.TextXAlignment.Left
        title.TextTruncate = Enum.TextTruncate.AtEnd
        -- A left chevron fills the row indent, so titles and labels share a left edge;
        -- without an indent it takes a slot of its own.
        local function arrowSlot()
            local chevronLeft = C.MODE.Structure.ChevronSide == "Left"
            return chevronLeft,
                chevronLeft and (LAYOUT.RowIndent > 0 and LAYOUT.RowIndent or LAYOUT.IconSlot) or LAYOUT.IconSlot
        end
        W.layProps(arrow, function()
            local chevronLeft, slot = arrowSlot()
            return {
                Size = UDim2.new(0, slot, 1, 0),
                Position = chevronLeft and UDim2.new(0, 0, 0, 0) or UDim2.new(1, -slot, 0, 0)
            }
        end)
        W.layProps(title, function()
            local chevronLeft, slot = arrowSlot()
            return {
                Position = UDim2.new(0, chevronLeft and slot or 0, 0, 0),
                Size = UDim2.new(1, -LAYOUT.IconSlot, 1, 0)
            }
        end)
        TypeScale.style(title, isType and "Type" or "Group")
        W.paint(title, "TextColor3", isType and "TextHeading" or "TextPrimary")
        title.Parent = head

        local body = makeSectionBody(container, head, arrow, startCollapsed, persistKey)
        if isType then
            addListLayout(body, "GroupGap")
            addPadding(body, 0, 0, 4, 0)
        else
            addListLayout(body, "RowGap")
            addPadding(body, 0, 0, "GroupBodyTop", "OpenGroupGap")
        end
        return container, body, head
    end

    function W.makeExpandable(parent, labelText, children, order, hasBatchEdit)
        local outerBlob = W.makeBlob(labelText:gsub("%s+", "") .. "Blob", parent, UDim2.new(1, 0, 0, 0))
        outerBlob.AutomaticSize = Enum.AutomaticSize.Y
        outerBlob.LayoutOrder = order or 0

        local wrapper = Instance.new("Frame")
        wrapper.Name = labelText:gsub("%s+", "") .. "Expandable"
        wrapper.BackgroundTransparency = 1
        wrapper.Size = UDim2.new(1, 0, 0, 0)
        wrapper.AutomaticSize = Enum.AutomaticSize.Y
        wrapper.Parent = outerBlob
        addListLayout(wrapper, "RowGap")
        addPadding(wrapper, 4, 4, 4, 4)

        local headerRow = Instance.new("Frame")
        headerRow.Name = "HeaderRow"
        headerRow.BackgroundTransparency = 1
        W.lay(headerRow, "Size", function()
            return UDim2.new(1, 0, 0, LAYOUT.Row)
        end)
        headerRow.LayoutOrder = 0
        headerRow.Parent = wrapper

        local arrow = Instance.new("TextLabel")
        arrow.Name = "Arrow"
        arrow.BackgroundTransparency = 1
        arrow.Text = "▶"
        arrow.TextColor3 = T.DarkGold
        arrow.Font = T.Font
        arrow.TextSize = 8
        arrow.Size = UDim2.new(0, 12, 1, 0)
        arrow.Position = UDim2.new(0, 0, 0, 0)
        arrow.Parent = headerRow

        local lbl = W.makeLabel("Label", headerRow, labelText, T.MutedGold, T.Font, 10)

        local batchBtn = nil
        if hasBatchEdit then
            lbl.Size = UDim2.new(1, -82, 1, 0)
            lbl.Position = UDim2.new(0, 14, 0, 0)
            batchBtn = Instance.new("TextButton")
            batchBtn.Name = "BatchEdit"
            batchBtn.BackgroundColor3 = T.BlobBg
            batchBtn.BackgroundTransparency = T.BlobAlpha
            batchBtn.Text = "Edit Sel."
            batchBtn.TextColor3 = T.MutedGold
            batchBtn.Font = T.Font
            batchBtn.TextSize = 8
            W.lay(batchBtn, "Size", function()
                return UDim2.new(0, 64, 0, LAYOUT.Row - 8)
            end)
            batchBtn.Position = UDim2.new(1, -66, 0, 4)
            batchBtn.BorderSizePixel = 0
            batchBtn.ZIndex = 3
            batchBtn.Parent = headerRow
            addCorner(batchBtn, UDim.new(0, 4))
            addStroke(batchBtn)
            table.insert(W.getThemed().blobs, batchBtn)
        else
            lbl.Size = UDim2.new(1, -14, 1, 0)
            lbl.Position = UDim2.new(0, 14, 0, 0)
        end

        -- With batch edit, batchBtn takes the right 50 px; clickBtn covers the rest, so
        -- the header has no dead zone.
        local clickBtn = Instance.new("TextButton")
        clickBtn.Name = "ClickExpand"
        clickBtn.BackgroundTransparency = 1
        clickBtn.Text = ""
        clickBtn.Size = hasBatchEdit and UDim2.new(1, -70, 1, 0) or UDim2.new(1, 0, 1, 0)
        clickBtn.Parent = headerRow

        local subBody = Instance.new("Frame")
        subBody.Name = "SubBody"
        subBody.BackgroundTransparency = 1
        subBody.Size = UDim2.new(1, 0, 0, 0)
        subBody.AutomaticSize = Enum.AutomaticSize.Y
        subBody.Visible = false
        subBody.LayoutOrder = 1
        subBody.Parent = wrapper
        addListLayout(subBody, "RowGap")

        local elements = {}
        for i, child in ipairs(children) do
            elements[child.key or child.label] = child.builder(subBody, i)
        end
        clickBtn.Activated:Connect(function()
            subBody.Visible = not subBody.Visible
            arrow.Text = subBody.Visible and "▼" or "▶"
        end)

        local getCheckedAxes = nil
        if hasBatchEdit then
            getCheckedAxes = function()
                local checked = {}
                for _, child in ipairs(children) do
                    local key = child.key or child.label
                    local elem = elements[key]
                    if elem and elem.row and elem.row:GetAttribute("Checked") then
                        table.insert(checked, key)
                    end
                end
                return checked
            end
        end

        return outerBlob, elements, batchBtn, getCheckedAxes
    end

    function W.makeSlider(parent, minVal, maxVal, defaultVal, onChanged, fmt, logScale)
        fmt = fmt or "%.2f"
        local c = Instance.new("Frame")
        c.Name = "Slider"
        c.BackgroundTransparency = 1
        c.Size = UDim2.new(1, 0, 0, 28)
        c.Parent = parent
        local valLbl = Instance.new("TextBox")
        valLbl.Name = "Val"
        valLbl.BackgroundTransparency = 1
        valLbl.Text = string.format(fmt, defaultVal)
        valLbl.TextColor3 = T.BrightGold
        valLbl.Font = T.Font
        valLbl.TextSize = 16
        valLbl.TextXAlignment = Enum.TextXAlignment.Center
        valLbl.Size = UDim2.new(1, 0, 0, 16)
        valLbl.ClearTextOnFocus = false
        valLbl.BorderSizePixel = 0
        valLbl.Parent = c
        local track = W.makeBlob("Track", c, UDim2.new(1, -4, 0, 6))
        track.Position = UDim2.new(0, 2, 0, 18)
        local fill = Instance.new("Frame")
        fill.Name = "Fill"
        fill.BackgroundColor3 = T.SliderFill or Color3.fromRGB(180, 60, 60)
        fill.BackgroundTransparency = 0.3
        fill.BorderSizePixel = 0
        fill.Size = UDim2.new(0.5, 0, 1, 0)
        fill.Parent = track
        addCorner(fill, UDim.new(0, 3))
        table.insert(W.getThemed().fills, fill)
        local handle = Instance.new("TextButton")
        handle.Name = "Handle"
        W.paint(handle, "BackgroundColor3", "BrightGold")
        handle.BackgroundTransparency = 0.1
        handle.Text = ""
        handle.Size = UDim2.new(0, 8, 0, 10)
        handle.Position = UDim2.new(0.5, -4, 0, -2)
        handle.BorderSizePixel = 0
        handle.Parent = track
        addCorner(handle, UDim.new(0, 4))
        -- Log scale for multiplicative sliders (resize / retime: 0.5x to 2x, 1x centred).
        local logRatio = logScale and math.log(maxVal / minVal) or 0
        local function valToAlpha(v)
            if logScale then
                return math.clamp(math.log(v / minVal) / logRatio, 0, 1)
            end
            return math.clamp((v - minVal) / (maxVal - minVal), 0, 1)
        end
        local function alphaToVal(a)
            if logScale then
                return minVal * math.exp(a * logRatio)
            end
            return minVal + (maxVal - minVal) * a
        end
        local cur = defaultVal
        local function setVal(v, silent)
            cur = v
            local a = valToAlpha(v)
            fill.Size = UDim2.new(a, 0, 1, 0)
            handle.Position = UDim2.new(a, -4, 0, -2)
            valLbl.Text = string.format(fmt, v)
            if not silent and onChanged then
                onChanged(v)
            end
        end
        local dragging = false
        local function upd(input)
            local ap = track.AbsolutePosition.X
            local as = track.AbsoluteSize.X
            if as == 0 then
                return
            end
            setVal(alphaToVal(math.clamp((input.Position.X - ap) / as, 0, 1)))
        end
        handle.InputBegan:Connect(function(i)
            if i.UserInputType == Enum.UserInputType.MouseButton1 then
                dragging = true
            end
        end)
        handle.InputEnded:Connect(function(i)
            if i.UserInputType == Enum.UserInputType.MouseButton1 then
                dragging = false
            end
        end)
        track.InputBegan:Connect(function(i)
            if i.UserInputType == Enum.UserInputType.MouseButton1 then
                dragging = true
                upd(i)
            end
        end)
        local c1 = UserInputService.InputChanged:Connect(function(i)
            if dragging and i.UserInputType == Enum.UserInputType.MouseMovement then
                upd(i)
            end
        end)
        local c2 = UserInputService.InputEnded:Connect(function(i)
            if i.UserInputType == Enum.UserInputType.MouseButton1 then
                dragging = false
            end
        end)
        local uisC = W.getUISConnections()
        table.insert(uisC, c1)
        table.insert(uisC, c2)
        -- Typed values may pass the slider's range (negatives and zero too); the handle
        -- clamps to its ends.
        valLbl.FocusLost:Connect(function()
            local raw = valLbl.Text:gsub("[^%d%.%-]", "")
            local n = tonumber(raw)
            if n then
                setVal(n)
            end
        end)
        setVal(defaultVal, true)
        return c, valLbl, setVal, function()
            return cur
        end
    end
    function W.addCollapseButton(header, bodyItems, opts)
        opts = opts or {}
        local arrow = Instance.new("TextButton")
        arrow.Name = "CollapseArrow"
        arrow.BackgroundTransparency = 1
        arrow.Text = "▼"
        arrow.TextColor3 = T.DarkGold
        arrow.Font = T.Font
        arrow.TextSize = 8
        arrow.Size = UDim2.new(0, 14, 1, 0)
        if not opts.anchorLeft then
            arrow.AnchorPoint = Vector2.new(1, 0)
        end
        if type(opts.arrowPos) == "function" then
            W.lay(arrow, "Position", opts.arrowPos)
        else
            arrow.Position = opts.arrowPos or UDim2.new(1, -16, 0, 0)
        end
        arrow.ZIndex = 3
        arrow.Parent = header
        if not C.MODE.Structure.Classic then
            -- The same line chevron the section headers use; the text stays as the state.
            W.lay(arrow, "Size", function()
                return UDim2.new(0, LAYOUT.IconSlot, 1, 0)
            end)
            W.attachChevron(arrow)
        end
        local expanded = true
        local lastExpandedSize = opts.expandedSize -- updated on collapse
        arrow.Activated:Connect(function()
            expanded = not expanded
            arrow.Text = expanded and "▼" or "▶"
            for _, item in ipairs(bodyItems) do
                item.Visible = expanded
            end
            if opts.panel and lastExpandedSize then
                local collapsed = type(opts.collapsedSize) == "function" and opts.collapsedSize() or opts.collapsedSize
                local colW = collapsed and collapsed.X.Offset or lastExpandedSize.X.Offset
                local colH = collapsed and collapsed.Y.Offset or 38
                if expanded then
                    opts.panel.Size = lastExpandedSize
                else
                    -- The size to expand back to: the user's own, not one a push holds it
                    -- at (PanelPush).
                    lastExpandedSize = W.restingSize(opts.panel)
                    opts.panel.Size = UDim2.new(0, colW, 0, colH)
                end
                local expH = lastExpandedSize.Y.Offset
                local delta = expH - colH
                -- Bottom-anchored panels (AnchorPoint.Y > 0) keep their top edge still.
                if opts.panel.AnchorPoint.Y > 0 then
                    local p = opts.panel.Position
                    local shift = expanded and delta or -delta
                    opts.panel.Position = UDim2.new(p.X.Scale, p.X.Offset, p.Y.Scale, p.Y.Offset + shift)
                end
            end
        end)
        return arrow
    end
end
