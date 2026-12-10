--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    ThemeWiring: the Theme Editor of every mode but Classic (ThemeWiringClassic). (ctx)
    A session holds a draft document. A change redraws the Preview (ThemeEditor/Showcase) at most
    once a frame, in its own ScreenGui apart from the UI's registries (UIBuilder.buildAside): the
    rest of the UI keeps its theme. Try on UI puts the draft on the whole UI once, by
    UIBuilder:UpdateTheme or by a rebuild (ThemeStore.setDraft) when widgets change
    (ThemeEditor/Catalogue.rebuilds); the session lives in this module, so it outlives the rebuild.
    Apply saves the draft; Cancel and close put back the theme from before.
]]

local initClassic = require(script.Parent.ThemeWiringClassic)

-- { before, draft, built, shown, view, part, opened, previewOpen } or nil. `built`: the
-- document the UI was built from; `shown`: the one it shows; `opened`: section key ->
-- open.
local session = nil
-- The Preview: { gui, scale, panel, aside, position, ms } while it is drawn.
local preview = nil
local PREVIEW_GAP = 12

local function deepCopy(value)
    if type(value) ~= "table" then
        return value
    end
    local copy = {}
    for key, inner in pairs(value) do
        copy[key] = deepCopy(inner)
    end
    return copy
end

local function same(first, second)
    if type(first) ~= "table" or type(second) ~= "table" then
        return first == second
    end
    for key, value in pairs(first) do
        if not same(value, second[key]) then
            return false
        end
    end
    for key in pairs(second) do
        if first[key] == nil then
            return false
        end
    end
    return true
end

