--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    WidgetToggle  -  the on/off control: a switch or a checkbox, by theme mode.
    Loaded by Widgets.luau; receives the shared Widgets table and adds paintToggle, makeToggle
    and makeToggleInBlob to it.
]]

local C = require(script.Parent.Constants)
local TypeScale = require(script.Parent.TypeScale)
local Skin = require(script.Parent.Skin)
local T = C.T
local LAYOUT = C.LAYOUT

return function(Widgets)
    local addCorner, addStroke = Widgets.addCorner, Widgets.addStroke

    -- Distance between the knob and the track edge in a switch (Constants fits the knob
    -- by it).
    local KNOB_INSET = C.TOGGLE_KNOB_INSET

    -- Repaints a toggle from its IsOn and _toggleMixed attributes in the active mode's
    -- style. The mark keeps the name "Dot": a knob Frame in a switch, a tick TextLabel in
    -- a checkbox.
    function Widgets.paintToggle(toggle)
        local mark = toggle:FindFirstChild("Dot")
        if not mark then
            return
        end
        local isOn = toggle:GetAttribute("IsOn") == true
        local mixed = toggle:GetAttribute("_toggleMixed") == true
        local stroke = toggle:FindFirstChildOfClass("UIStroke")
        -- A Custom outline layer's colour is the outline's at rest (Skin); a lit checkbox
        -- shows its state.
        local rest = stroke and Skin.outline(stroke)
        local restColor = rest and rest.color

        if mark:IsA("TextLabel") then
            toggle.BackgroundColor3 = isOn and T.ToggleOn or T.Field
            if stroke then
                stroke.Color = isOn and T.ToggleOn or restColor or T.ToggleOff
            end
            mark.TextColor3 = isOn and T.KnobOn or T.TextPrimary
            if mixed then
                mark.Text = "\u{2013}"
            elseif isOn then
                mark.Text = "\u{2713}"
            else
                mark.Text = ""
            end
            return
        end

        if stroke then
            stroke.Color = restColor or T.Border
        end
        -- The switch's own size: rows use the mode's switch, compact panels the compact
        -- one.
        local width = toggle.Size.X.Offset
        local knob = mark.Size.X.Offset
        if mixed then
            toggle.BackgroundColor3 = T.ToggleOff
            mark.BackgroundColor3 = T.Warning
            mark.Position = UDim2.new(0, (width - knob) / 2, 0.5, 0)
        elseif isOn then
            toggle.BackgroundColor3 = T.ToggleOn
            mark.BackgroundColor3 = T.KnobOn
            mark.Position = UDim2.new(0, width - knob - KNOB_INSET, 0.5, 0)
        else
            toggle.BackgroundColor3 = T.ToggleOff
            mark.BackgroundColor3 = T.KnobOff
            mark.Position = UDim2.new(0, KNOB_INSET, 0.5, 0)
        end
    end

    -- The compact switch size that panels without `roomy` lay their toggles out for.
    local COMPACT = { Width = 28, Height = 16, Knob = 12 }

    -- A switch's knob, or a checkbox's tick, named "Dot" (paintToggle).
    local function makeMark(toggle, check)
        local mark
        if check then
            mark = Instance.new("TextLabel")
            mark.BackgroundTransparency = 1
            mark.Size = UDim2.new(1, 0, 1, 0)
            TypeScale.style(mark, "Value")
        else
            mark = Instance.new("Frame")
            mark.AnchorPoint = Vector2.new(0, 0.5)
            mark.BorderSizePixel = 0
            addCorner(mark, UDim.new(1, 0))
        end
        mark.Name = "Dot"
        mark.Parent = toggle
        return mark
    end

    -- On/off control: a switch or a checkbox, by mode. State lives in the IsOn attribute
    -- so an outside SetAttribute repaints it; `_toggleMixed` marks a multi-selection that
    -- disagrees. `roomy` uses the mode's full-size control; without it the toggle keeps
    -- the compact size. Its size and its kind follow the layout (Relayout): a switch
    -- becomes a checkbox in place.
    function Widgets.makeToggle(name, parent, roomy)
        local function isCheck()
            return C.MODE.Structure.Toggle == "Check"
        end
        local toggle = Instance.new("TextButton")
        toggle.Name = name
        toggle.Text = ""
        Widgets.lay(toggle, "Size", function()
            local check = isCheck()
            local width = roomy and LAYOUT.ToggleWidth or (check and COMPACT.Height or COMPACT.Width)
            local height = roomy and LAYOUT.ToggleHeight or COMPACT.Height
            return UDim2.new(0, width, 0, height)
        end)
        toggle.BackgroundTransparency = T.BlobAlpha
        toggle.BorderSizePixel = 0
        toggle.AutoButtonColor = false
        if parent then
            toggle.Parent = parent
        end
        local corner = addCorner(toggle, UDim.new(1, 0))
        Widgets.lay(corner, "CornerRadius", function()
            return isCheck() and UDim.new(0, 4) or UDim.new(1, 0)
        end)
        addStroke(toggle)
        table.insert(Widgets.getThemed().toggles, toggle)

        local mark, markIsCheck = nil, nil
        Widgets.layEach(toggle, function()
            local check = isCheck()
            if check ~= markIsCheck then
                if mark then
                    mark:Destroy()
                end
                mark, markIsCheck = makeMark(toggle, check), check
            end
            if not check then
                local knob = roomy and LAYOUT.Knob or COMPACT.Knob
                mark.Size = UDim2.new(0, knob, 0, knob)
            end
            Widgets.paintToggle(toggle)
        end)

        toggle:SetAttribute("IsOn", false)
        toggle.Activated:Connect(function()
            toggle:SetAttribute("_toggleMixed", nil)
            toggle:SetAttribute("IsOn", not (toggle:GetAttribute("IsOn") == true))
        end)
        toggle:GetAttributeChangedSignal("IsOn"):Connect(function()
            Widgets.paintToggle(toggle)
        end)
        toggle:GetAttributeChangedSignal("_toggleMixed"):Connect(function()
            Widgets.paintToggle(toggle)
        end)
        Widgets.paintToggle(toggle)
        return toggle
    end

    -- A toggle in a row's value column. Classic boxes it like a field; the other modes
    -- use a plain frame, since a toggle needs no box.
    function Widgets.makeToggleInBlob(name, parent)
        if C.MODE.Structure.Classic then
            local blob = Widgets.makeBlob(name .. "Wrap", parent, UDim2.new(1, -LAYOUT.ContentOffset, 0, LAYOUT.Row))
            local boxed = Widgets.makeToggle(name, blob, true)
            boxed.Position = UDim2.new(0, 4, 0.5, -LAYOUT.ToggleHeight / 2)
            return boxed, blob
        end
        local wrap = Instance.new("Frame")
        wrap.Name = name .. "Wrap"
        wrap.BackgroundTransparency = 1
        Widgets.lay(wrap, "Size", function()
            return UDim2.new(1, -LAYOUT.ContentOffset, 0, LAYOUT.Row)
        end)
        if parent then
            wrap.Parent = parent
        end
        local toggle = Widgets.makeToggle(name, wrap, true)
        toggle.AnchorPoint = Vector2.new(0, 0.5)
        toggle.Position = UDim2.new(0, 0, 0.5, 0)
        return toggle, wrap
    end
end
