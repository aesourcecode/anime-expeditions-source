--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    CodeScroll  -  a box of code that scrolls: the Emit Code panel's, in ToolPanels and ToolLayouts/Panels.
    CodeScroll.hold(wrap, box, pad, thickness) -> list: fills `wrap` with a list that scrolls down only,
      holding the wrapping TextBox `box` as wide as the list and as tall as its text, `pad` from every
      edge (pixels, or a LAYOUT key). A change of text scrolls back to the top.
    A wrapped text's automatic height stops at its parent's room and a list gives only its window, so
    the box grows in a holder taller than any snippet and the canvas follows the box's height.
]]

local C = require(script.Parent.Constants)
local W = require(script.Parent.Widgets)
local T = C.T

local HOLDER_HEIGHT = 200000

local CodeScroll = {}

function CodeScroll.hold(wrap, box, pad, thickness)
    local scroll = Instance.new("ScrollingFrame")
    scroll.Name = "CodeScroll"
    scroll.BackgroundTransparency = 1
    scroll.BorderSizePixel = 0
    scroll.Size = UDim2.new(1, 0, 1, 0)
    scroll.CanvasSize = UDim2.new(0, 0, 0, 0)
    scroll.ScrollingDirection = Enum.ScrollingDirection.Y
    scroll.ScrollBarThickness = thickness
    scroll.ScrollBarImageColor3 = T.ScrollBar
    scroll.Parent = wrap
    W.addPadding(scroll, pad, pad, pad, pad)
    table.insert(W.getThemed().scrollbars, scroll)

    local holder = Instance.new("Frame")
    holder.Name = "Holder"
    holder.BackgroundTransparency = 1
    holder.Size = UDim2.new(1, 0, 0, HOLDER_HEIGHT)
    holder.Parent = scroll

    box.Position = UDim2.new(0, 0, 0, 0)
    box.Size = UDim2.new(1, 0, 0, 0)
    box.AutomaticSize = Enum.AutomaticSize.Y
    box.Parent = holder

    -- AbsoluteSize is in screen pixels and the canvas in the list's own: the holder's
    -- height, known in both, is the factor between them.
    box:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
        local holderHeight = holder.AbsoluteSize.Y
        if holderHeight <= 0 then
            return
        end
        scroll.CanvasSize = UDim2.new(0, 0, 0, box.AbsoluteSize.Y * HOLDER_HEIGHT / holderHeight + W.measure(pad) * 2)
    end)
    -- Other code is read from its first line.
    box:GetPropertyChangedSignal("Text"):Connect(function()
        scroll.CanvasPosition = Vector2.new(0, 0)
    end)
    return scroll
end

return CodeScroll
