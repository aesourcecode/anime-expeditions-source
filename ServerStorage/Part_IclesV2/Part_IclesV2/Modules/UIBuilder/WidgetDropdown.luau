--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    WidgetDropdown  -  the inline dropdown: a field that expands a floating option list. Loaded by
    Widgets.luau; adds makeDropdown, hideDropdownExpansion and openDropdown to it.
    The list shows up to MAX_VISIBLE_OPTIONS rows and scrolls beyond (Material has about 45). It
    opens under the field, or above where there is more room, inside the screen, scrolled to the
    current option.
]]

local C = require(script.Parent.Constants)
local TypeScale = require(script.Parent.TypeScale)
local InstanceMap = require(script.Parent.Parent.Part.InstanceMap)
local T = C.T
local LAYOUT = C.LAYOUT

local MAX_VISIBLE_OPTIONS = 10
-- The list opens under its field while at least this many rows fit there.
local MIN_ROWS_BELOW = 6
-- Kept clear between the list and the screen's top or bottom edge.
local SCREEN_MARGIN = 8
-- The list's own padding above and below its options.
local LIST_PAD = 3
local SCROLLBAR = 3

return function(Widgets)
    local addCorner, addStroke, addListLayout = Widgets.addCorner, Widgets.addStroke, Widgets.addListLayout

    local _activeDropdownExpansion = nil
    local _activeDropdownBtn = nil
    local _activeDropdownArrow = nil
    local _dropdownOptButtons = {}
    -- The ScrollingFrame a hover switched off, so a close from elsewhere can switch it
    -- back on.
    local _hoverScrollDisabled = nil

    local function hideDropdownExpansion()
        if _activeDropdownExpansion then
            _activeDropdownExpansion:Destroy()
            _activeDropdownExpansion = nil
        end
        if _activeDropdownArrow then
            _activeDropdownArrow.Text = "\u{25BC}"
        end
        if _hoverScrollDisabled and _hoverScrollDisabled.Parent then
            _hoverScrollDisabled.ScrollingEnabled = true
        end
        _hoverScrollDisabled = nil
        _activeDropdownBtn = nil
        _activeDropdownArrow = nil
        _dropdownOptButtons = {}
    end
    Widgets.hideDropdownExpansion = hideDropdownExpansion

    -- Field -> what a click on it does; Widgets.openDropdown uses it, as a script cannot
    -- click.
    local _toggleByField = InstanceMap.new()
    function Widgets.openDropdown(field)
        local toggle = _toggleByField:get(field)
        if toggle then
            toggle()
        end
    end

    local function _dropdownHL()
        return T.Selected
    end
    local function updateDropdownHighlight(selectedIdx)
        local hl = _dropdownHL()
        for i, ob in ipairs(_dropdownOptButtons) do
            ob.BackgroundColor3 = (i == selectedIdx) and hl or T.BlobBg
            ob.BackgroundTransparency = 0
            ob.TextColor3 = (i == selectedIdx) and T.BrightGold or T.MutedGold
        end
    end

    function Widgets.makeDropdown(name, parent, options, default)
        local f = Instance.new("TextButton")
        f.Name = name .. "Wrap"
        f.BackgroundColor3 = T.BlobBg
        f.BackgroundTransparency = T.BlobAlpha
        f.Text = ""
        Widgets.lay(f, "Size", function()
            return UDim2.new(1, -LAYOUT.ContentOffset, 0, LAYOUT.RowHeight)
        end)
        f.BorderSizePixel = 0
        f.AutoButtonColor = false
        if parent then
            f.Parent = parent
        end
        addCorner(f)
        addStroke(f)
        table.insert(Widgets.getThemed().blobs, f)
        -- A choice reads as a field, not a button (Skin): its own surface beats the
        -- blobs' class guess.
        table.insert(Widgets.getThemed().surfaces, { inst = f, surface = "field" })

        -- The wheel cycles options only after the pointer rests SCROLL_HOVER_DELAY
        -- seconds; 0: not hovering.
        local _hoverEnterAt = 0
        local SCROLL_HOVER_DELAY = 0.2

        -- Hovering switches off the parent's scroll so the wheel cycles options.
        -- PropertiesTabs switches its page host back on at every page change: a dropdown
        -- can leave with its page.
        f.MouseEnter:Connect(function()
            -- Covered by another panel or an open list: no hover, so the wheel cannot
            -- cycle it either.
            if Widgets.pointerBlocked(f) then
                return
            end
            _hoverEnterAt = os.clock()
            local scroll = f:FindFirstAncestorWhichIsA("ScrollingFrame")
            if scroll then
                scroll.ScrollingEnabled = false
                _hoverScrollDisabled = scroll
            end
        end)
        f.MouseLeave:Connect(function()
            _hoverEnterAt = 0
            local scroll = f:FindFirstAncestorWhichIsA("ScrollingFrame")
            if scroll then
                scroll.ScrollingEnabled = true
            end
            if _hoverScrollDisabled == scroll then
                _hoverScrollDisabled = nil
            end
        end)

        local lbl = Instance.new("TextLabel")
        lbl.Name = name
        lbl.BackgroundTransparency = 1
        lbl.Text = default or options[1] or ""
        lbl.TextColor3 = T.BrightGold
        lbl.TextXAlignment = Enum.TextXAlignment.Left
        lbl.TextTruncate = Enum.TextTruncate.AtEnd
        Widgets.layProps(lbl, function()
            return {
                Size = UDim2.new(1, -(LAYOUT.FieldPad + LAYOUT.IconSlot), 1, 0),
                Position = UDim2.new(0, LAYOUT.FieldPad, 0, 0)
            }
        end)
        TypeScale.style(lbl, "Value")
        lbl.Parent = f
        Widgets.wireFieldStates(f)

        local arrow = Instance.new("TextLabel")
        arrow.BackgroundTransparency = 1
        arrow.Text = "\u{25BC}"
        arrow.TextColor3 = T.DarkGold
        Widgets.layProps(arrow, function()
            return { Size = UDim2.new(0, LAYOUT.IconSlot, 1, 0), Position = UDim2.new(1, -LAYOUT.IconSlot, 0, 0) }
        end)
        TypeScale.style(arrow, "Caption")
        arrow.Parent = f

        local idx = 1
        for i, o in ipairs(options) do
            if o == default then
                idx = i
                break
            end
        end
        local _onChanged = nil

        local function setValue(newIdx)
            idx = newIdx
            lbl.Text = options[idx]
            if _onChanged then
                _onChanged(options[idx])
            end
        end

        f.InputChanged:Connect(function(input)
            if input.UserInputType ~= Enum.UserInputType.MouseWheel then
                return
            end
            if _hoverEnterAt == 0 or (os.clock() - _hoverEnterAt) < SCROLL_HOVER_DELAY then
                return
            end
            if Widgets.pointerBlocked(f) then
                return
            end
            if input.Position.Z > 0 then
                idx = idx % #options + 1
            else
                idx = (idx - 2) % #options + 1
            end
            setValue(idx)
            if _activeDropdownBtn == f then
                updateDropdownHighlight(idx)
            end
        end)

        local function toggleList()
            if _activeDropdownBtn == f then
                hideDropdownExpansion()
                return
            end
            hideDropdownExpansion()
            _activeDropdownBtn = f
            _activeDropdownArrow = arrow
            arrow.Text = "\u{25B2}"

            -- In the ScreenGui, clear of any ScrollingFrame's clipping.
            local sg = f:FindFirstAncestorOfClass("ScreenGui")
            if not sg then
                return
            end

            -- AbsolutePosition is in screen pixels; divide by UIScale to get ScreenGui
            -- coordinates
            local scale = 1
            local uiScaleObj = sg:FindFirstChildOfClass("UIScale")
            if uiScaleObj then
                scale = uiScaleObj.Scale
            end

            local absPos = f.AbsolutePosition
            local absSize = f.AbsoluteSize

            local optionStep = LAYOUT.Row + 1
            local fullHeight = #options * optionStep - 1 + LIST_PAD * 2
            local fieldTop = (absPos.Y - sg.AbsolutePosition.Y) / scale
            local fieldBottom = fieldTop + absSize.Y / scale
            local roomBelow = sg.AbsoluteSize.Y / scale - fieldBottom - SCREEN_MARGIN
            local roomAbove = fieldTop - SCREEN_MARGIN
            local screenHeight = sg.AbsoluteSize.Y / scale
            local height = math.min(fullHeight, MAX_VISIBLE_OPTIONS * optionStep - 1 + LIST_PAD * 2)
            local enoughBelow = math.min(fullHeight, MIN_ROWS_BELOW * optionStep)
            local opensAbove = roomBelow < enoughBelow and roomAbove > roomBelow
            local room = opensAbove and roomAbove or roomBelow
            height = math.max(math.min(height, room), optionStep)
            local listTop = opensAbove and (fieldTop - height) or fieldBottom
            -- A field that is itself partly off the screen still gets a list that is on
            -- it.
            listTop = math.clamp(listTop, SCREEN_MARGIN, math.max(screenHeight - height - SCREEN_MARGIN, SCREEN_MARGIN))

            local optFrame = Instance.new("ScrollingFrame")
            optFrame.Name = name .. "Options"
            optFrame.BackgroundColor3 = T.PanelBg
            optFrame.BackgroundTransparency = 0
            optFrame.BorderSizePixel = 0
            -- Sinks a press on the gaps between options, which would otherwise reach the
            -- panel behind.
            optFrame.Active = true
            optFrame.Position = UDim2.new(0, absPos.X / scale, 0, listTop)
            optFrame.Size = UDim2.new(0, absSize.X / scale, 0, height)
            optFrame.CanvasSize = UDim2.new(0, 0, 0, 0)
            optFrame.AutomaticCanvasSize = Enum.AutomaticSize.Y
            optFrame.ScrollingDirection = Enum.ScrollingDirection.Y
            optFrame.ScrollBarThickness = SCROLLBAR
            optFrame.ScrollBarImageColor3 = T.ScrollBar
            optFrame.VerticalScrollBarInset = Enum.ScrollBarInset.ScrollBar
            -- Above modal panels (HitFilterPanel, ConfigPanel at 200) and their children:
            -- the ScreenGui sorts siblings by ZIndex.
            optFrame.ZIndex = 250
            optFrame.Parent = sg
            addCorner(optFrame)
            addStroke(optFrame)
            addListLayout(optFrame, 1)

            local pad = Instance.new("UIPadding")
            pad.PaddingLeft = UDim.new(0, 4)
            pad.PaddingRight = UDim.new(0, 4)
            pad.PaddingTop = UDim.new(0, LIST_PAD)
            pad.PaddingBottom = UDim.new(0, LIST_PAD)
            pad.Parent = optFrame

            _activeDropdownExpansion = optFrame
            _dropdownOptButtons = {}

            for i, opt in ipairs(options) do
                local ob = Instance.new("TextButton")
                ob.Name = "Opt" .. i
                ob.BackgroundColor3 = (i == idx) and _dropdownHL() or T.BlobBg
                ob.BackgroundTransparency = 0
                ob.Text = opt
                ob.TextColor3 = (i == idx) and T.BrightGold or T.MutedGold
                ob.TextXAlignment = Enum.TextXAlignment.Left
                TypeScale.style(ob, "Value")
                ob.Size = UDim2.new(1, 0, 0, LAYOUT.Row)
                ob.BorderSizePixel = 0
                ob.LayoutOrder = i
                Widgets.addPadding(ob, 4, 4, 0, 0)
                ob.AutoButtonColor = true
                ob.ZIndex = 250
                ob.Parent = optFrame
                addCorner(ob, UDim.new(0, 3))
                table.insert(_dropdownOptButtons, ob)
                ob.Activated:Connect(function()
                    setValue(i)
                    hideDropdownExpansion()
                end)
            end

            -- Opens on the current option, centred when the list scrolls (CanvasPosition
            -- is in screen pixels).
            local centred = (idx - 1) * optionStep - (height - optionStep) / 2
            local furthest = math.max(fullHeight - height, 0)
            optFrame.CanvasPosition = Vector2.new(0, math.clamp(centred, 0, furthest) * scale)
        end
        f.Activated:Connect(toggleList)
        _toggleByField:set(f, toggleList)

        local function setOnChanged(fn)
            _onChanged = fn
        end
        return lbl, f, setOnChanged
    end
end
