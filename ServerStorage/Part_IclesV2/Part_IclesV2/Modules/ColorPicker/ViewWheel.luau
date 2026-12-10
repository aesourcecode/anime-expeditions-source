--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    ColorPicker/ViewWheel  -  the colour picker outside Classic: a title, a colour wheel with its
    darkness slider, was / now, hex, R G B, the effect's colours, recent and saved, Cancel and Apply.
    Built from the plugin's panel pieces, so a theme dresses it.
      ViewWheel.build(picker) -> view, or nil where the wheel cannot be drawn (the picker then builds
        Classic's body). The controls call the picker's _setColor / _setHSV / _apply / Close.
      view.panel, view.channels (the R G B fields)
      view.show(h, s, v, from)     every control for the colour; `from` ("wheel") is not set again
      view.open(title, options)    options as ColorPicker:Open takes them
      view.destroy()
    Recent and saved colours are hex strings in plugin settings, so they follow the user into every place.
]]

local Wheel = require(script.Parent.Wheel)
local UIBuilder = script.Parent.Parent.UIBuilder
local W = require(UIBuilder.Widgets)
local ColorMath = require(UIBuilder.ThemeModes.ColorMath)
local PanelSizes = require(UIBuilder.PanelSizes)
local Controls = require(script.Parent.Controls)
local EffectColors = require(script.Parent.EffectColors)

local ViewWheel = {}

local RECENT_SETTING = "ColorPickerRecent"
local SAVED_SETTING = "ColorPickerSaved"
local MOST_RECENT = 10
local WHEEL_SHARE = 0.62
local MIN_WIDTH = 180
local MOST_SAVED = 12

-- A list of colours kept as hex strings in a plugin setting (in memory where there is
-- none). The setting is read once; this list writes it, so the copy held stays true.
local function storedList(settings, name)
    local held = nil
    local list = {}
    function list.get()
        if held then
            return held
        end
        local saved = {}
        if settings then
            local ok, value = pcall(function()
                return settings:GetSetting(name)
            end)
            if ok and type(value) == "table" then
                saved = value
            end
        end
        held = {}
        for _, hex in ipairs(saved) do
            local color = type(hex) == "string" and ColorMath.fromHex(hex)
            if color then
                table.insert(held, color)
            end
        end
        return held
    end
    function list.put(colors)
        local hexes = {}
        for _, color in ipairs(colors) do
            table.insert(hexes, ColorMath.toHex(color))
        end
        held = colors
        if settings then
            pcall(function()
                settings:SetSetting(name, hexes)
            end)
        end
    end
    -- `color` first, once, the list cut to `most`.
    function list.push(color, most)
        local hex = ColorMath.toHex(color)
        local colors = { color }
        for _, other in ipairs(list.get()) do
            if ColorMath.toHex(other) ~= hex and #colors < most then
                table.insert(colors, other)
            end
        end
        list.put(colors)
    end
    function list.remove(color)
        local hex = ColorMath.toHex(color)
        local colors = {}
        for _, other in ipairs(list.get()) do
            if ColorMath.toHex(other) ~= hex then
                table.insert(colors, other)
            end
        end
        list.put(colors)
    end
    return list
end

function ViewWheel.build(picker)
    local panel = W.makePanel(picker._screenGui, "ColorPicker", PanelSizes.of("ColorPicker"))
    panel.Visible = false
    panel.ZIndex = 12
    -- Its home for PanelPersistence's Reset Layout; every Open places it again until it
    -- is dragged.
    panel.Position = UDim2.fromScale(0.35, 0.25)
    local bar = W.makeTitleBar(panel, "Color", 0)
    W.makeDraggable(panel, bar.dragHandle)
    -- Resized by its sides, as other panels are; the wheel scales with it
    -- (PanelPersistence keeps it).
    W.makeResizable(panel, MIN_WIDTH, 0, { widthOnly = true })
    bar.close.Activated:Connect(function()
        picker:Close()
    end)

    local live = Controls.liveLine(panel, 1)

    local wheel = Wheel.new(panel, function(room)
        return math.clamp(room * WHEEL_SHARE, 90, 400)
    end, function(h, s, v)
        picker:_setHSV(h, s, v, "wheel")
    end, true)
    if not wheel then
        panel:Destroy()
        return nil
    end
    wheel.frame.LayoutOrder = 2

    -- Three groups under the wheel: the numbers, the colour rows, the footer.
    W.makeGroupBreak(panel, 3)
    local wasNow = Controls.wasNow(panel, 4, function()
        picker:_setColor(picker._originalColor)
    end)
    local hex = Controls.hex(panel, 5, function(color)
        picker:_setColor(color)
    end)
    local channels = Controls.channels(panel, 6, function(color)
        picker:_setColor(color)
    end)
    W.makeGroupBreak(panel, 7)

    local recent = storedList(picker._settings, RECENT_SETTING)
    local saved = storedList(picker._settings, SAVED_SETTING)
    local effectColors = {}
    local function pick(color)
        picker:_setColor(color)
    end
    local effectRow = Controls.swatches(panel, 8, "In this effect", pick)
    local recentRow = Controls.swatches(panel, 9, "Recent", pick)
    local savedRow
    local function showLists(current)
        effectRow:set(effectColors, current)
        recentRow:set(recent.get(), current)
        savedRow:set(saved.get(), current)
    end
    savedRow = Controls.swatches(panel, 10, "Saved", pick, {
        onAdd = function()
            saved.push(picker:_getColor(), MOST_SAVED)
            showLists(picker:_getColor())
        end,
        onRemove = function(color)
            saved.remove(color)
            showLists(picker:_getColor())
        end
    })

    W.makeGroupBreak(panel, 11)
    local footer = Controls.footer(panel, 12, function()
        picker:Close()
    end, function()
        recent.push(picker:_getColor(), MOST_RECENT)
        picker:_apply()
    end)
    -- No hint in the footer: at the compact width Cancel and Apply leave it no room.
    footer.status.Text = ""

    local view = { panel = panel, channels = channels }
    function view.destroy()
        wheel:destroy()
        panel:Destroy()
    end
    local placedByHand = false
    function view.setPlacedByHand(placed)
        placedByHand = placed
    end
    function view.isPlacedByHand()
        return placedByHand
    end
    Controls.watchPlaced(panel, bar.dragHandle, function()
        placedByHand = true
    end)

    function view.show(h, s, v, from)
        local color = Color3.fromHSV(h, s, v)
        if from ~= "wheel" then
            wheel:set(h, s, v)
        end
        wasNow:set(picker._originalColor, color)
        hex:set(color)
        channels:set(color)
        showLists(color)
    end

    -- Beside the row that opened it, unless the user has put it somewhere.
    function view.open(title, options)
        options = options or {}
        bar.title.Text = title or "Color"
        live:set(title or "Color", options)
        effectColors = options.items and EffectColors.of(options.items, EffectColors.MOST) or {}
        if not placedByHand then
            Controls.place(panel, picker._screenGui, options.anchor)
        end
    end
    return view
end

return ViewWheel
