--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    Property toggles for the Clipboard and Shifter panels: checkboxes, drag-select, select-all on
    headers and checkbox propagation. Loaded by Widgets.luau; adds buildPropToggles to W.
]]

local UserInputService = game:GetService("UserInputService")
local C = require(script.Parent.Constants)
local TypeScale = require(script.Parent.TypeScale)
local T = C.T
local LAYOUT = C.LAYOUT

return function(W)
    -- Row sizes: Classic's compact boxed rows, or plain rows at the mode's text size.
    -- arrow: width of a category's arrow. indent: how far a category's rows sit in.
    local function metrics()
        if C.MODE.Structure.Classic then
            return { classic = true, row = 16, head = 18, check = 14, arrow = 14, indent = 8, gap = 1 }
        end
        local row = LAYOUT.Row - 4
        return { classic = false, row = row, head = row, check = 20, arrow = 16, indent = 16, gap = 0 }
    end

    -- A row's surface: a boxed blob in Classic, otherwise a bare frame that lights under
    -- the cursor. heightKey: the metrics() entry for its height ("row" or "head"), which
    -- follows the layout.
    local function makeRowSurface(name, parent, heightKey)
        if C.MODE.Structure.Classic then
            return W.makeBlob(name, parent, UDim2.new(1, 0, 0, metrics()[heightKey]))
        end
        local row = Instance.new("Frame")
        row.Name = name
        row.BorderSizePixel = 0
        row.BackgroundTransparency = 1
        W.lay(row, "Size", function()
            return UDim2.new(1, 0, 0, metrics()[heightKey])
        end)
        W.paint(row, "BackgroundColor3", "FieldHover")
        row.Parent = parent
        W.addCorner(row)
        row.MouseEnter:Connect(function()
            if W.pointerBlocked(row) then
                return
            end
            row.BackgroundTransparency = 0
        end)
        row.MouseLeave:Connect(function()
            row.BackgroundTransparency = 1
        end)
        return row
    end

    -- Text at the mode's size; Classic keeps the literal size its builder set.
    local function styleText(label, role)
        if not C.MODE.Structure.Classic then
            TypeScale.style(label, role)
        end
    end

    local _dragConnection = nil
    local _allDragStates = {}

    function W.resetDragState()
        _allDragStates = {}
        if _dragConnection then
            _dragConnection:Disconnect()
            _dragConnection = nil
        end
    end

    -- rightInset (a number, or a function that follows the layout) keeps the box clear of
    -- a chevron at the header's right end.
    local function makeChk(parent, rightInset)
        local c = Instance.new("TextLabel")
        c.Name = "Chk"
        c.BackgroundTransparency = 1
        c.Text = "☐"
        c.TextColor3 = T.DarkGold
        c.Font = T.Font
        c.TextSize = 10
        c.AnchorPoint = Vector2.new(1, 0)
        W.layProps(c, function()
            return {
                Size = UDim2.new(0, metrics().check, 1, 0),
                Position = UDim2.new(1, -2 - (W.measure(rightInset) or 0), 0, 0)
            }
        end)
        c.ZIndex = 3
        c.Parent = parent
        styleText(c, "Label")
        return c
    end

    local function setChk(chk, on)
        chk.Text = on and "☑" or "☐"
        chk.TextColor3 = on and T.Gold or T.DarkGold
    end

    local function allSelected(body)
        for _, d in ipairs(body:GetDescendants()) do
            if d:GetAttribute("Selected") == false then
                return false
            end
        end
        return true
    end

    local function makePropToggle(parent, propName, layoutOrder, dragState, onChanged, displayNames)
        local sizes = metrics()
        local row = makeRowSurface(propName .. "Tog", parent, "row")
        row.LayoutOrder = layoutOrder
        row:SetAttribute("Selected", false)
        row:SetAttribute("PropRow", true)
        row:SetAttribute("PropKey", propName) -- raw key for the Clipboard and Shifter lookups

        -- ToolPanels.wireSearch reads the row's first TextLabel as its name: the label
        -- comes before the box.
        local displayName = displayNames and displayNames[propName] or propName
        local label = W.makeLabel("L", row, displayName, T.MutedGold, T.Font, 8)
        label.Position = UDim2.new(0, 4, 0, 0)
        if not sizes.classic then
            label.Size = UDim2.new(1, -(sizes.check + 8), 1, 0)
        end
        styleText(label, "Label")

        local chk = makeChk(row)

        local function apply(sel)
            row:SetAttribute("Selected", sel)
            setChk(chk, sel)
            if onChanged then
                onChanged()
            end
        end

        local btn = Instance.new("TextButton")
        btn.Name = "Click"
        btn.BackgroundTransparency = 1
        btn.Text = ""
        btn.Size = UDim2.new(1, 0, 1, 0)
        btn.Parent = row

        -- MouseButton1Down toggles at once and arms the drag: a sweep across rows sets
        -- each to the first click's new state (dragState.mode). Activated would wait for
        -- the release.
        btn.MouseButton1Down:Connect(function()
            local newSel = not row:GetAttribute("Selected")
            dragState.active = true
            dragState.mode = newSel
            apply(newSel)
        end)

        btn.MouseEnter:Connect(function()
            -- Rows already in the drag's state are skipped: MouseEnter fires again on
            -- every re-entry.
            if dragState.active and row:GetAttribute("Selected") ~= dragState.mode and not W.pointerBlocked(btn) then
                apply(dragState.mode)
            end
        end)
        return row
    end

    local function makeSubSection(parent, name, order)
        local container = Instance.new("Frame")
        container.Name = name:gsub("%s+", "") .. "Sub"
        container.BackgroundTransparency = 1
        container.Size = UDim2.new(1, 0, 0, 0)
        container.AutomaticSize = Enum.AutomaticSize.Y
        container.LayoutOrder = order
        container.Parent = parent
        W.addListLayout(container, 0)
        local sizes = metrics()

        -- Header: ToolPanels.wireSearch finds it and its Arrow by name.
        local head = makeRowSurface("Header", container, "head")
        head.LayoutOrder = 0

        local arrow = W.makeLabel("Arrow", head, "▶", T.DarkGold, T.Font, 7)
        arrow.Size = UDim2.new(0, sizes.arrow - 2, 1, 0)
        arrow.Position = UDim2.new(0, 2, 0, 0)
        styleText(arrow, "Caption")

        local title = W.makeLabel("Title", head, name, T.MutedGold, T.Font, 9)
        title.Position = UDim2.new(0, sizes.arrow, 0, 0)
        if not sizes.classic then
            title.Size = UDim2.new(1, -(sizes.arrow + sizes.check + 8), 1, 0)
        end
        styleText(title, "Label")

        local body = Instance.new("Frame")
        body.Name = "Body"
        body.BackgroundTransparency = 1
        body.Size = UDim2.new(1, 0, 0, 0)
        body.AutomaticSize = Enum.AutomaticSize.Y
        body.LayoutOrder = 1
        body.Visible = false
        body.Parent = container
        W.addListLayout(body, sizes.gap)
        W.addPadding(body, sizes.indent, 2, 0, 0)

        -- Collapses on the arrow only.
        local collapseBtn = Instance.new("TextButton")
        collapseBtn.Name = "Toggle"
        collapseBtn.BackgroundTransparency = 1
        collapseBtn.Text = ""
        collapseBtn.Size = UDim2.new(0, sizes.arrow, 1, 0)
        collapseBtn.Parent = head
        collapseBtn.Activated:Connect(function()
            body.Visible = not body.Visible
            arrow.Text = body.Visible and "▼" or "▶"
        end)

        return body, head
    end

    -- leftSlot / rightSlot: the header's ends left to its collapse arrow, wherever the
    -- mode puts it (numbers, or functions that follow the layout).
    local function wireSelectAll(head, body, leftSlot, onChanged, rightSlot)
        local hchk = makeChk(head, rightSlot)

        -- Select-all button covers the title area, clear of the arrow.
        local selBtn = Instance.new("TextButton")
        selBtn.Name = "SelectAll"
        selBtn.BackgroundTransparency = 1
        selBtn.Text = ""
        W.layProps(selBtn, function()
            local aw = W.measure(leftSlot) or 18
            return { Size = UDim2.new(1, -(aw + (W.measure(rightSlot) or 0)), 1, 0), Position = UDim2.new(0, aw, 0, 0) }
        end)
        selBtn.ZIndex = 2
        selBtn.Parent = head

        selBtn.Activated:Connect(function()
            -- Any row off: select all; else clear all.
            local on = not allSelected(body)

            -- Expands on select, collapses on deselect.
            local ar = head:FindFirstChild("Arrow")
            body.Visible = on
            if ar then
                ar.Text = on and "▼" or "▶"
            end

            for _, d in ipairs(body:GetDescendants()) do
                if d:GetAttribute("Selected") ~= nil then
                    d:SetAttribute("Selected", on)
                end
                if d.Name == "Chk" and d:IsA("TextLabel") then
                    setChk(d, on)
                end
            end
            setChk(hchk, on)

            if onChanged then
                onChanged()
            end
        end)

        return hchk
    end

    local function makeRefresher(body, chk)
        return function()
            setChk(chk, allSelected(body))
        end
    end

    -- Returns the list's frame and, per category, addGroup(title, order, rows,
    -- attributes): a folded group of its own inside that category, added after the build
    -- (Modules/ClipSlots: a Blender state, a decal layer). rows: { {key, label} };
    -- attributes are set on every row. Its header ticks the group, and a tick in it
    -- reaches the category's and the list's boxes.

    function W.buildPropToggles(parent, propList, sectionName, order, displayNames)
        local container, body, head = W.makeSection(parent, sectionName, order, false)

        -- Drag state shared by the type's rows.
        local dragState = { active = false, mode = false }
        table.insert(_allDragStates, dragState)
        if not _dragConnection then
            _dragConnection = UserInputService.InputEnded:Connect(function(input)
                if input.UserInputType == Enum.UserInputType.MouseButton1 then
                    for _, ds in ipairs(_allDragStates) do
                        ds.active = false
                    end
                end
            end)
        end

        -- Type-level select-all, wired after the sub-sections so ticks propagate.
        -- W.makeSection puts the collapse arrow in the first 18 px in Classic, else in
        -- the row indent or at the right end.
        local sizes = metrics()
        local function leftSlot()
            if C.MODE.Structure.Classic then
                return 18
            end
            return C.MODE.Structure.ChevronSide == "Left" and LAYOUT.RowIndent or 0
        end
        local function rightSlot()
            if C.MODE.Structure.Classic then
                return 0
            end
            return C.MODE.Structure.ChevronSide == "Left" and 0 or LAYOUT.IconSlot
        end
        local typeChk = wireSelectAll(head, body, leftSlot, nil, rightSlot)
        local refreshTypeChk = makeRefresher(body, typeChk)

        local groups = {}
        if #propList > 0 and type(propList[1]) == "table" then
            -- Sectioned list: { name, props } per category.
            for si, sec in ipairs(propList) do
                local secBody, secHead = makeSubSection(body, sec.name, si)
                local secChk = wireSelectAll(secHead, secBody, sizes.arrow, refreshTypeChk)
                local refreshSecChk = makeRefresher(secBody, secChk)

                -- A change refreshes the category's box, then the type's.
                local function onPropChanged()
                    refreshSecChk()
                    refreshTypeChk()
                end

                for pi, pn in ipairs(sec.props) do
                    makePropToggle(secBody, pn, pi, dragState, onPropChanged, displayNames)
                end

                groups[sec.name] = function(title, groupOrder, rows, attributes)
                    local groupBody, groupHead = makeSubSection(secBody, title, groupOrder)
                    local groupChk = wireSelectAll(groupHead, groupBody, sizes.arrow, onPropChanged)
                    local refreshGroupChk = makeRefresher(groupBody, groupChk)
                    local function onRowChanged()
                        refreshGroupChk()
                        onPropChanged()
                    end
                    local labels = {}
                    for _, entry in ipairs(rows) do
                        labels[entry.key] = entry.label
                    end
                    for index, entry in ipairs(rows) do
                        local row = makePropToggle(groupBody, entry.key, index, dragState, onRowChanged, labels)
                        for name, value in pairs(attributes or {}) do
                            row:SetAttribute(name, value)
                        end
                    end
                    onPropChanged()
                    return groupBody
                end
            end
        else
            -- A flat list.
            for i, pn in ipairs(propList) do
                makePropToggle(body, pn, i, dragState, refreshTypeChk, displayNames)
            end
        end

        return container, groups
    end
end
