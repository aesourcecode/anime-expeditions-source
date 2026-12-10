--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    WidgetToast  -  transient messages stacked at the bottom right of the plugin's ScreenGui.
    Loaded by Widgets.luau; receives the shared Widgets table and adds setToastParent and
    showToast to it.
]]

local C = require(script.Parent.Constants)
local Log = require(script.Parent.Parent.Part.Log)
local PanelSizes = require(script.Parent.PanelSizes)
local T = C.T

return function(Widgets)
    -- Short messages that need no modal (e.g. "Model has no PrimaryPart"), stacked at the
    -- bottom right and gone after `duration` seconds. Severity colours the stripe: info
    -- gold, warn orange, error red.
    local _toastStack = {} -- active toasts, top of stack = bottom of screen
    local _toastSG -- set by setToastParent

    -- UIBuilder sets the parent ScreenGui once a build.
    function Widgets.setToastParent(sg)
        _toastSG = sg
    end

    local TOAST_PAD = 8

    -- Classic's fixed size, or one that holds two lines of the mode's text.
    local function toastSize()
        if C.MODE.Structure.Classic then
            return 240, 48
        end
        local sizes = PanelSizes.get()
        return sizes.Toast, sizes.ToastHeight
    end

    local function _repositionToasts()
        local width, height = toastSize()
        for i, toast in ipairs(_toastStack) do
            toast.Position = UDim2.new(1, -width - 16, 1, -16 - i * (height + TOAST_PAD))
        end
    end

    function Widgets.showToast(message, severity, duration)
        if not _toastSG then
            Log.warn("[Part-Icles] showToast called before setToastParent: " .. tostring(message))
            return
        end
        severity = severity or "info"
        duration = duration or 4
        local accentColor = severity == "error" and Color3.fromRGB(220, 80, 60)
            or severity == "warn" and Color3.fromRGB(220, 150, 60)
            or T.Gold

        local width, height = toastSize()
        local toast = Instance.new("Frame")
        toast.Name = "Toast"
        toast.Size = UDim2.new(0, width, 0, height)
        toast.AnchorPoint = Vector2.new(0, 1)
        toast.BackgroundColor3 = T.PanelBg
        toast.BackgroundTransparency = 0.05
        toast.BorderSizePixel = 0
        toast.ZIndex = 50
        toast.Parent = _toastSG
        Widgets.addCorner(toast)
        Widgets.addStroke(toast)

        local stripe = Instance.new("Frame")
        stripe.Name = "Accent"
        stripe.Size = UDim2.new(0, 3, 1, 0)
        stripe.BorderSizePixel = 0
        stripe.BackgroundColor3 = accentColor
        stripe.ZIndex = 51
        stripe.Parent = toast
        Widgets.addCorner(stripe, UDim.new(0, 2))

        local lbl = Instance.new("TextLabel")
        lbl.Name = "Msg"
        lbl.BackgroundTransparency = 1
        lbl.Position = UDim2.new(0, 10, 0, 0)
        lbl.Size = UDim2.new(1, -16, 1, 0)
        lbl.Text = tostring(message)
        lbl.TextColor3 = T.BrightGold
        lbl.Font = T.Font
        lbl.TextSize = 11
        lbl.TextXAlignment = Enum.TextXAlignment.Left
        lbl.TextWrapped = true
        lbl.TextTruncate = Enum.TextTruncate.AtEnd
        lbl.ZIndex = 51
        lbl.Parent = toast

        table.insert(_toastStack, toast)
        _repositionToasts()

        task.delay(duration, function()
            if toast and toast.Parent then
                for i, t in ipairs(_toastStack) do
                    if t == toast then
                        table.remove(_toastStack, i)
                        break
                    end
                end
                pcall(function()
                    toast:Destroy()
                end)
                _repositionToasts()
            end
        end)
    end
end
