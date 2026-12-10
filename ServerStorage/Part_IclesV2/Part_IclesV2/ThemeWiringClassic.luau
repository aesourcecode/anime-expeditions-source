--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    ThemeWiringClassic: the Classic mode's theme editor (BuildThemeEditor's Classic layout): fill,
    live preview, swatches, Apply / Cancel / Reset, presets, export and import. (ctx), from ThemeWiring.
    Colours and the title font preview through UIBuilder:UpdateTheme. Mode and text size change
    sizes, so they wait for Apply, which saves the theme and rebuilds the UI (ctx.restartUI).
    UIBuilder.ThemeStore.load reads the saved theme before Build. Export writes the short code
    (ThemeStore.exportCode); Import takes it or an older JSON code.
]]

return function(ctx)
    local UI = ctx.UI
    local Connections = ctx.Connections
    local UIBuilder = ctx.UIBuilder
    local HttpService = ctx.HttpService
    local pluginn = ctx.plugin

    local ThemeStore = UIBuilder.ThemeStore
    local ThemeModes = UIBuilder.ThemeModes
    local hexToColor3 = UIBuilder.hexToColor3
    local color3ToHex = UIBuilder.color3ToHex
    local T = UIBuilder.Theme
    local themeSnapshot = nil

    -- { editor row, the saved colour it edits, picker title }
    local COLOR_ROWS = {
        { ref = UI.AccentColor, input = "InputAccent", title = "Accent Color", key = "Accent" },
        { ref = UI.BgColor, input = "InputBg", title = "Background Color", key = "Bg" },
        { ref = UI.BlobColor, input = "InputBlob", title = "Field Color", key = "Blob" },
        { ref = UI.SliderColor, input = "InputSlider", title = "Slider Color", key = "Slider" },
        { ref = UI.ScrollBarColor, input = "InputScrollBar", title = "Scroll Bar Color", key = "ScrollBar" },
        { ref = UI.TextColor, input = "TextAccent", title = "Text Color", key = "Text" }
    }

    -- Panels that paint from the theme themselves.
    local function refreshEditors()
        if ctx.graphEditor then
            ctx.graphEditor:RefreshTheme()
        end
        if ctx.colorPicker then
            ctx.colorPicker:RefreshTheme()
        end
        if ctx.colorGradientEditor then
            ctx.colorGradientEditor:RefreshTheme()
        end
        if ctx._refreshFilterHighlights then
            ctx._refreshFilterHighlights()
        end
    end

    local function detectPreset()
        return UIBuilder.presetMatching({
            accent = T.InputAccent,
            bg = T.InputBg,
            blob = T.InputBlob,
            slider = T.InputSlider,
            scrollBar = T.InputScrollBar
        }) or "Custom"
    end

    local function populateThemeEditor()
        for _, row in ipairs(COLOR_ROWS) do
            if row.ref then
                row.ref.hex.Text = color3ToHex(T[row.input])
                row.ref.swatch.BackgroundColor3 = T[row.input]
            end
        end
        if UI.PanelOpacityBox then
            UI.PanelOpacityBox.Text = tostring(math.floor(T.InputPanelAlpha * 100 + 0.5))
        end
        if UI.BlobOpacityBox then
            UI.BlobOpacityBox.Text = tostring(math.floor(T.InputBlobAlpha * 100 + 0.5))
        end
        if UI.BgImageBox then
            UI.BgImageBox.Text = T.BgImage or ""
        end
        if UI.BgImageOpacityBox then
            UI.BgImageOpacityBox.Text = tostring(math.floor((T.BgImageTransparency or 1) * 100 + 0.5))
        end
        if UI.FontDropdown then
            UI.FontDropdown.Text = T.Font.Name
        end
        if UI.ModeDropdown then
            UI.ModeDropdown.Text = T.Mode
        end
        if UI.TextSizeDropdown then
            UI.TextSizeDropdown.Text = tostring(T.TextSize)
        end
        if UI.PresetDropdownLbl then
            UI.PresetDropdownLbl.Text = detectPreset()
        end
    end

    local function fieldColor(ref)
        return ref and hexToColor3(ref.hex.Text)
    end

    -- A percentage box as a 0..1 value; nil when the box is absent (not Classic) or not a
    -- number.
    local function fieldAlpha(box)
        local percent = box and tonumber(box.Text)
        return percent and math.clamp(percent / 100, 0, 1) or nil
    end

    local function applyPreviewFromFields()
        local bgImage = UI.BgImageBox and ThemeStore.normalizeAssetId(UI.BgImageBox.Text)
        local bgAlphaPercent = UI.BgImageOpacityBox and tonumber(UI.BgImageOpacityBox.Text)
        UIBuilder:UpdateTheme(
            fieldColor(UI.AccentColor),
            fieldColor(UI.BgColor),
            fieldColor(UI.SliderColor),
            fieldAlpha(UI.PanelOpacityBox),
            fieldAlpha(UI.BlobOpacityBox),
            UI.FontDropdown and UI.FontDropdown.Text,
            fieldColor(UI.TextColor),
            fieldColor(UI.BlobColor),
            fieldColor(UI.ScrollBarColor),
            nil,
            bgImage,
            bgAlphaPercent and math.clamp(bgAlphaPercent / 100, 0, 1) or nil
        )
        if bgImage and UI.BgImageBox and UI.BgImageBox.Text ~= bgImage then
            UI.BgImageBox.Text = bgImage
        end
        for _, row in ipairs(COLOR_ROWS) do
            local color = fieldColor(row.ref)
            if color then
                row.ref.swatch.BackgroundColor3 = color
            end
        end
        refreshEditors()
    end

    local function openColorPicker(colorRef, title)
        if not ctx.colorPicker then
            return
        end
        local previous = hexToColor3(colorRef.hex.Text)
        ctx.colorPicker:SetOnColorChanged(function(newColor)
            colorRef.hex.Text = color3ToHex(newColor)
            colorRef.swatch.BackgroundColor3 = newColor
            applyPreviewFromFields()
        end)
        ctx.colorPicker:SetOnOK(function() end)
        ctx.colorPicker:SetOnCancel(function()
            if previous then
                colorRef.hex.Text = color3ToHex(previous)
                colorRef.swatch.BackgroundColor3 = previous
                applyPreviewFromFields()
            end
        end)
        -- A theme colour is nothing of the selection: the pick outlives a change of it.
        ctx.colorPicker:Open(previous or Color3.new(1, 1, 1), title, true)
    end

    for _, row in ipairs(COLOR_ROWS) do
        local ref = row.ref
        if ref then
            Connections["TE_" .. row.key .. "Swatch"] = ref.swatch.Activated:Connect(function()
                openColorPicker(ref, row.title)
            end)
            Connections["TE_" .. row.key] = ref.hex.FocusLost:Connect(function()
                local color = hexToColor3(ref.hex.Text)
                if color then
                    ref.hex.Text = color3ToHex(color)
                    ref.swatch.BackgroundColor3 = color
                end
                applyPreviewFromFields()
            end)
        end
    end

    if UI.PanelOpacityBox then
        Connections["TE_PanelOp"] = UI.PanelOpacityBox.FocusLost:Connect(applyPreviewFromFields)
    end
    if UI.BlobOpacityBox then
        Connections["TE_BlobOp"] = UI.BlobOpacityBox.FocusLost:Connect(applyPreviewFromFields)
    end
    if UI.BgImageBox then
        Connections["TE_BgImage"] = UI.BgImageBox.FocusLost:Connect(applyPreviewFromFields)
    end
    if UI.BgImageOpacityBox then
        Connections["TE_BgImageOp"] = UI.BgImageOpacityBox.FocusLost:Connect(applyPreviewFromFields)
    end
    if UI.FontDropdownOnChanged then
        UI.FontDropdownOnChanged(applyPreviewFromFields)
    end

    -- The shortcut goes through UI.toggleThemeEditor, so it snapshots too.
    local function openThemeEditor()
        themeSnapshot = UIBuilder:SnapshotTheme()
        populateThemeEditor()
        UI.ThemeEditor.Visible = true
    end

    local function revertAndClose()
        if themeSnapshot then
            UIBuilder:RestoreTheme(themeSnapshot)
        end
        refreshEditors()
        themeSnapshot = nil
        UI.ThemeEditor.Visible = false
    end

    UI.toggleThemeEditor = function()
        if UI.ThemeEditor and UI.ThemeEditor.Visible then
            revertAndClose()
        else
            openThemeEditor()
        end
    end
    if UI.EditThemeButton then
        Connections["OpenThemeEditor"] = UI.EditThemeButton.Activated:Connect(openThemeEditor)
    end

    -- A picker opened from a property stays open: it belongs to whoever opened it.
    if UI.ApplyTheme then
        Connections["TE_Apply"] = UI.ApplyTheme.Activated:Connect(function()
            applyPreviewFromFields()
            local mode = UI.ModeDropdown and ThemeModes.get(UI.ModeDropdown.Text).Id or T.Mode
            local textSize = UI.TextSizeDropdown and ThemeModes.textSize(tonumber(UI.TextSizeDropdown.Text))
                or T.TextSize
            -- Custom's structure and metrics change sizes, as a mode or text size does:
            -- rebuilt too.
            local customBefore = themeSnapshot
                    and themeSnapshot.Doc
                    and HttpService:JSONEncode(themeSnapshot.Doc.custom or {})
                or ""
            local customNow = HttpService:JSONEncode(T.Doc.custom or {})
            local needsRebuild = mode ~= T.Mode
                or textSize ~= T.TextSize
                or (mode == "Custom" and customBefore ~= customNow)
            T.Mode = mode
            T.TextSize = textSize
            pluginn:SetSetting("ThemeJSON", ThemeStore.encode())
            themeSnapshot = nil
            UI.ThemeEditor.Visible = false
            if needsRebuild and ctx.restartUI then
                ctx.restartUI()
            end
        end)
    end

    if UI.CancelTheme then
        Connections["TE_Cancel"] = UI.CancelTheme.Activated:Connect(revertAndClose)
    end

    local function applyPreset(preset)
        UIBuilder:UpdateTheme(
            preset.accent,
            preset.bg,
            preset.slider,
            preset.panelAlpha,
            preset.blobAlpha,
            preset.font,
            preset.textAccent,
            preset.blob,
            preset.scrollBar
        )
        refreshEditors()
        populateThemeEditor()
    end

    -- The default theme (Ashen Grace, a Custom theme) into the fields: Apply saves it and
    -- rebuilds, Cancel puts back what was there.
    if UI.ResetTheme then
        Connections["TE_Reset"] = UI.ResetTheme.Activated:Connect(function()
            local default = ThemeStore.decode(UIBuilder.DEFAULT_THEME_CODE)
            ThemeStore.apply(default)
            refreshEditors()
            populateThemeEditor()
            if UI.ModeDropdown then
                UI.ModeDropdown.Text = default.mode
            end
            if UI.TextSizeDropdown then
                UI.TextSizeDropdown.Text = tostring(default.textSize)
            end
        end)
    end

    if UI.PresetOnChanged then
        UI.PresetOnChanged(function(name)
            for _, preset in ipairs(UIBuilder.THEME_PRESETS or {}) do
                if preset.name == name then
                    applyPreset(preset)
                    break
                end
            end
        end)
    end

    if UI.ExportTheme then
        Connections["TE_Export"] = UI.ExportTheme.Activated:Connect(function()
            if UI.ThemeCodeBox then
                UI.ThemeCodeBox.Text = ThemeStore.exportCode()
            end
        end)
    end

    -- Import previews the code's colours; its mode and text size wait for Apply like any
    -- other.
    if UI.ImportTheme then
        Connections["TE_Import"] = UI.ImportTheme.Activated:Connect(function()
            local theme = UI.ThemeCodeBox and ThemeStore.decode(UI.ThemeCodeBox.Text)
            if not theme then
                return
            end
            -- The whole document previews with the inputs; Cancel puts the one from
            -- before back.
            T.Doc = theme.doc
            UIBuilder:UpdateTheme(
                theme.accent,
                theme.bg,
                theme.slider,
                theme.panelAlpha,
                theme.blobAlpha,
                theme.font,
                theme.textAccent,
                theme.blob,
                theme.scrollBar,
                nil,
                theme.bgImage,
                theme.bgImageTransparency
            )
            refreshEditors()
            populateThemeEditor()
            if theme.mode and UI.ModeDropdown then
                UI.ModeDropdown.Text = theme.mode
            end
            if theme.textSize and UI.TextSizeDropdown then
                UI.TextSizeDropdown.Text = tostring(theme.textSize)
            end
        end)
    end
end
