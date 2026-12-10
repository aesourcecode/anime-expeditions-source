--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    Axis widget factories (graph rows, input rows, inline axis selectors). Loaded by Widgets.luau;
    adds them to W.
]]

local C = require(script.Parent.Constants)
local T = C.T
local LAYOUT = C.LAYOUT

-- The theme's colour for an axis, read at call time: each mode sets its own
-- (Constants.refresh).
local function axisColor(axis)
    return T["Axis" .. axis] or T.MutedGold
end

-- A muted tint of an axis colour, for the selected state.
local function axisSelectedBg(color)
    local h, s, v = color:ToHSV()
    return Color3.fromHSV(h, math.min(s * 0.6, 1), v * 0.25)
end

-- How much of the axis colour a selected pill's fill takes, and how thick the leading
-- axis's ring is.
local SELECTED_TINT = 0.35
local LEADER_RING = 2

return function(W)
    local addCorner, addStroke = W.addCorner, W.addStroke
    -- Cross-file: ThemeApply's axis-button repaint reads each registered { btn, color,
    -- selBg } and the button's `_selected` (set by the makeInlineAxis* below) to pick the
    -- selected paint.
    local function trackAxis(btn, color, selBg)
        table.insert(W.getThemed().axisButtons, { btn = btn, color = color, selBg = selBg })
        -- The ring the leading axis wears outside Classic, named SelectedStroke so
        -- paintAxis and makeInlineAxisGraphSelect tell the looks apart. Made and dropped
        -- with the structure (Relayout).
        W.layEach(btn, function()
            local outline = btn:FindFirstChild("SelectedStroke")
            if C.MODE.Structure.AxisOutline and not outline then
                outline = Instance.new("UIStroke")
                outline.Name = "SelectedStroke"
                outline.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
                outline.Thickness = LEADER_RING
                W.paint(outline, "Color", "BrightGold")
                outline.Enabled = false
                outline.Parent = btn
                -- The plain look's leading stroke goes with it.
                local plain = btn:FindFirstChild("PrimaryStroke")
                if plain then
                    plain:Destroy()
                end
            elseif not C.MODE.Structure.AxisOutline and outline then
                outline:Destroy()
            end
        end)
    end

    -- Paints an axis pill. state: true on, false off, nil mixed. Outside Classic the
    -- leading axis (`_primary`) alone takes a solid axis fill and a ring in the text
    -- colour.
    local function paintAxis(button, color, selBg, state)
        local outline = button:FindFirstChild("SelectedStroke")
        if not state then
            button.BackgroundColor3 = T.BlobBg
            button.BackgroundTransparency = T.BlobAlpha
            button.TextColor3 = state == nil and T.MutedGold or T.DarkGold
            if outline then
                outline.Enabled = false
            end
            return
        end
        if not outline then
            button.BackgroundColor3 = selBg
            button.BackgroundTransparency = 0.15
            button.TextColor3 = color
            return
        end
        local live = T["Axis" .. button.Text] or color
        local primary = button:GetAttribute("_primary") == true
        button.BackgroundColor3 = primary and live or T.Field:Lerp(live, SELECTED_TINT)
        button.BackgroundTransparency = 0
        button.TextColor3 = primary and T.Panel or live
        outline.Color = T.BrightGold
        outline.Enabled = primary
    end
    -- ThemeApply repaints every registered pill through this after a theme change.
    W.paintAxisButton = paintAxis

    function W.makeAxisGraphRow(parent, axis, color, order, withCheckbox)
        local row = Instance.new("Frame")
        row.Name = axis .. "Row"
        row.BackgroundTransparency = 1
        row.Size = UDim2.new(1, 0, 0, LAYOUT.RowHeight)
        row.LayoutOrder = order or 0
        row.Parent = parent

        local xOffset = 18
        local checkbox = nil

        if withCheckbox then
            checkbox = Instance.new("TextButton")
            checkbox.Name = "Checkbox"
            checkbox.BackgroundColor3 = T.BlobBg
            checkbox.BackgroundTransparency = T.BlobAlpha
            checkbox.Text = ""
            checkbox.Size = UDim2.new(0, 14, 0, 14)
            checkbox.Position = UDim2.new(0, 0, 0.5, -7)
            checkbox.BorderSizePixel = 0
            checkbox.AutoButtonColor = false
            checkbox.Parent = row
            addCorner(checkbox, UDim.new(0, 3))
            addStroke(checkbox)
            local checkMark = Instance.new("TextLabel")
            checkMark.Name = "Mark"
            checkMark.BackgroundTransparency = 1
            checkMark.Text = ""
            checkMark.TextColor3 = color
            checkMark.Font = Enum.Font.GothamBold
            checkMark.TextSize = 10
            checkMark.Size = UDim2.new(1, 0, 1, 0)
            checkMark.Parent = checkbox
            table.insert(W.getThemed().axisColored, { inst = checkMark, prop = "TextColor3", axis = axis })
            row:SetAttribute("Checked", false)
            checkbox.Activated:Connect(function()
                local checked = not row:GetAttribute("Checked")
                row:SetAttribute("Checked", checked)
                checkMark.Text = checked and "✓" or ""
                checkbox.BackgroundColor3 = checked and T.Selected or T.BlobBg
            end)
            xOffset = 34 -- past the checkbox
        end

        local axLbl = Instance.new("TextButton")
        axLbl.Name = "AxisLabel"
        axLbl.BackgroundTransparency = 1
        axLbl.Text = axis
        axLbl.TextColor3 = color
        axLbl.Font = T.Font
        axLbl.TextSize = 11
        axLbl.Size = UDim2.new(0, 16, 1, 0)
        axLbl.Position = UDim2.new(0, xOffset - 18, 0, 0)
        axLbl.Parent = row
        if withCheckbox then
            axLbl.Position = UDim2.new(0, 16, 0, 0)
        end

        local gBtn, gFrame, selLbl = W.makeSelectButton(axis, nil, color)
        gFrame.Position = UDim2.new(0, xOffset, 0, 0)
        gFrame.Size = UDim2.new(1, -xOffset, 1, 0)
        gFrame.Parent = row
        return {
            row = row,
            axisBtn = axLbl,
            graphBtn = gBtn,
            graphFrame = gFrame,
            selectLabel = selLbl,
            checkbox = checkbox
        }
    end

    function W.makeAxisInputRow(parent, axis, color, order, placeholder)
        local row = Instance.new("Frame")
        row.Name = axis .. "Row"
        row.BackgroundTransparency = 1
        row.Size = UDim2.new(1, 0, 0, LAYOUT.RowHeight)
        row.LayoutOrder = order or 0
        row.Parent = parent
        local axLbl = Instance.new("TextLabel")
        axLbl.Name = "AxisLabel"
        axLbl.BackgroundTransparency = 1
        axLbl.Text = axis
        axLbl.TextColor3 = color
        axLbl.Font = T.Font
        axLbl.TextSize = 11
        axLbl.Size = UDim2.new(0, 16, 1, 0)
        axLbl.Parent = row
        local wrap = W.makeBlob("InputWrap", row, UDim2.new(1, -18, 1, 0))
        wrap.Position = UDim2.new(0, 18, 0, 0)
        local tb = Instance.new("TextBox")
        tb.Name = "Input"
        tb.BackgroundTransparency = 1
        tb.Text = "0, 0"
        tb.PlaceholderText = placeholder or "min, max"
        tb.TextColor3 = T.BrightGold
        tb.PlaceholderColor3 = T.DarkGold
        tb.Font = T.Font
        tb.TextSize = 10
        tb.TextXAlignment = Enum.TextXAlignment.Left
        tb.ClearTextOnFocus = false
        tb.Size = UDim2.new(1, -8, 1, 0)
        tb.Position = UDim2.new(0, 4, 0, 0)
        tb.BorderSizePixel = 0
        tb.Parent = wrap
        return { row = row, input = tb }
    end

    -- axis_select: [Label] [X][Y][Z] [Edit] [...], for graph properties.
    function W.makeInlineAxisSelect(parent, key, axes, order)
        local row = Instance.new("Frame")
        row.Name = key .. "Row"
        row.BackgroundTransparency = 1
        row.Size = UDim2.new(1, 0, 0, LAYOUT.RowHeight)
        row.LayoutOrder = order or 0
        row.Parent = parent

        local axBtns = {}
        local selected = {}
        local _onSelChanged = nil
        local btnWidth = LAYOUT.AxisPill
        for i, axis in ipairs(axes) do
            local color = axisColor(axis)
            local selBg = axisSelectedBg(color)
            local ab = Instance.new("TextButton")
            ab.Name = axis .. "Btn"
            ab.BackgroundColor3 = T.BlobBg
            ab.BackgroundTransparency = T.BlobAlpha
            ab.Text = axis
            ab.TextColor3 = T.DarkGold
            ab.Font = T.Font
            ab.TextSize = 10
            ab.Size = UDim2.new(0, btnWidth, 0, btnWidth)
            ab.Position = UDim2.new(0, (i - 1) * (btnWidth + 2), 0.5, -btnWidth / 2)
            ab.BorderSizePixel = 0
            ab.AutoButtonColor = false
            ab.Parent = row
            addCorner(ab, UDim.new(0, 3))
            selected[axis] = false
            ab:SetAttribute("_selected", false)
            ab.Activated:Connect(function()
                selected[axis] = not selected[axis]
                ab:SetAttribute("_selected", selected[axis])
                paintAxis(ab, color, selBg, selected[axis])
                if _onSelChanged then
                    _onSelChanged()
                end
            end)
            trackAxis(ab, color, selBg)
            axBtns[axis] = ab
        end

        local editOffset = #axes * (btnWidth + 2) + 2
        local editBtn, editFrame, editLbl, dotsBtn = W.makeSelectButton(key, nil, T.MutedGold)
        editFrame.Position = UDim2.new(0, editOffset, 0, 0)
        editFrame.Size = UDim2.new(1, -editOffset, 1, 0)
        editFrame.Parent = row

        local function getSelected()
            local result = {}
            for _, axis in ipairs(axes) do
                if selected[axis] then
                    table.insert(result, key .. axis)
                end
            end
            return result
        end

        local function setOnSelectionChanged(fn)
            _onSelChanged = fn
        end

        return {
            row = row,
            axisButtons = axBtns,
            editBtn = editBtn,
            editFrame = editFrame,
            selectLabel = editLbl,
            dotsBtn = dotsBtn,
            getSelected = getSelected,
            setOnSelectionChanged = setOnSelectionChanged
        }
    end

    -- axis_graph_select: [Label] [X][Y][Z] [value] [...], for graph-style axis
    -- properties.
    function W.makeInlineAxisGraphSelect(parent, key, axes, order)
        local row = Instance.new("Frame")
        row.Name = key .. "Row"
        row.BackgroundTransparency = 1
        row.Size = UDim2.new(1, 0, 0, LAYOUT.RowHeight)
        row.LayoutOrder = order or 0
        row.Parent = parent

        local axBtns = {}
        -- Click order: selectedOrder[1] is the primary axis, whose graph the shared field
        -- shows.
        local selectedOrder = {}
        local _onSelChanged = nil
        local btnWidth = LAYOUT.AxisPill
        local primaryStrokes = {} -- made on demand

        local function updatePrimaryIndicator()
            for _, axis in ipairs(axes) do
                local ab = axBtns[axis]
                if not ab then
                    continue
                end
                if ab:FindFirstChild("SelectedStroke") then
                    ab:SetAttribute("_primary", selectedOrder[1] == axis)
                    local color = axisColor(axis)
                    paintAxis(ab, color, axisSelectedBg(color), ab:GetAttribute("_selected") == true)
                    continue
                end
                local stroke = primaryStrokes[axis]
                if selectedOrder[1] == axis then
                    -- Primary: a bright stroke, made again if a ring look dropped it.
                    if not stroke or stroke.Parent ~= ab then
                        stroke = Instance.new("UIStroke")
                        stroke.Name = "PrimaryStroke"
                        stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
                        stroke.Thickness = 1.5
                        stroke.Parent = ab
                        primaryStrokes[axis] = stroke
                    end
                    stroke.Color = axisColor(axis)
                    stroke.Transparency = 0.2
                    stroke.Enabled = true
                else
                    if stroke then
                        stroke.Enabled = false
                    end
                end
            end
        end

        for i, axis in ipairs(axes) do
            local color = axisColor(axis)
            local selBg = axisSelectedBg(color)
            local ab = Instance.new("TextButton")
            ab.Name = axis .. "Btn"
            ab.BackgroundColor3 = T.BlobBg
            ab.BackgroundTransparency = T.BlobAlpha
            ab.Text = axis
            ab.TextColor3 = T.DarkGold
            ab.Font = T.Font
            ab.TextSize = 10
            ab.Size = UDim2.new(0, btnWidth, 0, btnWidth)
            ab.Position = UDim2.new(0, (i - 1) * (btnWidth + 2), 0.5, -btnWidth / 2)
            ab.BorderSizePixel = 0
            ab.AutoButtonColor = false
            ab.Parent = row
            addCorner(ab, UDim.new(0, 3))
            ab:SetAttribute("_selected", false)
            ab.Activated:Connect(function()
                local wasSelected = false
                for j, a in ipairs(selectedOrder) do
                    if a == axis then
                        table.remove(selectedOrder, j)
                        wasSelected = true
                        break
                    end
                end
                if not wasSelected then
                    table.insert(selectedOrder, axis)
                end
                local isOn = not wasSelected
                ab:SetAttribute("_selected", isOn)
                paintAxis(ab, color, selBg, isOn)
                updatePrimaryIndicator()
                if _onSelChanged then
                    _onSelChanged()
                end
            end)
            trackAxis(ab, color, selBg)
            axBtns[axis] = ab
        end

        -- The more button, then the TextBox, in Widgets.makeGraphRow's order.
        local editOffset = #axes * (btnWidth + 2) + 2
        local blob = W.makeBlob(key .. "Graph", row, UDim2.new(1, -editOffset, 1, 0))
        blob.Position = UDim2.new(0, editOffset, 0, 0)
        local input = Instance.new("TextBox")
        input.Name = key .. "Input"
        input.BackgroundTransparency = 1
        input.Text = ""
        input.PlaceholderText = ""
        input.TextColor3 = T.BrightGold
        input.PlaceholderColor3 = T.DarkGold
        input.Font = T.Font
        input.TextSize = 11
        input.TextXAlignment = Enum.TextXAlignment.Left
        input.ClearTextOnFocus = false
        input.Size = UDim2.new(1, -22, 1, 0)
        input.Position = UDim2.new(0, 18, 0, 0)
        input.BorderSizePixel = 0
        input.Parent = blob
        local dotsBtn = Instance.new("TextButton")
        dotsBtn.Name = "DotsBtn"
        dotsBtn.BackgroundTransparency = 1
        dotsBtn.Text = "\u{22EF}"
        dotsBtn.TextColor3 = T.BrightGold
        dotsBtn.TextTransparency = 0
        dotsBtn.Font = T.Font
        dotsBtn.TextSize = 14
        dotsBtn.Size = UDim2.new(0, 18, 1, 0)
        dotsBtn.Position = UDim2.new(0, 0, 0, 0)
        dotsBtn.ZIndex = 3
        dotsBtn.Parent = blob

        local function getSelected()
            local result = {}
            for _, axis in ipairs(selectedOrder) do
                table.insert(result, key .. axis)
            end
            return result
        end

        local function getPrimary()
            if #selectedOrder > 0 then
                return key .. selectedOrder[1]
            end
            return nil
        end

        local function setOnSelectionChanged(fn)
            _onSelChanged = fn
        end

        return {
            row = row,
            axisButtons = axBtns,
            input = input,
            dotsBtn = dotsBtn,
            getSelected = getSelected,
            getPrimary = getPrimary,
            setOnSelectionChanged = setOnSelectionChanged
        }
    end

    -- axis_input: [Label] [X][Y][Z] [input], for value properties. evenAttrs (optional):
    -- each pill gets a dot toggling that config attribute, wired through `evenButtons`
    -- (PropertyInputs).
    function W.makeInlineAxisInput(parent, key, axes, order, placeholder, evenAttrs)
        local row = Instance.new("Frame")
        row.Name = key .. "Row"
        row.BackgroundTransparency = 1
        row.Size = UDim2.new(1, 0, 0, LAYOUT.RowHeight)
        row.LayoutOrder = order or 0
        row.Parent = parent

        local axBtns = {}
        local evenBtns = {}
        local selected = {}
        local _onSelChanged = nil
        local btnWidth = LAYOUT.AxisPill
        for i, axis in ipairs(axes) do
            local color = axisColor(axis)
            local selBg = axisSelectedBg(color)
            local ab = Instance.new("TextButton")
            ab.Name = axis .. "Btn"
            ab.BackgroundColor3 = T.BlobBg
            ab.BackgroundTransparency = T.BlobAlpha
            ab.Text = axis
            ab.TextColor3 = T.DarkGold
            ab.Font = T.Font
            ab.TextSize = 10
            ab.Size = UDim2.new(0, btnWidth, 0, btnWidth)
            ab.Position = UDim2.new(0, (i - 1) * (btnWidth + 2), 0.5, -btnWidth / 2)
            ab.BorderSizePixel = 0
            ab.AutoButtonColor = false
            ab.Parent = row
            addCorner(ab, UDim.new(0, 3))
            selected[axis] = false
            ab:SetAttribute("_selected", false)
            ab.Activated:Connect(function()
                selected[axis] = not selected[axis]
                ab:SetAttribute("_selected", selected[axis])
                paintAxis(ab, color, selBg, selected[axis])
                if _onSelChanged then
                    _onSelChanged()
                end
            end)
            trackAxis(ab, color, selBg)
            axBtns[axis] = ab

            -- A child of the pill, a ZIndex above; a click flips `_even`, which the
            -- connector writes to config.
            if evenAttrs and evenAttrs[axis] then
                local dot = Instance.new("TextButton")
                dot.Name = "Even"
                dot.Size = UDim2.new(0, 5, 0, 5)
                dot.Position = UDim2.new(1, -6, 0, 1)
                dot.BackgroundColor3 = T.DarkGold
                dot.BackgroundTransparency = 0.4
                dot.Text = ""
                dot.BorderSizePixel = 0
                dot.AutoButtonColor = false
                dot.ZIndex = (ab.ZIndex or 1) + 1
                dot.Parent = ab
                addCorner(dot, UDim.new(1, 0))
                dot:SetAttribute("_even", false)
                dot:SetAttribute("_evenAttr", evenAttrs[axis])
                dot:SetAttribute("_axis", axis)
                evenBtns[axis] = dot
                table.insert(W.getThemed().evenDots, dot)
            end
        end

        local inputOffset = #axes * (btnWidth + 2) + 2
        local inputWrap = W.makeBlob("InputWrap", row, UDim2.new(1, -inputOffset, 1, 0))
        inputWrap.Position = UDim2.new(0, inputOffset, 0, 0)
        local tb = Instance.new("TextBox")
        tb.Name = "Input"
        tb.BackgroundTransparency = 1
        tb.Text = ""
        tb.PlaceholderText = placeholder or "value"
        tb.TextColor3 = T.BrightGold
        tb.PlaceholderColor3 = T.DarkGold
        tb.Font = T.Font
        tb.TextSize = 10
        tb.TextXAlignment = Enum.TextXAlignment.Left
        tb.ClearTextOnFocus = false
        tb.Size = UDim2.new(1, -8, 1, 0)
        tb.Position = UDim2.new(0, 4, 0, 0)
        tb.BorderSizePixel = 0
        tb.Parent = inputWrap

        local function getSelected()
            local result = {}
            for _, axis in ipairs(axes) do
                if selected[axis] then
                    table.insert(result, key .. axis)
                end
            end
            return result
        end

        local function setOnSelectionChanged(fn)
            _onSelChanged = fn
        end

        return {
            row = row,
            axisButtons = axBtns,
            evenButtons = evenBtns,
            input = tb,
            getSelected = getSelected,
            setOnSelectionChanged = setOnSelectionChanged
        }
    end

    -- link_axes: [Label] Pos [X][Y][Z] Rot [X][Y][Z], toggles kept on the items'
    -- attributes; groups = { {prefix, attrs = {X = attrName, ...}}, ... }; Populate
    -- repaints through setState(attrName, state).
    function W.makeInlineAxisToggle(parent, key, groups)
        local frame = Instance.new("Frame")
        frame.Name = key .. "Toggles"
        frame.BackgroundTransparency = 1
        frame.Size = UDim2.new(1, -LAYOUT.ContentOffset, 0, LAYOUT.RowHeight)
        frame.Parent = parent
        local buttons = {}
        local paint = {}
        local x = 0
        local classic = C.MODE.Structure.Classic
        local PREFIX = 24
        local GROUP_GAP = 6
        for groupIndex, group in ipairs(groups) do
            -- Classic places prefixes and pills at fixed offsets; other modes give each
            -- group an equal share.
            local holder = frame
            if not classic then
                holder = Instance.new("Frame")
                holder.Name = group.prefix
                holder.BackgroundTransparency = 1
                holder.Size = UDim2.new(1 / #groups, -GROUP_GAP, 1, 0)
                holder.Position = UDim2.new((groupIndex - 1) / #groups, 0, 0, 0)
                holder.Parent = frame
                x = 0
            end
            local prefix = Instance.new("TextLabel")
            prefix.BackgroundTransparency = 1
            prefix.Text = group.prefix
            prefix.TextColor3 = T.MutedGold
            prefix.Font = T.Font
            prefix.TextSize = 9
            prefix.TextXAlignment = Enum.TextXAlignment.Left
            prefix.Size = UDim2.new(0, PREFIX, 1, 0)
            prefix.Position = UDim2.new(0, x, 0, 0)
            prefix.Parent = holder
            x += PREFIX
            for axisIndex, axis in ipairs({ "X", "Y", "Z" }) do
                local attrName = group.attrs[axis]
                local color = axisColor(axis)
                local selBg = axisSelectedBg(color)
                local ab = Instance.new("TextButton")
                ab.Name = attrName
                ab.BackgroundColor3 = selBg
                ab.BackgroundTransparency = 0.15
                ab.Text = axis
                ab.TextColor3 = color
                ab.Font = T.Font
                ab.TextSize = 10
                ab.Size = UDim2.new(0, LAYOUT.AxisPill, 0, LAYOUT.AxisPill)
                ab.Position = UDim2.new(0, x, 0.5, -LAYOUT.AxisPill / 2)
                if not classic then
                    -- A third of what the prefix leaves, never wider than a normal pill.
                    local slot = (axisIndex - 1) / 3
                    ab.Size = UDim2.new(1 / 3, -(PREFIX / 3 + 2), 0, LAYOUT.AxisPill)
                    ab.Position = UDim2.new(slot, PREFIX * (1 - slot), 0.5, -LAYOUT.AxisPill / 2)
                    local limit = Instance.new("UISizeConstraint")
                    limit.MaxSize = Vector2.new(LAYOUT.AxisPill, LAYOUT.AxisPill)
                    limit.Parent = ab
                end
                ab.BorderSizePixel = 0
                ab.AutoButtonColor = false
                ab.Parent = holder
                addCorner(ab, UDim.new(0, 3))
                ab:SetAttribute("_selected", true)
                trackAxis(ab, color, selBg)
                paintAxis(ab, color, selBg, true)
                buttons[attrName] = ab
                paint[attrName] = function(state)
                    ab:SetAttribute("_selected", state == true)
                    paintAxis(ab, color, selBg, state)
                end
                x += LAYOUT.AxisPill + 2
            end
            x += GROUP_GAP
        end
        local function setState(attrName, state)
            local fn = paint[attrName]
            if fn then
                fn(state)
            end
        end
        return { frame = frame, buttons = buttons, setState = setState }
    end
end
