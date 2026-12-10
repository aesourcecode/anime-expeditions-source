--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    ColorPicker BuildUI
    Builds Classic's HSV picker body and sets its fields on self.
]]

local CANVAS_W, CANVAS_H = 180, 120
local STRIP_W, STRIP_H = 18, 120
local PANEL_W = CANVAS_W + STRIP_W + 30

-- Widgets' addStroke registers the stroke for theme refresh; a local copy would not
-- repaint.
local Widgets = require(script.Parent.Parent.UIBuilder.Widgets)
local function addCorner(p, r)
    return Widgets.addCorner(p, r)
end
local function addStroke(p, T)
    return Widgets.addStroke(p)
end -- Widgets reads the theme itself

return function(self)
    local T = self._T

    local panel = Instance.new("Frame")
    panel.Name = "ColorPicker"
    panel.BackgroundColor3 = T.PanelBg
    panel.BackgroundTransparency = T.PanelAlpha
    panel.Position = UDim2.new(0.5, -PANEL_W / 2, 0.3, 0)
    panel.Size = UDim2.new(0, PANEL_W, 0, 0)
    panel.AutomaticSize = Enum.AutomaticSize.Y
    panel.Visible = false
    panel.ZIndex = 12
    panel.Active = true
    panel.Parent = self._screenGui
    addCorner(panel, "Big")
    addStroke(panel, T)
    local pad = Instance.new("UIPadding")
    pad.PaddingLeft = UDim.new(0, 8)
    pad.PaddingRight = UDim.new(0, 8)
    pad.PaddingTop = UDim.new(0, 6)
    pad.PaddingBottom = UDim.new(0, 6)
    pad.Parent = panel
    Instance.new("UIListLayout", panel).Padding = UDim.new(0, 4)
    panel:FindFirstChildOfClass("UIListLayout").SortOrder = Enum.SortOrder.LayoutOrder
    self._panel = panel

    local titleRow = Instance.new("Frame")
    titleRow.BackgroundTransparency = 1
    titleRow.Size = UDim2.new(1, 0, 0, 18)
    titleRow.LayoutOrder = 0
    titleRow.Parent = panel
    self._title = Instance.new("TextLabel")
    self._title.BackgroundTransparency = 1
    self._title.Text = "Select Color"
    self._title.TextColor3 = T.Gold
    self._title.Font = T.Font
    self._title.TextSize = 10
    self._title.TextXAlignment = Enum.TextXAlignment.Left
    -- A decal layer's title carries the layer's name, of any length: cut short of the
    -- close button.
    self._title.TextTruncate = Enum.TextTruncate.AtEnd
    self._title.Size = UDim2.new(1, -18, 1, 0)
    self._title.Parent = titleRow
    self._closeBtn = Instance.new("TextButton")
    self._closeBtn.BackgroundTransparency = 1
    self._closeBtn.Text = "X"
    self._closeBtn.TextColor3 = T.DarkGold
    self._closeBtn.Font = T.Font
    self._closeBtn.TextSize = 10
    self._closeBtn.Size = UDim2.new(0, 14, 1, 0)
    self._closeBtn.Position = UDim2.new(1, -14, 0, 0)
    self._closeBtn.ZIndex = 3
    self._closeBtn.Parent = titleRow
    local dragH = Instance.new("TextButton")
    dragH.BackgroundTransparency = 1
    dragH.Text = ""
    dragH.Size = UDim2.new(1, -18, 1, 0)
    dragH.ZIndex = 2
    dragH.Parent = titleRow
    self._dragHandle = dragH

    local canvasRow = Instance.new("Frame")
    canvasRow.BackgroundTransparency = 1
    canvasRow.Size = UDim2.new(1, 0, 0, CANVAS_H)
    canvasRow.LayoutOrder = 1
    canvasRow.Parent = panel

    -- White is part of the gradient compositing, not a theme colour: _noColorRemap keeps
    -- the theme's recolouring off it.
    local hsCanvas = Instance.new("Frame")
    hsCanvas.Name = "HSCanvas"
    hsCanvas.BackgroundColor3 = Color3.new(1, 1, 1)
    hsCanvas.BorderSizePixel = 0
    hsCanvas:SetAttribute("_noColorRemap", true)
    hsCanvas.Size = UDim2.new(0, CANVAS_W, 0, CANVAS_H)
    hsCanvas.ClipsDescendants = true
    hsCanvas.Parent = canvasRow
    addCorner(hsCanvas, UDim.new(0, 3))

    -- Left to right. The last stop is 0.999: fromHSV(1) wraps to fromHSV(0).
    local rainbowFrame = Instance.new("Frame")
    rainbowFrame.BackgroundColor3 = Color3.new(1, 1, 1)
    rainbowFrame:SetAttribute("_noColorRemap", true)
    rainbowFrame.BorderSizePixel = 0
    rainbowFrame.Size = UDim2.new(1, 0, 1, 0)
    rainbowFrame.Parent = hsCanvas
    local rainbowGrad = Instance.new("UIGradient")
    rainbowGrad.Rotation = 0
    rainbowGrad.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromHSV(0, 1, 1)),
        ColorSequenceKeypoint.new(1 / 6, Color3.fromHSV(1 / 6, 1, 1)),
        ColorSequenceKeypoint.new(2 / 6, Color3.fromHSV(2 / 6, 1, 1)),
        ColorSequenceKeypoint.new(3 / 6, Color3.fromHSV(3 / 6, 1, 1)),
        ColorSequenceKeypoint.new(4 / 6, Color3.fromHSV(4 / 6, 1, 1)),
        ColorSequenceKeypoint.new(5 / 6, Color3.fromHSV(5 / 6, 1, 1)),
        ColorSequenceKeypoint.new(1, Color3.fromHSV(0.999, 1, 1))
    })
    rainbowGrad.Parent = rainbowFrame

    -- White, transparent at the top: over the rainbow, saturation falls downward (read as
    -- 1 - cy).
    local whiteOverlay = Instance.new("Frame")
    whiteOverlay.BackgroundColor3 = Color3.new(1, 1, 1)
    whiteOverlay:SetAttribute("_noColorRemap", true)
    whiteOverlay.BorderSizePixel = 0
    whiteOverlay.Size = UDim2.new(1, 0, 1, 0)
    whiteOverlay.ZIndex = 2
    whiteOverlay.Parent = hsCanvas
    local whiteGrad = Instance.new("UIGradient")
    whiteGrad.Rotation = 90
    whiteGrad.Transparency = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 1),
        NumberSequenceKeypoint.new(1, 0)
    })
    whiteGrad.Parent = whiteOverlay

    local crosshair = Instance.new("TextLabel")
    crosshair.Name = "Cross"
    crosshair.BackgroundTransparency = 1
    crosshair.Text = "+"
    crosshair.TextColor3 = Color3.new(0, 0, 0)
    crosshair.TextStrokeColor3 = Color3.new(1, 1, 1)
    crosshair.TextStrokeTransparency = 0.5
    crosshair.Font = Enum.Font.GothamBold
    crosshair.TextSize = 16
    crosshair.Size = UDim2.new(0, 16, 0, 16)
    crosshair.AnchorPoint = Vector2.new(0.5, 0.5)
    crosshair.ZIndex = 5
    crosshair.Parent = hsCanvas
    self._crosshair = crosshair

    local canvasBtn = Instance.new("TextButton")
    canvasBtn.BackgroundTransparency = 1
    canvasBtn.Text = ""
    canvasBtn.Size = UDim2.new(1, 0, 1, 0)
    canvasBtn.ZIndex = 6
    canvasBtn.Parent = hsCanvas
    self._canvasBtn = canvasBtn

    -- Value strip: the current hue at the top, black at the bottom.
    local valStrip = Instance.new("Frame")
    valStrip.Name = "ValStrip"
    valStrip.BackgroundColor3 = Color3.fromHSV(0, 1, 1)
    valStrip.BorderSizePixel = 0
    valStrip.Size = UDim2.new(0, STRIP_W, 0, STRIP_H)
    valStrip.Position = UDim2.new(0, CANVAS_W + 8, 0, 0)
    valStrip.ClipsDescendants = true
    valStrip.Parent = canvasRow
    addCorner(valStrip, UDim.new(0, 3))
    local valGrad = Instance.new("UIGradient")
    valGrad.Rotation = 90
    valGrad.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)),
        ColorSequenceKeypoint.new(1, Color3.new(0, 0, 0))
    })
    valGrad.Parent = valStrip
    self._valStrip = valStrip
    self._valGrad = valGrad

    local valIndicator = Instance.new("Frame")
    valIndicator.Name = "Indicator"
    valIndicator.BackgroundColor3 = Color3.new(1, 1, 1)
    valIndicator.BorderSizePixel = 0
    valIndicator:SetAttribute("_noColorRemap", true)
    valIndicator.Size = UDim2.new(1, 4, 0, 3)
    valIndicator.AnchorPoint = Vector2.new(0, 0.5)
    valIndicator.Position = UDim2.new(0, -2, 0, 0)
    valIndicator.ZIndex = 3
    valIndicator.Parent = valStrip
    addCorner(valIndicator, UDim.new(0, 1))
    self._valIndicator = valIndicator

    local valBtn = Instance.new("TextButton")
    valBtn.BackgroundTransparency = 1
    valBtn.Text = ""
    valBtn.Size = UDim2.new(1, 0, 1, 0)
    valBtn.ZIndex = 4
    valBtn.Parent = valStrip
    self._valBtn = valBtn

    local previewRow = Instance.new("Frame")
    previewRow.BackgroundTransparency = 1
    previewRow.Size = UDim2.new(1, 0, 0, 24)
    previewRow.LayoutOrder = 2
    previewRow.Parent = panel
    self._preview = Instance.new("Frame")
    self._preview.Name = "Preview"
    self._preview.BackgroundColor3 = Color3.new(1, 1, 1)
    self._preview.Size = UDim2.new(0, 40, 0, 24)
    -- Shows the picked colour: the theme's recolouring pass leaves it alone.
    self._preview:SetAttribute("_noColorRemap", true)
    self._preview.BorderSizePixel = 0
    self._preview.Parent = previewRow
    addCorner(self._preview, UDim.new(0, 4))
    addStroke(self._preview, T)

    local function makeInputRow(parent, lbl1, lbl2, lo)
        local row = Instance.new("Frame")
        row.BackgroundTransparency = 1
        row.Size = UDim2.new(1, 0, 0, 18)
        row.LayoutOrder = lo
        row.Parent = parent
        local function makeField(label, xOff)
            local l = Instance.new("TextLabel")
            l.BackgroundTransparency = 1
            l.Text = label .. ":"
            l.TextColor3 = T.MutedGold
            l.Font = T.Font
            l.TextSize = 9
            l.Size = UDim2.new(0, 30, 1, 0)
            l.Position = UDim2.new(0, xOff, 0, 0)
            l.Parent = row
            local tb = Instance.new("TextBox")
            tb.BackgroundColor3 = T.BlobBg
            tb.BackgroundTransparency = T.BlobAlpha
            tb.Text = "0"
            tb.TextColor3 = T.BrightGold
            tb.Font = T.Font
            tb.TextSize = 9
            tb.TextXAlignment = Enum.TextXAlignment.Center
            tb.ClearTextOnFocus = false
            tb.Size = UDim2.new(0, 32, 1, 0)
            tb.Position = UDim2.new(0, xOff + 30, 0, 0)
            tb.BorderSizePixel = 0
            tb.Parent = row
            addCorner(tb, UDim.new(0, 3))
            return tb
        end
        return makeField(lbl1, 0), makeField(lbl2, CANVAS_W / 2)
    end

    local inputContainer = Instance.new("Frame")
    inputContainer.BackgroundTransparency = 1
    inputContainer.Size = UDim2.new(1, 0, 0, 0)
    inputContainer.AutomaticSize = Enum.AutomaticSize.Y
    inputContainer.LayoutOrder = 3
    inputContainer.Parent = panel
    local il = Instance.new("UIListLayout")
    il.Padding = UDim.new(0, 2)
    il.SortOrder = Enum.SortOrder.LayoutOrder
    il.Parent = inputContainer

    self._hueIn, self._redIn = makeInputRow(inputContainer, "Hue", "Red", 0)
    self._satIn, self._greenIn = makeInputRow(inputContainer, "Sat", "Green", 1)
    self._valIn, self._blueIn = makeInputRow(inputContainer, "Val", "Blue", 2)

    local hexRow = Instance.new("Frame")
    hexRow.BackgroundTransparency = 1
    hexRow.Size = UDim2.new(1, 0, 0, 18)
    hexRow.LayoutOrder = 4
    hexRow.Parent = panel
    local hexLbl = Instance.new("TextLabel")
    hexLbl.BackgroundTransparency = 1
    hexLbl.Text = "Hex:"
    hexLbl.TextColor3 = T.MutedGold
    hexLbl.Font = T.Font
    hexLbl.TextSize = 9
    hexLbl.Size = UDim2.new(0, 26, 1, 0)
    hexLbl.Parent = hexRow
    self._hexIn = Instance.new("TextBox")
    self._hexIn.BackgroundColor3 = T.BlobBg
    self._hexIn.BackgroundTransparency = T.BlobAlpha
    self._hexIn.Text = "#FFFFFF"
    self._hexIn.TextColor3 = T.BrightGold
    self._hexIn.Font = T.Font
    self._hexIn.TextSize = 9
    self._hexIn.TextXAlignment = Enum.TextXAlignment.Center
    self._hexIn.ClearTextOnFocus = false
    self._hexIn.Size = UDim2.new(1, -30, 1, 0)
    self._hexIn.Position = UDim2.new(0, 30, 0, 0)
    self._hexIn.BorderSizePixel = 0
    self._hexIn.Parent = hexRow
    addCorner(self._hexIn, UDim.new(0, 3))

    local btnRow = Instance.new("Frame")
    btnRow.BackgroundTransparency = 1
    btnRow.Size = UDim2.new(1, 0, 0, 22)
    btnRow.LayoutOrder = 5
    btnRow.Parent = panel
    local bl = Instance.new("UIListLayout")
    bl.Padding = UDim.new(0, 4)
    bl.FillDirection = Enum.FillDirection.Horizontal
    bl.SortOrder = Enum.SortOrder.LayoutOrder
    bl.Parent = btnRow

    local function makeBtn(name, text, color, lo)
        local b = Instance.new("TextButton")
        b.Name = name
        b.BackgroundColor3 = T.BlobBg
        b.BackgroundTransparency = T.BlobAlpha
        b.Text = text
        b.TextColor3 = color
        b.Font = T.Font
        b.TextSize = 10
        b.Size = UDim2.new(0.5, -2, 1, 0)
        b.BorderSizePixel = 0
        b.LayoutOrder = lo
        b.Parent = btnRow
        addCorner(b, UDim.new(0, 4))
        addStroke(b, T)
        return b
    end
    self._okBtn = makeBtn("OK", "OK", T.Green, 0)
    self._cancelBtn = makeBtn("Cancel", "Cancel", T.DarkGold, 1)
end
