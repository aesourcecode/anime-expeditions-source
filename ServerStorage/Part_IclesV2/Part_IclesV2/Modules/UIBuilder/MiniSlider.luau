--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    Compact horizontal slider for panel headers (graph editor and inventory scale): track, fill,
    handle and value label in one frame. Callers theme its parts and disconnect `slider.conns`.
    MiniSlider.new(parent, theme, opts) -> slider
      opts: name, min, max, default, width (96), height (16), fmt ("%.2fx"), zIndex (1),
            labelWidth (28), onChanged(value) per move, onRelease(value) on mouse-up after a drag
      slider.frame / track / fill / handle / label / conns, set(value, silent), get(),
      onChanged / onRelease (reassignable)
    MiniSlider.bindPanelScale(slider, panel, theme, applyFn, baseScale)
      A drag shows the panel's outline at the slider's value; applyFn(value) runs on release, as
      applying live would rescale the slider under the cursor. The outline is baseScale (1) x value.
]]

local UserInputService = game:GetService("UserInputService")

local MiniSlider = {}

local LABEL_W = 28
local TRACK_H = 6

local function addCorner(instance, radius)
    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, radius)
    corner.Parent = instance
end

function MiniSlider.new(parent, theme, opts)
    local width = opts.width or 96
    local height = opts.height or 16
    local zIndex = opts.zIndex or 1
    local fmt = opts.fmt or "%.2fx"
    local minVal, maxVal = opts.min, opts.max
    local labelWidth = opts.labelWidth or LABEL_W

    local frame = Instance.new("Frame")
    frame.Name = opts.name or "MiniSlider"
    frame.BackgroundTransparency = 1
    frame.Size = UDim2.new(0, width, 0, height)
    frame.ZIndex = zIndex
    frame.Parent = parent

    local label = Instance.new("TextLabel")
    label.Name = "Val"
    label.BackgroundTransparency = 1
    label.TextColor3 = theme.MutedGold
    label.Font = theme.Font
    label.TextSize = 8
    label.TextXAlignment = Enum.TextXAlignment.Right
    label.Size = UDim2.new(0, labelWidth, 1, 0)
    label.Position = UDim2.new(1, -labelWidth, 0, 0)
    label.ZIndex = zIndex + 1
    label.Parent = frame

    local track = Instance.new("Frame")
    track.Name = "Track"
    track.BorderSizePixel = 0
    track.BackgroundColor3 = theme.BlobBg
    track.BackgroundTransparency = theme.BlobAlpha
    track.Size = UDim2.new(1, -(labelWidth + 4), 0, TRACK_H)
    track.Position = UDim2.new(0, 0, 0.5, -TRACK_H / 2)
    track.ZIndex = zIndex + 1
    track.Parent = frame
    addCorner(track, 3)

    local fill = Instance.new("Frame")
    fill.Name = "Fill"
    fill.BorderSizePixel = 0
    fill.BackgroundColor3 = theme.SliderFill or theme.Gold
    fill.BackgroundTransparency = 0.3
    fill.Size = UDim2.new(0.5, 0, 1, 0)
    fill.ZIndex = zIndex + 2
    fill.Parent = track
    addCorner(fill, 3)

    local handle = Instance.new("Frame")
    handle.Name = "Handle"
    handle.BorderSizePixel = 0
    handle.BackgroundColor3 = theme.BrightGold
    handle.BackgroundTransparency = 0.1
    handle.Size = UDim2.new(0, 8, 0, 10)
    handle.AnchorPoint = Vector2.new(0.5, 0.5)
    handle.Position = UDim2.new(0.5, 0, 0.5, 0)
    handle.ZIndex = zIndex + 3
    handle.Parent = track
    addCorner(handle, 4)

    -- One invisible button the full height of the frame catches clicks anywhere along the
    -- track.
    local hit = Instance.new("TextButton")
    hit.Name = "Hit"
    hit.Text = ""
    hit.BackgroundTransparency = 1
    hit.AutoButtonColor = false
    hit.Size = UDim2.new(1, 0, 0, height)
    hit.Position = UDim2.new(0, 0, 0.5, -height / 2)
    hit.ZIndex = zIndex + 4
    hit.Parent = track

    local slider = { frame = frame, track = track, fill = fill, handle = handle, label = label, conns = {} }
    slider.onChanged = opts.onChanged
    slider.onRelease = opts.onRelease

    local current = opts.default or minVal
    local dragging = false

    function slider.set(value, silent)
        current = math.clamp(value, minVal, maxVal)
        local alpha = (current - minVal) / (maxVal - minVal)
        fill.Size = UDim2.new(alpha, 0, 1, 0)
        handle.Position = UDim2.new(alpha, 0, 0.5, 0)
        label.Text = string.format(fmt, current)
        if not silent and slider.onChanged then
            slider.onChanged(current)
        end
    end

    function slider.get()
        return current
    end

    local function updateFromInput(input)
        local trackX, trackW = track.AbsolutePosition.X, track.AbsoluteSize.X
        if trackW <= 0 then
            return
        end
        slider.set(minVal + (maxVal - minVal) * math.clamp((input.Position.X - trackX) / trackW, 0, 1))
    end

    hit.InputBegan:Connect(function(input)
        if input.UserInputType ~= Enum.UserInputType.MouseButton1 then
            return
        end
        dragging = true
        updateFromInput(input)
    end)
    table.insert(
        slider.conns,
        UserInputService.InputChanged:Connect(function(input)
            if dragging and input.UserInputType == Enum.UserInputType.MouseMovement then
                updateFromInput(input)
            end
        end)
    )
    table.insert(
        slider.conns,
        UserInputService.InputEnded:Connect(function(input)
            if not dragging or input.UserInputType ~= Enum.UserInputType.MouseButton1 then
                return
            end
            dragging = false
            if slider.onRelease then
                slider.onRelease(current)
            end
        end)
    )

    slider.set(current, true)
    return slider
