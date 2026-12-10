--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    ColorPicker Module
    The colour picker. Outside Classic it is ViewWheel (a colour wheel with a darkness slider, hex,
    R G B, the effect's colours, recent and saved). Classic keeps a Studio-like body: a Hue by
    Saturation square, a Value strip, HSV / RGB / hex inputs, OK and Cancel.
      ColorPicker.new(screenGui, theme, settings): settings (the plugin) keeps recent and saved colours.
      Open / Close / IsOpen / IsBoundToSelection / GetPanel / GetColor / SetOnColorChanged / SetOnOK /
      SetOnCancel / RefreshTheme / Destroy / IsPlacedByHand / SetPlacedByHand
    ColorPicker.Wheel / .Controls / .EffectColors: the pieces the colour over life editor shares. A
    release ships this folder as one module (BUNDLE_GROUPS), so code outside reaches them here.
]]

local UserInputService = game:GetService("UserInputService")

local buildUI = require(script.BuildUI)
local ViewWheel = require(script.ViewWheel)
local Wheel = require(script.Wheel)
local Controls = require(script.Controls)
local EffectColors = require(script.EffectColors)
local UIConstants = require(script.Parent.UIBuilder.Constants)
local TypeScale = require(script.Parent.UIBuilder.TypeScale)
local ColorMath = require(script.Parent.UIBuilder.ThemeModes.ColorMath)

local ColorPicker = {}
ColorPicker.__index = ColorPicker
ColorPicker.Wheel = Wheel
ColorPicker.Controls = Controls
ColorPicker.EffectColors = EffectColors

local color3ToHex, hexToColor3 = ColorMath.toHex, ColorMath.fromHex

function ColorPicker.new(screenGui, theme, settings)
    local self = setmetatable({}, ColorPicker)
    self._T = theme
    self._screenGui = screenGui
    self._settings = settings
    self._conns = {}

    -- _h stays in [0, 0.999]: fromHSV(1) wraps to red, so the canvas's right edge stops
    -- just short.
    self._h = 0
    self._s = 1
    self._v = 1
    self._originalColor = Color3.new(1, 1, 1)

    -- Set with SetOn*() before Open(); Close() clears them.
    self._onChanged = nil
    self._onOK = nil
    self._onCancel = nil
    -- Set by every Open: whether the pick edits something of the selection.
    self._boundToSelection = false

    -- Outside Classic the wheel, where it can be drawn; else Classic's body.
    if not UIConstants.MODE.Structure.Classic then
        self._view = ViewWheel.build(self)
    end
    if self._view then
        self._panel = self._view.panel
    else
        buildUI(self)
        self:_wire()
    end
    return self
end

function ColorPicker:_getColor()
    return Color3.fromHSV(self._h, self._s, self._v)
end

-- The colour held, from the wheel or a control (`from`: the one not to set again).
function ColorPicker:_setHSV(h, s, v, from)
    self._h, self._s, self._v = math.clamp(h, 0, 0.999), math.clamp(s, 0, 1), math.clamp(v, 0, 1)
    self:_updateUI(from)
end

-- A grey keeps the hue it had, so the wheel's ring does not jump to red.
function ColorPicker:_setColor(color, from)
    local h, s, v = color:ToHSV()
    if s == 0 then
        h = self._h
    end
    self:_setHSV(h, s, v, from)
end

-- Apply: the colour stays, the panel closes.
function ColorPicker:_apply()
    self._panel.Visible = false
    if self._onOK then
        self._onOK()
    end
end

function ColorPicker:_updateUI(from)
    local c = self:_getColor()
    if self._view then
        self._view.show(self._h, self._s, self._v, from)
        if self._onChanged then
            self._onChanged(c)
        end
        return
    end
    self._preview.BackgroundColor3 = c

    self._crosshair.Position = UDim2.new(self._h, 0, 1 - self._s, 0)

    -- The strip's white-to-black gradient (BuildUI) multiplies over this full-Value
    -- colour.
    self._valStrip.BackgroundColor3 = Color3.fromHSV(self._h, self._s, 1)
    self._valIndicator.Position = UDim2.new(0, -2, 1 - self._v, 0)

    self._hexIn.Text = color3ToHex(c)
    self._hueIn.Text = tostring(math.floor(self._h * 360 + 0.5))
    self._satIn.Text = tostring(math.floor(self._s * 255 + 0.5))
    self._valIn.Text = tostring(math.floor(self._v * 255 + 0.5))
    self._redIn.Text = tostring(math.floor(c.R * 255 + 0.5))
    self._greenIn.Text = tostring(math.floor(c.G * 255 + 0.5))
    self._blueIn.Text = tostring(math.floor(c.B * 255 + 0.5))

    if self._onChanged then
        self._onChanged(c)
    end
end

