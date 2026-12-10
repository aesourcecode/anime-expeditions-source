--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    WidgetSegments  -  the segmented strip: a row of text segments of which some are lit, for the
    Inventory's list tabs, group switch and filter tabs and the bottom bar's panel toggles. Loaded by
    Widgets.luau; adds to W:
      makeSegmentStrip(parent, name) -> strip        field-coloured, outlined, laid out left to right
      makeSegment(strip, name, text, order, options) -> button
          options.fill   the segment shares the strip's spare width
          options.soft   lit is a faint accent tint under bright text, for a strip where several
                         segments only show a state (the bottom bar) and solid fills would outweigh it
      paintSegment(button, active)                   lights or dims a segment
    A lit segment is a solid accent fill with on-accent text unless soft, and wears the Custom mode's
    button layers (Skin.dressLit). An unlit one brightens under the cursor unless something covers it
    (W.pointerBlocked). The lit state is kept here and repainted after a theme change.
]]

local C = require(script.Parent.Constants)
local TypeScale = require(script.Parent.TypeScale)
local Skin = require(script.Parent.Skin)
local T = C.T

-- How see-through a soft segment's accent tint is.
local SOFT_FILL_TRANSPARENCY = 0.78

return function(W)
    -- Segment -> lit / under the cursor / soft. Weak keys: segments are destroyed and
    -- rebuilt.
    local activeOf = setmetatable({}, { __mode = "k" })
    local hoveredOf = setmetatable({}, { __mode = "k" })
    local softOf = setmetatable({}, { __mode = "k" })
    -- The themed table the repaint is registered in; a rebuild of the UI makes a new one.
    local registeredIn = nil

    local function paint(segment)
        local lit = activeOf[segment] == true
        if lit and softOf[segment] then
            segment.BackgroundTransparency = SOFT_FILL_TRANSPARENCY
            segment.TextColor3 = T.BrightGold
        elseif lit then
            segment.BackgroundTransparency = 0
            segment.TextColor3 = T.OnAccent
        else
            segment.BackgroundTransparency = 1
            segment.TextColor3 = hoveredOf[segment] and T.BrightGold or T.DarkGold
        end
        Skin.dressLit(segment, lit)
    end

    local function repaintAll()
        for segment in pairs(activeOf) do
            paint(segment)
        end
    end

    function W.makeSegmentStrip(parent, name)
        local strip = Instance.new("Frame")
        strip.Name = name
        strip.BorderSizePixel = 0
        W.paint(strip, "BackgroundColor3", "Field")
        strip.Parent = parent
        W.addCorner(strip)
        W.addStroke(strip)
        W.addPadding(strip, 2, 2, 2, 2)
        W.addListLayout(strip, 2, Enum.FillDirection.Horizontal)
        return strip
    end

    function W.makeSegment(strip, name, text, order, options)
        local themed = W.getThemed()
        if registeredIn ~= themed then
            registeredIn = themed
            table.insert(themed.repaints, repaintAll)
        end

        local segment = Instance.new("TextButton")
        segment.Name = name
        segment.Text = text
        segment.AutoButtonColor = false
        segment.BorderSizePixel = 0
        segment.AutomaticSize = Enum.AutomaticSize.X
        segment.Size = UDim2.new(0, 0, 1, 0)
        segment.LayoutOrder = order
        TypeScale.style(segment, "Button")
        W.paint(segment, "BackgroundColor3", "Accent")
        segment.Parent = strip
        W.addCorner(segment, UDim.new(0, 4))
        W.addPadding(segment, 6, 6, 0, 0)
        if options and options.fill then
            local flex = Instance.new("UIFlexItem")
            flex.FlexMode = Enum.UIFlexMode.Fill
            flex.Parent = segment
        end

        activeOf[segment] = false
        softOf[segment] = (options and options.soft) or nil
        segment.MouseEnter:Connect(function()
            if W.pointerBlocked(segment) then
                return
            end
            hoveredOf[segment] = true
            paint(segment)
        end)
        segment.MouseLeave:Connect(function()
            hoveredOf[segment] = nil
            paint(segment)
        end)
        paint(segment)
        return segment
    end

    function W.paintSegment(segment, active)
        activeOf[segment] = active == true
        paint(segment)
    end
end
