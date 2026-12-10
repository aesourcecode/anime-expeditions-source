--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    Pick  -  the Theme Editor's Pick: the next press on the plugin's UI opens the part that edits what
    was pressed. While picking, a clear layer over the UI follows the pointer: the widget under it is
    outlined and its part named; a press picks it, Escape or the right button gives up.
      Pick.widgetAt(themed, point) -> inst, surface   the smallest shown registered widget (Skin's
          surfaces) under a screen point, or nil
      Pick.start(screenGui, themed, options)   options: { partOf(surface) -> key, label(key) -> text,
          onPicked(key), onDone() }; onDone runs however the picking ends
      Pick.stop()
]]

local UserInputService = game:GetService("UserInputService")

local C = require(script.Parent.Parent.Constants)
local Skin = require(script.Parent.Parent.Skin)
local TypeScale = require(script.Parent.Parent.TypeScale)
local T = C.T

local Pick = {}

-- Above every panel and menu of the plugin.
local LAYER_Z = 1000

local active = nil

-- Whether the widget and every ancestor up to its ScreenGui are visible.
local function shown(inst)
    local node = inst
    while node and not node:IsA("LayerCollector") do
        if node:IsA("GuiObject") and not node.Visible then
            return false
        end
        node = node.Parent
    end
    return node ~= nil
end

-- The part of a widget its surface draws: a scrolling list is registered as a scroll bar,
-- whose bar is the strip at its right edge; any other widget, all of it.
local function rectOf(inst, surface)
    local position, size = inst.AbsolutePosition, inst.AbsoluteSize
    if surface == "scrollBar" and inst:IsA("ScrollingFrame") then
        local bar = math.max(inst.ScrollBarThickness, 4)
        return Vector2.new(position.X + size.X - bar, position.Y), Vector2.new(bar, size.Y)
    end
    return position, size
end

function Pick.widgetAt(themed, point)
    local best, bestSurface, bestArea = nil, nil, math.huge
    Skin.eachSurface(themed, function(inst, surface)
        if not (inst.Parent and inst:IsA("GuiObject")) then
            return
        end
        local position, size = rectOf(inst, surface)
        if
            point.X >= position.X
            and point.Y >= position.Y
            and point.X < position.X + size.X
            and point.Y < position.Y + size.Y
        then
            local area = size.X * size.Y
            if area < bestArea and shown(inst) then
                best, bestSurface, bestArea = inst, surface, area
            end
        end
    end)
    return best, bestSurface
end

function Pick.stop()
    if not active then
        return
    end
    local done = active.onDone
    for _, connection in ipairs(active.connections) do
        connection:Disconnect()
    end
    active.layer:Destroy()
    active = nil
    if done then
        done()
    end
end

function Pick.start(screenGui, themed, options)
    Pick.stop()
    -- Screen pixels to the UI's units (the ScreenGui's UIScale), for the outline's place.
    local uiScale = screenGui:FindFirstChildOfClass("UIScale")
    local scale = uiScale and uiScale.Scale or 1

    local layer = Instance.new("TextButton")
    layer.Name = "_ThemePick"
    layer.Text = ""
    layer.AutoButtonColor = false
    layer.BackgroundTransparency = 1
    layer.Size = UDim2.new(1 / scale, 0, 1 / scale, 0)
    layer.ZIndex = LAYER_Z
    layer.Parent = screenGui

    local outline = Instance.new("Frame")
    outline.Name = "Outline"
    outline.BackgroundTransparency = 1
    outline.Visible = false
    outline.ZIndex = LAYER_Z + 1
    outline.Parent = layer
    local stroke = Instance.new("UIStroke")
    stroke.Color = T.Focus
    stroke.Thickness = 2
    stroke.Parent = outline

    local tag = Instance.new("TextLabel")
    tag.Name = "Tag"
    tag.AutomaticSize = Enum.AutomaticSize.XY
    tag.BackgroundColor3 = T.Focus
    tag.TextColor3 = T.OnAccent
    tag.ZIndex = LAYER_Z + 2
    tag.Visible = false
    TypeScale.style(tag, "Caption")
    tag.Parent = layer
    local padding = Instance.new("UIPadding")
    padding.PaddingLeft = UDim.new(0, 4)
    padding.PaddingRight = UDim.new(0, 4)
    padding.Parent = tag

    active = { layer = layer, onDone = options.onDone, connections = {} }
    local current = nil

    local function follow(point)
        local inst, surface = Pick.widgetAt(themed, point)
        current = surface and options.partOf(surface) or nil
        outline.Visible = inst ~= nil
        tag.Visible = inst ~= nil
        if inst then
            local position, size = rectOf(inst, surface)
            outline.Position = UDim2.fromOffset(position.X / scale, position.Y / scale)
            outline.Size = UDim2.fromOffset(size.X / scale, size.Y / scale)
            tag.Text = options.label(current)
            tag.Position = UDim2.fromOffset(position.X / scale, position.Y / scale - 18)
        end
    end

    local connections = active.connections
    table.insert(
        connections,
        layer.InputChanged:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseMovement then
                follow(Vector2.new(input.Position.X, input.Position.Y))
            end
        end)
    )
    table.insert(
        connections,
        layer.InputBegan:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 then
                follow(Vector2.new(input.Position.X, input.Position.Y))
                local picked = current
                Pick.stop()
                if picked then
                    options.onPicked(picked)
                end
            elseif input.UserInputType == Enum.UserInputType.MouseButton2 then
                Pick.stop()
            end
        end)
    )
    table.insert(
        connections,
        UserInputService.InputBegan:Connect(function(input)
            if input.KeyCode == Enum.KeyCode.Escape then
                Pick.stop()
            end
        end)
    )
end

return Pick