function ColorPicker:_wire()
    local canvasDragging = false
    local stripDragging = false

    self._canvasBtn.InputBegan:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 then
            canvasDragging = true
            self:_updateFromCanvas(i)
        end
    end)
    self._canvasBtn.InputEnded:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 then
            canvasDragging = false
        end
    end)

    self._valBtn.InputBegan:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 then
            stripDragging = true
            self:_updateFromStrip(i)
        end
    end)
    self._valBtn.InputEnded:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 then
            stripDragging = false
        end
    end)

    table.insert(
        self._conns,
        UserInputService.InputChanged:Connect(function(i)
            if i.UserInputType ~= Enum.UserInputType.MouseMovement then
                return
            end
            if canvasDragging then
                self:_updateFromCanvas(i)
            elseif stripDragging then
                self:_updateFromStrip(i)
            end
        end)
    )
    table.insert(
        self._conns,
        UserInputService.InputEnded:Connect(function(i)
            if i.UserInputType == Enum.UserInputType.MouseButton1 then
                canvasDragging = false
                stripDragging = false
            end
        end)
    )

    local function wireHSV(tb, setter)
        tb.FocusLost:Connect(function()
            local n = tonumber(tb.Text)
            if not n then
                return
            end
            setter(n)
            self:_updateUI()
        end)
    end
    wireHSV(self._hueIn, function(n)
        self._h = math.clamp(n / 360, 0, 0.999)
    end)
    wireHSV(self._satIn, function(n)
        self._s = math.clamp(n / 255, 0, 1)
    end)
    wireHSV(self._valIn, function(n)
        self._v = math.clamp(n / 255, 0, 1)
    end)

    local function applyRGB()
        local r = tonumber(self._redIn.Text) or 0
        local g = tonumber(self._greenIn.Text) or 0
        local b = tonumber(self._blueIn.Text) or 0
        local c = Color3.fromRGB(math.clamp(r, 0, 255), math.clamp(g, 0, 255), math.clamp(b, 0, 255))
        self._h, self._s, self._v = Color3.toHSV(c)
        self:_updateUI()
    end
    self._redIn.FocusLost:Connect(applyRGB)
    self._greenIn.FocusLost:Connect(applyRGB)
    self._blueIn.FocusLost:Connect(applyRGB)

    self._hexIn.FocusLost:Connect(function()
        local c = hexToColor3(self._hexIn.Text)
        if c then
            self._h, self._s, self._v = Color3.toHSV(c)
            self:_updateUI()
        end
    end)

    self._okBtn.Activated:Connect(function()
        self:_apply()
    end)

    self._cancelBtn.Activated:Connect(function()
        self:Close()
    end)
    self._closeBtn.Activated:Connect(function()
        self:Close()
    end)

    -- UIScale is taken at drag start so mouse pixels map 1:1 to Offset, as in
    -- Widgets.makeDraggable.
    local panelDragging = false
    local dragStart, startPos, dragScale
    self._dragHandle.InputBegan:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 then
            panelDragging = true
            dragStart = i.Position
            startPos = self._panel.Position
            local sg = self._panel:FindFirstAncestorOfClass("ScreenGui")
            local us = sg and sg:FindFirstChildOfClass("UIScale")
            dragScale = (us and us.Scale) or 1
        end
    end)
    self._dragHandle.InputEnded:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 then
            panelDragging = false
        end
    end)
    table.insert(
        self._conns,
        UserInputService.InputChanged:Connect(function(i)
            if panelDragging and i.UserInputType == Enum.UserInputType.MouseMovement then
                local d = i.Position - dragStart
                self._panel.Position = UDim2.new(
                    startPos.X.Scale,
                    startPos.X.Offset + d.X / dragScale,
                    startPos.Y.Scale,
                    startPos.Y.Offset + d.Y / dragScale
                )
            end
        end)
    )
end

function ColorPicker:_updateFromCanvas(input)
    local pos = input.Position
    local canvas = self._canvasBtn.Parent
    local cx = math.clamp((pos.X - canvas.AbsolutePosition.X) / canvas.AbsoluteSize.X, 0, 0.999)
    local cy = math.clamp((pos.Y - canvas.AbsolutePosition.Y) / canvas.AbsoluteSize.Y, 0, 1)
    self._h = cx
    self._s = 1 - cy -- top is 1
    self:_updateUI()
end

function ColorPicker:_updateFromStrip(input)
    local pos = input.Position
    local strip = self._valBtn.Parent
    local sy = math.clamp((pos.Y - strip.AbsolutePosition.Y) / strip.AbsoluteSize.Y, 0, 1)
    self._v = 1 - sy -- top is 1
    self:_updateUI()
end

-- Public API

-- Callbacks are set BEFORE Open; Close clears them, so a forgotten setter is a no-op.
-- outlivesSelection: the pick edits nothing of the selection (the theme editor). Any
-- other pick is closed by SelectionEditors when the selection changes. options: { items
-- (their colours fill "In this effect"), live (how many items show it live), anchor (the
-- row that opened it; the picker opens beside it), classicTitle }. Classic reads only
-- classicTitle.
function ColorPicker:Open(color, title, outlivesSelection, options)
    self._boundToSelection = not outlivesSelection
    self._originalColor = color or Color3.new(1, 1, 1)
    self._h, self._s, self._v = Color3.toHSV(self._originalColor)
    if self._view then
        self._view.open(title, options)
    else
        self._title.Text = options and options.classicTitle or title or "Select Color"
    end
    self._panel.Visible = true
    self:_updateUI()
