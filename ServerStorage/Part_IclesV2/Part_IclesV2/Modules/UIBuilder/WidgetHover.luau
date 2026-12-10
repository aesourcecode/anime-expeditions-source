--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    WidgetHover  -  hover and focus feedback of the plugin's rows and fields.
    Loaded by Widgets.luau; receives the shared Widgets table and adds:
      Widgets.wireFieldStates(field, textBox)   outline feedback on a field (none in Classic)
      Widgets.wireRowHover(row, label)          faint fill and brighter label on a property row
      Widgets.clearRowHover()                   unlights the lit row
    MouseEnter reaches a row or field even while something is drawn over it, so both ignore a
    cursor that something else covers (Widgets.pointerBlocked, WidgetPointer).
]]

local C = require(script.Parent.Constants)
local Skin = require(script.Parent.Skin)
local T = C.T

return function(Widgets)
    -- `textBox` is optional. Classic has no field feedback.
    function Widgets.wireFieldStates(field, textBox)
        local stroke = field:FindFirstChildOfClass("UIStroke")
        if not stroke or C.MODE.Structure.Classic then
            return
        end
        local hovered = false
        local focused = false

        -- From the outline at rest: the theme's border, or a Custom outline layer's
        -- (Skin). Hover and focus show at the theme's border opacity, so an outline faint
        -- at rest still answers.
        local function repaint()
            local rest = Skin.outline(stroke)
            local thickness = rest and rest.thickness or 1
            if focused then
                stroke.Color = T.Focus
                stroke.Thickness = thickness + 1
                stroke.Transparency = T.BorderAlpha
            elseif hovered then
                stroke.Color = T.OutlineHover
                stroke.Thickness = thickness
                stroke.Transparency = T.BorderAlpha
            else
                stroke.Color = rest and rest.color or T.Border
                stroke.Thickness = thickness
                stroke.Transparency = rest and rest.transparency or T.BorderAlpha
            end
        end

        field.MouseEnter:Connect(function()
            if Widgets.pointerBlocked(field) then
                return
            end
            hovered = true
            repaint()
        end)
        field.MouseLeave:Connect(function()
            hovered = false
            repaint()
        end)
        if textBox then
            textBox.Focused:Connect(function()
                focused = true
                repaint()
            end)
            textBox.FocusLost:Connect(function()
                focused = false
                repaint()
            end)
        end
    end

    -- How faint the hover fill is: the text colour laid over the row at this
    -- transparency.
    local ROW_HOVER_TRANSPARENCY = 0.94

    -- Unlights the lit row. One row is lit at a time, so lighting another also clears a
    -- row whose MouseLeave was missed (it is not sent while the list scrolls under the
    -- cursor).
    local _unlightRow = nil
    function Widgets.clearRowHover()
        if _unlightRow then
            _unlightRow()
        end
        _unlightRow = nil
    end

    function Widgets.wireRowHover(row, label)
        Widgets.paint(row, "BackgroundColor3", "TextPrimary")
        Widgets.addCorner(row)

        local function unlight()
            row.BackgroundTransparency = 1
            label.TextColor3 = T.MutedGold
        end
        row.MouseEnter:Connect(function()
            -- Wired on every row; the structure says whether rows light (it may change in
            -- place).
            if Widgets.pointerBlocked(row) or not C.MODE.Structure.RowHover then
                return
            end
            if _unlightRow ~= unlight then
                Widgets.clearRowHover()
            end
            _unlightRow = unlight
            row.BackgroundTransparency = ROW_HOVER_TRANSPARENCY
            label.TextColor3 = T.BrightGold
        end)
        row.MouseLeave:Connect(function()
            if _unlightRow == unlight then
                Widgets.clearRowHover()
            end
        end)
    end
end