end

-- Product of the UIScales above `panel` (Position / AbsolutePosition live in that space).
local function outerScale(panel)
    local scale = 1
    local node = panel.Parent
    while node and node:IsA("GuiBase2d") do
        local uiScale = node:FindFirstChildOfClass("UIScale")
        if uiScale then
            scale = scale * uiScale.Scale
        end
        node = node.Parent
    end
    return math.max(scale, 0.01)
end

local function makePreview(panel, theme)
    local preview = Instance.new("Frame")
    preview.Name = "ScalePreview"
    preview.BackgroundColor3 = theme.Gold
    preview.BackgroundTransparency = 0.85
    preview.BorderSizePixel = 0
    preview.ZIndex = 100
    preview.Visible = false
    local stroke = Instance.new("UIStroke")
    stroke.Color = theme.Gold
    stroke.Thickness = 1
    stroke.Parent = preview
    addCorner(preview, 8)
    preview.Parent = panel:FindFirstAncestorOfClass("ScreenGui") or panel.Parent
    return preview
end

function MiniSlider.bindPanelScale(slider, panel, theme, applyFn, baseScale)
    local preview
    slider.onChanged = function(value)
        if not preview or not preview.Parent then
            preview = makePreview(panel, theme)
        end
        local outer = outerScale(panel)
        local ownScale = panel:FindFirstChildOfClass("UIScale")
        local size = panel.AbsoluteSize / outer / (ownScale and ownScale.Scale or 1) * value * (baseScale or 1)
        local position = panel.AbsolutePosition / outer
        preview.Position = UDim2.new(0, position.X, 0, position.Y)
        preview.Size = UDim2.new(0, size.X, 0, size.Y)
        preview.Visible = true
    end
    slider.onRelease = function(value)
        if preview then
            preview.Visible = false
        end
        applyFn(value)
    end
end

return MiniSlider