end

-- Always fires onCancel: ColorGradientEditor reverts through it, so a close after Apply
-- clears that revert state first (ColorGradientEditor's _rawClose).
function ColorPicker:Close()
    self._panel.Visible = false
    if self._onCancel then
        self._onCancel()
    end
    self._onChanged, self._onOK, self._onCancel = nil, nil, nil
end

function ColorPicker:IsOpen()
    return self._panel.Visible
end
-- PanelPersistence: a moved wheel picker keeps its place, else it opens beside its row.
-- Classic's body never places itself, so its place is always kept.
function ColorPicker:IsPlacedByHand()
    return self._view == nil or self._view.isPlacedByHand()
end
function ColorPicker:SetPlacedByHand(placed)
    if self._view then
        self._view.setPlacedByHand(placed)
    end
end
-- PanelPersistence: the wheel picker is resized by hand and keeps its width; Classic's is
-- fixed.
function ColorPicker:ResizesByHand()
    return self._view ~= nil
end
-- True while open for something of the selection (see Open).
function ColorPicker:IsBoundToSelection()
    return self._panel.Visible and self._boundToSelection
end
function ColorPicker:GetPanel()
    return self._panel
end
function ColorPicker:GetColor()
    return self:_getColor()
end

function ColorPicker:SetOnColorChanged(fn)
    self._onChanged = fn
end
function ColorPicker:SetOnOK(fn)
    self._onOK = fn
end
function ColorPicker:SetOnCancel(fn)
    self._onCancel = fn
end

function ColorPicker:RefreshTheme()
    -- The wheel picker is built from the plugin's panel pieces: the theme's walk repaints
    -- it.
    if self._view then
        return
    end
    local T = self._T

    self._panel.BackgroundColor3 = T.PanelBg
    self._panel.BackgroundTransparency = T.PanelAlpha
    local panelStroke = self._panel:FindFirstChildOfClass("UIStroke")
    if panelStroke then
        panelStroke.Color = T.Border
        panelStroke.Transparency = T.BorderAlpha
    end
    local panelCorner = self._panel:FindFirstChildOfClass("UICorner")
    if panelCorner then
        panelCorner.CornerRadius = T.BigCorner
    end

    self._title.TextColor3 = T.Gold
    self._title.Font = T.Font
    self._closeBtn.TextColor3 = T.DarkGold
    self._closeBtn.Font = T.Font

    local prevStroke = self._preview:FindFirstChildOfClass("UIStroke")
    if prevStroke then
        prevStroke.Color = T.Border
        prevStroke.Transparency = T.BorderAlpha
    end

    self._okBtn.BackgroundColor3 = T.BlobBg
    self._okBtn.BackgroundTransparency = T.BlobAlpha
    self._okBtn.TextColor3 = T.Green
    self._okBtn.Font = T.Font
    local okStroke = self._okBtn:FindFirstChildOfClass("UIStroke")
    if okStroke then
        okStroke.Color = T.Border
        okStroke.Transparency = T.BorderAlpha
    end
    self._cancelBtn.BackgroundColor3 = T.BlobBg
    self._cancelBtn.BackgroundTransparency = T.BlobAlpha
    self._cancelBtn.TextColor3 = T.DarkGold
    self._cancelBtn.Font = T.Font
    local cancelStroke = self._cancelBtn:FindFirstChildOfClass("UIStroke")
    if cancelStroke then
        cancelStroke.Color = T.Border
        cancelStroke.Transparency = T.BorderAlpha
    end

    self._hexIn.BackgroundColor3 = T.BlobBg
    self._hexIn.BackgroundTransparency = T.BlobAlpha
    self._hexIn.TextColor3 = T.BrightGold
    self._hexIn.Font = T.Font

    for _, desc in ipairs(self._panel:GetDescendants()) do
        if desc:IsA("TextBox") and desc ~= self._hexIn then
            desc.BackgroundColor3 = T.BlobBg
            desc.BackgroundTransparency = T.BlobAlpha
            desc.TextColor3 = T.BrightGold
            desc.Font = T.Font
        elseif desc:IsA("TextLabel") and desc ~= self._title and desc ~= self._crosshair then
            desc.TextColor3 = T.MutedGold
            desc.Font = T.Font
        end
    end
    -- The lines above write the theme font; the mode's own text fonts and sizes go back
    -- on.
    TypeScale.reapply(self._panel)
end

function ColorPicker:Destroy()
    for _, c in ipairs(self._conns) do
        c:Disconnect()
    end
    self._conns = {}
    if self._view then
        self._view.destroy()
    elseif self._panel then
        self._panel:Destroy()
    end
end

return ColorPicker