return function(ctx)
    local UIBuilder = ctx.UIBuilder
    if UIBuilder.MODE.Structure.Classic then
        session = nil
        UIBuilder.ThemeStore.setDraft(nil)
        initClassic(ctx)
        return
    end

    local UI = ctx.UI
    local Connections = ctx.Connections
    local pluginn = ctx.plugin
    local ThemeStore = UIBuilder.ThemeStore
    local ThemeSchema = UIBuilder.ThemeSchema
    local ThemeCode = UIBuilder.ThemeCode
    local Catalogue = UIBuilder.ThemeEditorCatalogue
    local Rows = UIBuilder.ThemeEditorRows
    local Pick = UIBuilder.ThemeEditorPick
    local T = UIBuilder.Theme
    local MODE = UIBuilder.MODE
    local previewQueued = false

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

    -- Whether two documents build different UIs: a setting only a rebuild shows differs.
    local function needsRebuild(first, second)
        for _, entry in ipairs(ThemeSchema.ENTRIES) do
            if
                Catalogue.rebuilds(entry)
                and not same(ThemeSchema.value(first, entry.path), ThemeSchema.value(second, entry.path))
            then
                return true
            end
        end
        return false
    end

    -- `doc` on the UI as built: its layout, then colours, layers, background, fonts,
    -- motion, sounds.
    local function showLive(doc)
        local theme = ThemeStore.fromDocument(doc)
        T.Mode = theme.mode
        T.TextSize = theme.textSize
        T.Doc = ThemeSchema.clean(doc)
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
    end

    -- What `doc` works out to (mode, roles, structure, metrics, accent), read under its
    -- theme.
    local function viewOf(doc)
        return UIBuilder.withTheme(doc, function()
            return {
                mode = MODE.Id,
                roles = table.clone(T),
                structure = table.clone(MODE.Structure),
                layout = table.clone(UIBuilder.LAYOUT),
                hueBase = UIBuilder.hueTurn()
            }
        end)
    end

    local function draftMode()
        return session.view.mode
    end

    local function placePreview(panel)
        local editor = UI.ThemeEditor
        local scale = preview.scale.Scale
        -- The UI's own ScreenGui: one made this frame has no size yet.
        local screen = UI.ScreenGui.AbsoluteSize.X / scale
        local left = editor.AbsolutePosition.X / scale
        local right = left + editor.AbsoluteSize.X / scale + PREVIEW_GAP
        -- Its own width: a panel made this frame is not laid out yet.
        local width = panel.Size.X.Offset
        -- Right of the editor, or left where the screen ends first; else the roomier
        -- side, on screen.
        local leftEdge = left - PREVIEW_GAP - width
        local x = right
        if right + width > screen then
            x = leftEdge >= 0 and leftEdge or (screen - right >= left and screen - width or 0)
        end
        panel.Position =
            UDim2.fromOffset(math.clamp(x, 0, math.max(screen - width, 0)), editor.AbsolutePosition.Y / scale)
    end

    local function dropPreview()
        if preview then
            if preview.aside then
                UIBuilder.releaseAside(preview.aside)
            end
            preview.gui:Destroy()
            preview = nil
        end
    end

    local showPreview

    -- The last drawing's leftovers go once the new one is in; a moved panel keeps its
    -- place.
    local function drawPreview()
        if not session or not session.previewOpen then
            return
        end
        local started = os.clock()
        if not preview or not preview.gui.Parent then
            local gui = Instance.new("ScreenGui")
            gui.Name = UIBuilder.PREVIEW_UI_NAME
            gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
            gui.ResetOnSpawn = false
            local scale = Instance.new("UIScale")
            scale.Parent = gui
            gui.Parent = game:GetService("CoreGui")
            preview = { gui = gui, scale = scale }
        end
        preview.gui.DisplayOrder = UI.ScreenGui.DisplayOrder + 1
        preview.gui.Enabled = UI.ScreenGui.Enabled
        preview.scale.Scale = UI.UIScale and UI.UIScale.Scale or 1
        local old = {}
        for _, child in ipairs(preview.gui:GetChildren()) do
            if child ~= preview.scale then
                table.insert(old, child)
            end
        end
        local refs, aside = UIBuilder.buildAside(session.draft, function()
            return UIBuilder.ThemeEditorShowcase(preview.gui)
        end)
        if preview.panel then
            preview.position = preview.panel.Position
        end
        for _, child in ipairs(old) do
            child:Destroy()
        end
        if preview.aside then
            UIBuilder.releaseAside(preview.aside)
        end
        preview.panel, preview.aside = refs.ThemePreview, aside
        if preview.position then
            refs.ThemePreview.Position = preview.position
        else
            placePreview(refs.ThemePreview)
        end
        refs.ThemePreviewClose.Activated:Connect(function()
            showPreview(false)
        end)
        preview.ms = (os.clock() - started) * 1000
    end

    -- Edits in one frame draw the Preview once, on the next: a drag sends several events
    -- a frame, each its own resumption, so a deferred call would draw for each.
    local function previewSoon()
        if previewQueued then
            return
        end
        previewQueued = true
        task.delay(0, function()
            previewQueued = false
            drawPreview()
        end)
    end

    function showPreview(show)
        if not session then
            return
        end
        session.previewOpen = show
        UIBuilder.paintSegment(UI.ThemePreviewButton, show)
        if show then
            drawPreview()
        else
            dropPreview()
        end
    end

    local function clearRows(frame)
        for _, child in ipairs(frame:GetChildren()) do
            if child:IsA("GuiObject") then
                child:Destroy()
            end
        end
    end

    local render

    local function edited()
        local modeBefore = draftMode()
        session.view = viewOf(session.draft)
        previewSoon()
        if draftMode() ~= modeBefore then
            if not Catalogue.page(session.part, draftMode()) then
                session.part = Catalogue.parts(draftMode())[1].key
            end
            render()
        end
    end

    -- What a setting shows while nothing is stored: its default, or what the draft's mode
    -- gives it.
    local function shownValue(entry)
        if entry.default ~= nil then
            return ThemeSchema.value(session.draft, entry.path)
        end
        local role = string.match(entry.path, "^custom%.roles%.(.+)$")
        if role then
            local color = session.view.roles[role]
            return color and UIBuilder.color3ToHex(color) or nil
        end
        local key = string.match(entry.path, "^custom%.structure%.(.+)$")
        if key then
            local value = session.view.structure[key]
            return typeof(value) == "EnumItem" and value.Name or value
        end
        key = string.match(entry.path, "^custom%.metrics%.(.+)$")
        return key and session.view.layout[key] or nil
    end

    local function pickColor(color, onPicked)
        local picker = ctx.colorPicker
        if not picker then
            return
        end
        picker:SetOnColorChanged(onPicked)
        picker:SetOnOK(function() end)
        picker:SetOnCancel(function()
            onPicked(color)
        end)
        -- A theme colour is nothing of the selection: the pick outlives a change of it.
        picker:Open(color, "Theme colour", true)
    end

    local function bindingFor(entry)
        return {
            get = function()
                return ThemeSchema.get(session.draft, entry.path)
            end,
            shown = function()
                return shownValue(entry)
            end,
            set = function(value)
                if value ~= nil then
                    value = ThemeSchema.validate(entry, value)
                    if value == nil then
                        return
                    end
                end
                ThemeSchema.set(session.draft, entry.path, value)
                edited()
            end,
            pickColor = pickColor
        }
    end

    local function renderParts()
        local list = UI.ThemePartsList
        clearRows(list)
        local group = nil
        for index, part in ipairs(Catalogue.parts(draftMode())) do
            if part.group ~= group and part.group then
                Rows.group(list, part.group, index * 2 - 1)
            end
            group = part.group
            local button = Rows.part(list, part, part.key == session.part, index * 2)
            if button then
                button.Activated:Connect(function()
                    session.part = part.key
                    render()
                end)
            end
        end
    end

    local function renderPage()
        local page = UI.ThemePage
        clearRows(page)
        local content = Catalogue.page(session.part, draftMode())
        if not content then
            return
        end
        Rows.pageHeading(page, content.title, content.note)
        for index, section in ipairs(content.sections) do
            if section.follows and ThemeSchema.value(session.draft, section.follows.path) ~= true then
                continue
            end
            local ticked = section.toggle and ThemeSchema.value(session.draft, section.toggle.path) == true
            local opened = session.opened[section.key]
            if opened == nil then
                opened = ticked or not section.toggle
            end
            local body = Rows.section(page, section, index * 10, opened, ticked, function(on)
                ThemeSchema.set(session.draft, section.toggle.path, on)
                session.opened[section.key] = on
                edited()
                renderPage()
            end, function()
                session.opened[section.key] = not opened
                renderPage()
            end)
            for order, entry in ipairs(section.entries) do
                Rows.setting(body, entry, order, bindingFor(entry))
            end
        end
    end

    -- The accent turned through the whole circle; the handle at the draft's turn.
    local HUE_STOPS = 12
    local function renderHue()
        local base = session.view.hueBase
        local turn = tonumber(ThemeSchema.value(session.draft, "hue")) or 0
        if base then
            local ColorMath = UIBuilder.ThemeModes.ColorMath
            local keypoints = {}
            for stop = 0, HUE_STOPS do
                table.insert(
                    keypoints,
                    ColorSequenceKeypoint.new(stop / HUE_STOPS, ColorMath.turnHue(base, stop * 360 / HUE_STOPS))
                )
            end
            UI.ThemeHueRamp.Color = ColorSequence.new(keypoints)
            UI.ThemeHueHandle.BackgroundColor3 = ColorMath.turnHue(base, turn)
        end
        UI.ThemeHueHandle.Position = UDim2.fromScale(turn / 360, 0.5)
        if not UI.ThemeHueBox:IsFocused() then
            UI.ThemeHueBox.Text = turn == 0 and "0°" or string.format("+%d°", turn)
        end
    end

    local function renderHeader()
        UI.ThemeInvertButton.Text = ThemeSchema.value(session.draft, "invert") and "Inverted" or "Invert"
        renderHue()
        UI.ModeDropdown.Text = ThemeSchema.value(session.draft, "mode")
        UI.TextSizeDropdown.Text = tostring(ThemeSchema.value(session.draft, "textSize"))
        UI.ThemeNameBox.Text = ThemeSchema.value(session.draft, "name")
        UI.ThemeBaseDropdown.Text = ThemeSchema.value(session.draft, "custom.base")
        local roles = session.view.roles
        local matching = UIBuilder.presetMatching({
            accent = roles.InputAccent,
            bg = roles.InputBg,
            blob = roles.InputBlob,
            slider = roles.InputSlider,
            scrollBar = roles.InputScrollBar
        })
        UI.ThemePresetDropdown.Text = matching or "Custom"
    end

    function render()
        renderHeader()
        renderParts()
        renderPage()
    end

    local function endSession()
        Pick.stop()
        session = nil
        ThemeStore.setDraft(nil)
        UI.ThemeEditor.Visible = false
        dropPreview()
    end

    local function apply()
        local draft = ThemeSchema.clean(session.draft)
        local rebuild = needsRebuild(draft, session.built)
        -- The UI shows the theme from before, or an older try: it takes the draft now.
        if not rebuild and not same(draft, session.shown) then
            showLive(draft)
        end
        ThemeStore.apply(ThemeStore.fromDocument(draft))
        pluginn:SetSetting("ThemeJSON", ThemeStore.encode())
        endSession()
        if rebuild and ctx.restartUI then
            ctx.restartUI()
        end
    end

    local function cancel()
        if not session then
            UI.ThemeEditor.Visible = false
            return
        end
        local before = session.before
        local rebuild = needsRebuild(before, session.built)
        local shown = session.shown
        endSession()
        if rebuild and ctx.restartUI then
            ThemeStore.apply(ThemeStore.fromDocument(before))
            ctx.restartUI()
        elseif not same(shown, before) then
            -- Shown first, so UpdateTheme sees the colours change from the tried draft's.
            showLive(before)
            ThemeStore.apply(ThemeStore.fromDocument(before))
        end
    end

    local function open()
        if not session then
            local current = ThemeStore.document()
            local first = nil
            for _, part in ipairs(Catalogue.parts(MODE.Id)) do
                first = first or part.key
            end
            session = {
                before = current,
                draft = deepCopy(current),
                built = deepCopy(current),
                shown = deepCopy(current),
                view = viewOf(current),
                part = first,
                opened = {},
                previewOpen = true
            }
        end
        if not Catalogue.page(session.part, draftMode()) then
            session.part = Catalogue.parts(draftMode())[1].key
        end
        render()
        UI.ThemeEditor.Visible = true
        UIBuilder.paintSegment(UI.ThemePreviewButton, session.previewOpen)
        -- Once the editor is laid out, so the Preview opens beside it.
        task.defer(drawPreview)
    end

    -- Opens the editor on a part (Catalogue key): Pick and the Studio checks go through
    -- it.
    UI.showThemePart = function(key)
        open()
        if Catalogue.page(key, draftMode()) then
            session.part = key
            render()
        end
    end

    UI.toggleThemeEditor = function()
        if UI.ThemeEditor.Visible then
            cancel()
        else
            open()
        end
    end
    if UI.EditThemeButton then
        Connections["OpenThemeEditor"] = UI.EditThemeButton.Activated:Connect(open)
    end
    Connections["TE_Apply"] = UI.ApplyTheme.Activated:Connect(apply)
    Connections["TE_Cancel"] = UI.CancelTheme.Activated:Connect(cancel)
    Connections["TE_Close"] = UI.ThemeCloseButton.Activated:Connect(cancel)
    -- Pick: the next press on the UI opens the part that edits it (outside Custom, the
    -- colours).
    local function partOf(surface)
        if draftMode() == "Custom" then
            return Catalogue.partOfSurface(surface)
        end
        return "Colours"
    end
    local function labelOf(key)
        for _, part in ipairs(Catalogue.parts(draftMode())) do
            if part.key == key then
                return part.label
            end
        end
        return key
    end
    UI.startThemePick = function()
        UI.ThemePickButton.Text = "Picking"
        Pick.start(UI.ScreenGui, UIBuilder.getThemed(), {
            partOf = partOf,
            label = labelOf,
            onPicked = UI.showThemePart,
            onDone = function()
                UI.ThemePickButton.Text = "Pick"
            end
        })
    end
    Connections["TE_Pick"] = UI.ThemePickButton.Activated:Connect(UI.startThemePick)

    -- The draft's other polarity, previewed like a colour (ThemeModes/Invert).
    UI.toggleThemeInvert = function()
        ThemeSchema.set(session.draft, "invert", ThemeSchema.value(session.draft, "invert") ~= true or nil)
        edited()
        renderHeader()
        renderPage()
    end
    Connections["TE_Invert"] = UI.ThemeInvertButton.Activated:Connect(UI.toggleThemeInvert)

    -- The draft's colours turned around the hue circle (ThemeSchema "hue", 0 to 359).
    local function previewHue()
        if not session then
            return
        end
        edited()
        renderHeader()
    end
    UI.setThemeHue = function(degrees)
        open()
        local turn = math.floor(degrees + 0.5) % 360
        ThemeSchema.set(session.draft, "hue", turn ~= 0 and turn or nil)
        renderHue()
    end
    local draggingHue = false
    local function hueAt(x)
        local strip = UI.ThemeHueStrip
        local share = math.clamp((x - strip.AbsolutePosition.X) / math.max(strip.AbsoluteSize.X, 1), 0, 1)
        -- The right end is a full turn: the theme as made.
        return share >= 1 and 0 or share * 360
    end
    Connections["TE_HuePress"] = UI.ThemeHueCatcher.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 then
            draggingHue = true
            UI.setThemeHue(hueAt(input.Position.X))
            previewHue()
        end
    end)
    Connections["TE_HueDrag"] = game:GetService("UserInputService").InputChanged:Connect(function(input)
        if draggingHue and input.UserInputType == Enum.UserInputType.MouseMovement then
            UI.setThemeHue(hueAt(input.Position.X))
            previewHue()
        end
    end)
    Connections["TE_HueRelease"] = game:GetService("UserInputService").InputEnded:Connect(function(input)
        if draggingHue and input.UserInputType == Enum.UserInputType.MouseButton1 then
            draggingHue = false
            previewHue()
        end
    end)
    Connections["TE_HueBox"] = UI.ThemeHueBox.FocusLost:Connect(function()
        local typed = tonumber((string.gsub(UI.ThemeHueBox.Text, "[^%d%.%-]", "")))
        if typed then
            UI.setThemeHue(typed)
            previewHue()
        else
            renderHue()
        end
    end)
    Connections["TE_HueReset"] = UI.ThemeHueReset.Activated:Connect(function()
        UI.setThemeHue(0)
        previewHue()
    end)

    -- Sets one setting as its row does, for the Studio checks: typing cannot be simulated
    -- in edit mode.
    UI.setThemeSetting = function(path, value)
        open()
        bindingFor(ThemeSchema.byPath[path]).set(value)
        renderHeader()
    end

    -- The Studio checks call these: a click cannot be simulated in edit mode.
    UI.toggleThemePreview = function()
        showPreview(not session.previewOpen)
    end
    Connections["TE_Preview"] = UI.ThemePreviewButton.Activated:Connect(UI.toggleThemePreview)
    -- The Preview's ScreenGui follows the UI's being shown and its scale.
    Connections["TE_PreviewShown"] = UI.ScreenGui:GetPropertyChangedSignal("Enabled"):Connect(function()
        if preview then
            preview.gui.Enabled = UI.ScreenGui.Enabled
        end
    end)
    if UI.UIScale then
        Connections["TE_PreviewScale"] = UI.UIScale:GetPropertyChangedSignal("Scale"):Connect(function()
            if preview then
                preview.scale.Scale = UI.UIScale.Scale
            end
        end)
    end
    -- The last Preview's draw time in ms, for the checks.
    UI.themePreviewMs = function()
        return preview and preview.ms
    end

    -- Unsaved: Cancel puts back the theme from before. Later edits show on the Preview
    -- only.
    UI.tryThemeOnUI = function()
        if not session then
            return
        end
        local draft = ThemeSchema.clean(session.draft)
        session.shown = deepCopy(draft)
        ThemeStore.setDraft(session.shown)
        if needsRebuild(draft, session.built) and ctx.restartUI then
            session.built = deepCopy(draft)
            ctx.restartUI()
            return
        end
        showLive(draft)
    end
    Connections["TE_Try"] = UI.TryTheme.Activated:Connect(UI.tryThemeOnUI)

    -- Back to the default theme (Ashen Grace), name and all.
    Connections["TE_Reset"] = UI.ResetTheme.Activated:Connect(function()
        session.draft = ThemeStore.defaultDocument()
        session.opened = {}
        edited()
        render()
    end)

    -- Copy selects the code in the box: a plugin cannot write the clipboard, Ctrl+C can.
    Connections["TE_Copy"] = UI.CopyTheme.Activated:Connect(function()
        local code = ThemeCode.encode(ThemeSchema.clean(session.draft))
        UI.ThemeCodeBox.Text = code
        UI.ThemeCodeBox:CaptureFocus()
        UI.ThemeCodeBox.CursorPosition = #code + 1
        UI.ThemeCodeBox.SelectionStart = 1
    end)

    Connections["TE_Import"] = UI.ImportTheme.Activated:Connect(function()
        local theme = ThemeStore.decode(UI.ThemeCodeBox.Text)
        if not theme or not session then
            return
        end
        session.draft = deepCopy(theme.doc)
        session.opened = {}
        edited()
        render()
    end)

    UI.ModeOnChanged(function(name)
        ThemeSchema.set(session.draft, "mode", name)
        if name == "Classic" then
            apply()
            return
        end
        edited()
    end)
    UI.TextSizeOnChanged(function(size)
        ThemeSchema.set(session.draft, "textSize", tonumber(size))
        edited()
    end)
    UI.ThemeBaseOnChanged(function(name)
        ThemeSchema.set(session.draft, "custom.base", name)
        edited()
    end)
    UI.ThemePresetOnChanged(function(name)
        local preset = UIBuilder.presetNamed(name)
        if not preset then
            return
        end
        for key, color in pairs({
            accent = preset.accent,
            bg = preset.bg,
            blob = preset.blob,
            slider = preset.slider,
            scrollBar = preset.scrollBar,
            textAccent = preset.textAccent
        }) do
            ThemeSchema.set(session.draft, key, UIBuilder.color3ToHex(color))
        end
        ThemeSchema.set(session.draft, "font", preset.font)
        edited()
        renderPage()
    end)
    Connections["TE_Name"] = UI.ThemeNameBox.FocusLost:Connect(function()
        ThemeSchema.set(
            session.draft,
            "name",
            ThemeSchema.validate(ThemeSchema.byPath.name, UI.ThemeNameBox.Text) or ""
        )
    end)

    -- A rebuild mid-session (a size change, or the mode) opens the editor again where it
    -- was.
    if session then
        open()
    end
end
