--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    BuildThemeEditor  -  the theme editor. Classic builds its own here: mode, the six theme colours,
    see-through, title font, background image, preset, theme code and Apply / Cancel / Reset. Other
    modes build UIBuilder/ThemeEditor (wired by ThemeWiring).
    Returns build(screenGui) -> refs. Classic's, read by name in ThemeWiringClassic:
      ThemeEditor, ModeDropdown, ModeOnChanged, AccentColor, BgColor, BlobColor, SliderColor,
      ScrollBarColor, TextColor (each { hex, swatch }), BgImageBox, BgImageOpacityBox, FontDropdown,
      FontDropdownOnChanged, PresetDropdownLbl, PresetOnChanged, ThemeCodeBox, ExportTheme,
      ImportTheme, ApplyTheme, CancelTheme, ResetTheme, PanelOpacityBox, BlobOpacityBox.
]]

local C = require(script.Parent.Constants)
local W = require(script.Parent.Widgets)
local TypeScale = require(script.Parent.TypeScale)
local ThemeModes = require(script.Parent.ThemeModes)
local buildEditor = require(script.Parent.ThemeEditor)
local T = C.T
local LAYOUT = C.LAYOUT

local function buildClassic(screenGui)
    local panel = Instance.new("Frame")
    panel.Name = "ThemeEditor"
    panel.BackgroundColor3 = T.PanelBg
    panel.BackgroundTransparency = T.PanelAlpha
    panel.Position = UDim2.new(0.5, -120, 0.5, -200)
    panel.Size = UDim2.new(0, 240, 0, 0)
    panel.AutomaticSize = Enum.AutomaticSize.Y
    panel.Visible = false
    panel.ZIndex = 5
    panel.Parent = screenGui
    W.addCorner(panel, "Big")
    W.addStroke(panel)
    W.addPadding(panel, 6, 6, 6, 6)
    W.addListLayout(panel, 4)
    table.insert(W.getThemed().panels, panel)
    W.attachPanelBackground(panel)

    local refs = {}

    local header = W.makeBlob("Header", panel, UDim2.new(1, 0, 0, 24))
    header.LayoutOrder = -3
    local ht = Instance.new("TextLabel")
    ht.BackgroundTransparency = 1
    ht.Text = "Theme Editor"
    ht.TextColor3 = T.Gold
    ht.Font = T.Font
    ht.TextSize = 12
    ht.TextXAlignment = Enum.TextXAlignment.Left
    ht.Size = UDim2.new(1, -20, 1, 0)
    ht.Position = UDim2.new(0, 6, 0, 0)
    ht.Parent = header
    local dh = Instance.new("TextButton")
    dh.BackgroundTransparency = 1
    dh.Text = ""
    dh.Size = UDim2.new(1, -20, 1, 0)
    dh.ZIndex = 2
    dh.Parent = header
    W.makeDraggable(panel, dh)

    local function makeThemeColorRow(label, lo, defaultColor)
        local row = Instance.new("Frame")
        row.Name = label:gsub("%s+", "") .. "Row"
        row.BackgroundTransparency = 1
        row.Size = UDim2.new(1, 0, 0, 24)
        row.LayoutOrder = lo
        row.Parent = panel
        local rl = W.makeBlob("L", row, UDim2.new(0, 70, 1, 0))
        W.makeLabel("L", rl, label, T.MutedGold, T.Font, 9)
        local swatchBtn = Instance.new("TextButton")
        swatchBtn.Name = "Swatch"
        swatchBtn.BackgroundColor3 = defaultColor
        swatchBtn.Text = ""
        swatchBtn.Size = UDim2.new(0, 20, 0, 20)
        swatchBtn.Position = UDim2.new(0, 74, 0, 2)
        swatchBtn.BorderSizePixel = 0
        swatchBtn.AutoButtonColor = false
        swatchBtn.Parent = row
        W.addCorner(swatchBtn, UDim.new(0, 4))
        W.addStroke(swatchBtn)
        local hw = W.makeBlob("HW", row, UDim2.new(1, -100, 1, 0))
        hw.Position = UDim2.new(0, 100, 0, 0)
        local tb = Instance.new("TextBox")
        tb.Name = "Hex"
        tb.BackgroundTransparency = 1
        tb.Text = C.color3ToHex(defaultColor)
        tb.TextColor3 = T.BrightGold
        tb.Font = T.Font
        tb.TextSize = 10
        tb.TextXAlignment = Enum.TextXAlignment.Center
        tb.ClearTextOnFocus = false
        tb.Size = UDim2.new(1, -4, 1, 0)
        tb.Position = UDim2.new(0, 2, 0, 0)
        tb.BorderSizePixel = 0
        tb.Parent = hw
        return { hex = tb, swatch = swatchBtn }
    end
    refs.AccentColor = makeThemeColorRow("Accent", 1, T.InputAccent)
    refs.BgColor = makeThemeColorRow("Background", 2, T.InputBg)
    refs.BlobColor = makeThemeColorRow("Field", 3, T.InputBlob)
    refs.SliderColor = makeThemeColorRow("Slider", 4, T.InputSlider)
    refs.ScrollBarColor = makeThemeColorRow("Scroll Bar", 5, T.InputScrollBar)
    refs.TextColor = makeThemeColorRow("Text", 6, T.TextAccent)

    -- Percent see-through: 0 is opaque, 100 clear, 1:1 with BackgroundTransparency /
    -- ImageTransparency.
    local function makeOpacityRow(label, lo, defaultAlpha)
        local row = Instance.new("Frame")
        row.BackgroundTransparency = 1
        row.Size = UDim2.new(1, 0, 0, 24)
        row.LayoutOrder = lo
        row.Parent = panel
        local rl = W.makeBlob("L", row, UDim2.new(0, 100, 1, 0))
        W.makeLabel("L", rl, label, T.MutedGold, T.Font, 8)
        local rw = W.makeBlob("W", row, UDim2.new(1, -104, 1, 0))
        rw.Position = UDim2.new(0, 104, 0, 0)
        local tb = Instance.new("TextBox")
        tb.BackgroundTransparency = 1
        tb.Text = tostring(math.floor(defaultAlpha * 100 + 0.5))
        tb.TextColor3 = T.BrightGold
        tb.Font = T.Font
        tb.TextSize = 10
        tb.TextXAlignment = Enum.TextXAlignment.Right
        tb.ClearTextOnFocus = false
        tb.Size = UDim2.new(1, -8, 1, 0)
        tb.Position = UDim2.new(0, 4, 0, 0)
        tb.BorderSizePixel = 0
        tb.Parent = rw
        return tb
    end

    -- Takes an asset ID, a full rbxassetid:// URL or nothing; ThemeWiring parses it into
    -- T.BgImage.
    local bgImgRow = Instance.new("Frame")
    bgImgRow.BackgroundTransparency = 1
    bgImgRow.Size = UDim2.new(1, 0, 0, 24)
    bgImgRow.LayoutOrder = 8.3
    bgImgRow.Parent = panel
    local bgImgL = W.makeBlob("L", bgImgRow, UDim2.new(0, 100, 1, 0))
    W.makeLabel("L", bgImgL, "Background Image", T.MutedGold, T.Font, 8)
    local bgImgW = W.makeBlob("W", bgImgRow, UDim2.new(1, -104, 1, 0))
    bgImgW.Position = UDim2.new(0, 104, 0, 0)
    local bgImgBox = Instance.new("TextBox")
    bgImgBox.BackgroundTransparency = 1
    bgImgBox.Text = T.BgImage or ""
    bgImgBox.PlaceholderText = "rbxassetid://..."
    bgImgBox.PlaceholderColor3 = T.DarkGold
    bgImgBox.TextColor3 = T.BrightGold
    bgImgBox.Font = T.Font
    bgImgBox.TextSize = 9
    bgImgBox.TextXAlignment = Enum.TextXAlignment.Left
    bgImgBox.ClearTextOnFocus = false
    bgImgBox.Size = UDim2.new(1, -8, 1, 0)
    bgImgBox.Position = UDim2.new(0, 4, 0, 0)
    bgImgBox.BorderSizePixel = 0
    bgImgBox.Parent = bgImgW
    bgImgBox.TextTruncate = Enum.TextTruncate.AtEnd
    refs.BgImageBox = bgImgBox

    refs.BgImageOpacityBox = makeOpacityRow("Bg Image Opacity %", 8.6, T.BgImageTransparency)

    local ftRow = Instance.new("Frame")
    ftRow.BackgroundTransparency = 1
    ftRow.Size = UDim2.new(1, 0, 0, 24)
    ftRow.LayoutOrder = 9
    ftRow.Parent = panel
    local ftL = W.makeBlob("L", ftRow, UDim2.new(0, 70, 1, 0))
    W.makeLabel("L", ftL, "Title font", T.MutedGold, T.Font, 9)
    local fontLbl, fontWrap, fontOnChanged = W.makeDropdown("Font", ftRow, C.FONT_OPTIONS, T.Font.Name)
    fontWrap.Size = UDim2.new(1, -74, 1, 0)
    fontWrap.Position = UDim2.new(0, 74, 0, 0)
    refs.FontDropdown = fontLbl
    refs.FontDropdownOnChanged = fontOnChanged

    -- Mode and text size change sizes as well as colours, so ThemeWiring rebuilds the UI
    -- on Apply.
    local function makeChoiceRow(label, order, options, current)
        local row = Instance.new("Frame")
        row.Name = label:gsub("%s+", "") .. "Row"
        row.BackgroundTransparency = 1
        row.Size = UDim2.new(1, 0, 0, LAYOUT.Row)
        row.LayoutOrder = order
        row.Parent = panel
        local rowLabel = W.makeLabel("Label", row, label, T.MutedGold)
        rowLabel.Size = UDim2.new(0, 76, 1, 0)
        TypeScale.style(rowLabel, "Label")
        local valueLabel, wrap, onChanged = W.makeDropdown(label:gsub("%s+", "") .. "Dropdown", row, options, current)
        wrap.Size = UDim2.new(1, -80, 1, 0)
        wrap.Position = UDim2.new(0, 80, 0, 0)
        return valueLabel, onChanged
    end
    refs.ModeDropdown, refs.ModeOnChanged = makeChoiceRow("Mode", -2, ThemeModes.ORDER, T.Mode)
    -- Classic keeps its own sizes and draws with the theme's saved see-through.
    refs.PanelOpacityBox = makeOpacityRow("Panel Opacity %", 7, T.InputPanelAlpha)
    refs.BlobOpacityBox = makeOpacityRow("Blob Opacity %", 8, T.InputBlobAlpha)

    local presetNames = { "Custom" }
    for _, p in ipairs(C.THEME_PRESETS) do
        table.insert(presetNames, p.name)
    end
    local presetRow = Instance.new("Frame")
    presetRow.BackgroundTransparency = 1
    presetRow.Size = UDim2.new(1, 0, 0, LAYOUT.RowHeight)
    presetRow.LayoutOrder = 10
    presetRow.Parent = panel
    local pLbl = W.makeLabel("PresetLbl", presetRow, "Preset")
    pLbl.Size = UDim2.new(0, LAYOUT.LabelWidth, 1, 0)
    local presetLbl, presetWrap, presetOnChanged = W.makeDropdown("PresetDropdown", presetRow, presetNames, "Custom")
    presetWrap.Size = UDim2.new(1, -LAYOUT.LabelWidth - 4, 1, 0)
    presetWrap.Position = UDim2.new(0, LAYOUT.LabelWidth + 2, 0, 0)
    refs.PresetOnChanged = presetOnChanged
    refs.PresetDropdownLbl = presetLbl

    local codeTitle = W.makeBlob("CodeTitle", panel, UDim2.new(1, 0, 0, 18))
    codeTitle.LayoutOrder = 11
    W.makeLabel("L", codeTitle, "Theme Code", T.MutedGold, T.Font, 8)
    local codeW = W.makeBlob("CodeW", panel, UDim2.new(1, 0, 0, 36))
    codeW.LayoutOrder = 12
    local tcb = Instance.new("TextBox")
    tcb.BackgroundTransparency = 1
    tcb.Text = ""
    tcb.PlaceholderText = "Paste or copy theme code"
    tcb.TextColor3 = T.BrightGold
    tcb.PlaceholderColor3 = T.DarkGold
    tcb.Font = T.Font
    tcb.TextSize = 8
    tcb.TextWrapped = true
    tcb.TextXAlignment = Enum.TextXAlignment.Left
    tcb.ClearTextOnFocus = false
    tcb.Size = UDim2.new(1, -8, 1, -4)
    tcb.Position = UDim2.new(0, 4, 0, 2)
    tcb.BorderSizePixel = 0
    tcb.Parent = codeW
    refs.ThemeCodeBox = tcb

    local codeBtnRow = Instance.new("Frame")
    codeBtnRow.BackgroundTransparency = 1
    codeBtnRow.Size = UDim2.new(1, 0, 0, 20)
    codeBtnRow.LayoutOrder = 13
    codeBtnRow.Parent = panel
    W.addListLayout(codeBtnRow, 2, Enum.FillDirection.Horizontal)
    refs.ExportTheme = W.makeButton("Export", codeBtnRow, "Export", UDim2.new(0.5, -1, 1, 0), T.MutedGold)
    refs.ExportTheme.TextSize = 9
    refs.ExportTheme.LayoutOrder = 0
    refs.ImportTheme = W.makeButton("Import", codeBtnRow, "Import", UDim2.new(0.5, -1, 1, 0), T.MutedGold)
    refs.ImportTheme.TextSize = 9
    refs.ImportTheme.LayoutOrder = 1

    local actionRow = Instance.new("Frame")
    actionRow.BackgroundTransparency = 1
    actionRow.Size = UDim2.new(1, 0, 0, 24)
    actionRow.LayoutOrder = 14
    actionRow.Parent = panel
    W.addListLayout(actionRow, 2, Enum.FillDirection.Horizontal)
    refs.ApplyTheme = W.makeButton("Apply", actionRow, "Apply", UDim2.new(0.33, -2, 1, 0), T.Green)
    refs.ApplyTheme.TextSize = 10
    refs.ApplyTheme.LayoutOrder = 0
    refs.CancelTheme = W.makeButton("Cancel", actionRow, "Cancel", UDim2.new(0.33, -2, 1, 0), T.DarkGold)
    refs.CancelTheme.TextSize = 10
    refs.CancelTheme.LayoutOrder = 1
    refs.ResetTheme = W.makeButton("Reset", actionRow, "Reset", UDim2.new(0.33, -2, 1, 0), T.Red)
    refs.ResetTheme.TextSize = 10
    refs.ResetTheme.LayoutOrder = 2

    refs.ThemeEditor = panel
    return refs
end

return function(screenGui)
    if C.MODE.Structure.Classic then
        return buildClassic(screenGui)
    end
    return buildEditor(screenGui)
end
