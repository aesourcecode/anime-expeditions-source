--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    WidgetDeck  -  mixin on Widgets: tool decks (several tool pages under one header, tabs sliding
    them into view), the tray of collapsed panels under the HUD, and auto-tidy (selection tools fold
    into the tray while nothing is selected and come back on selection).
    W.makeDeck(sg, spec) -> { Frame, Pages = { key = frame }, api, Solos }
      spec = { name, title?, titleWidth?, trayTitle?, width, minWidth?, fitWidth?, pages = { { key, label, height }, ... } }
      width, minWidth (default width; how narrow the pages may get) and a page's height: a number or
      a layout function; a deck the user resized keeps its size. fitWidth: the deck opens as narrow as
      it may be dragged (its tabs, title and buttons, never under minWidth), width still bounding it.
      api = show(key?), hide(), toggle(key?), setTab(key, animate?), activeKey(), onShow(fn(key)),
            onHide(fn(key)), onTabChange(fn(fromKey, toKey)); setSplit(on), isSplit(), solos() (DeckSplit)
      Page frames fill the shell's body (ToolShell): in Classic the whole panel (builders start at
      y = 22), else the area under the title bar. A hidden deck hides every page, so `page.Visible`
      means "on screen" (QOLWiring and SelectionHandler read it). The deck frame's ActiveTab attribute
      is saved by PanelPersistence; a page's height follows the user's resizes while it is active.
    W.makeTray(hud)                   the chip row under the HUD; once a UI, before its decks
    W.collapsePanel(panel, auto?)     hides a panel and adds its chip (TrayTitle); auto marks it for autoTidy
    W.foldPanel(panel)                adds the chip of a panel already hidden (folded in an earlier session)
    W.foldState(panel)                "auto" (autoTidy), "hand" (its minimize button) or nil
    W.restorePanel(panel)             shows it again (decks through their api)
    W.registerTidyPanel(panel)        selection tools autoTidy folds while nothing is selected
    W.autoTidy(hasSelection)
    W.makeChip(name, parent, text) / W.paintChip(button, on) / W.deckSlide()   tab chip and slide timing
    W.chipTextWidth(button, text) -> `text`'s width in the chip's font
    W.chipMetrics() -> { Height, Padding, Gap, TrayHeight } for the current mode
]]

local TextService = game:GetService("TextService")
local TweenService = game:GetService("TweenService")
local C = require(script.Parent.Constants)
local DeckSplit = require(script.Parent.DeckSplit)
local TypeScale = require(script.Parent.TypeScale)
local Motion = require(script.Parent.Motion)
local Skin = require(script.Parent.Skin)
local T = C.T
local LAYOUT = C.LAYOUT

return function(W)
    local tray = nil
    local tidyPanels = {}
    local deckApis = {}
    -- Deck frame -> { [pageKey] = panel } for the panels a split deck uses.
    local deckSolos = {}

    -- A chip's colours for its state; a selected one wears the Custom mode's button
    -- layers too.
    local function paintChip(button, on)
        button.BackgroundColor3 = on and T.Accent or T.BlobBg
        button.BackgroundTransparency = on and 0 or T.BlobAlpha
        button.TextColor3 = on and T.OnAccent or T.MutedGold
        Skin.dressLit(button, on)
    end

    -- Chip height, text padding, gap and tray chip height; Classic keeps its small chips.
    local function chipMetrics()
        if C.MODE.Structure.Classic then
            return { Height = 14, Padding = 10, Gap = 3, TrayHeight = 16 }
        end
        return { Height = 18, Padding = 14, Gap = 4, TrayHeight = 20 }
    end

    local function makeChip(name, parent, text)
        local metrics = chipMetrics()
        local button = Instance.new("TextButton")
        button.Name = name
        button.Text = text
        TypeScale.style(button, "Chip")
        button.Size = UDim2.new(0, 0, 0, metrics.Height)
        button.AutomaticSize = Enum.AutomaticSize.X
        button.BorderSizePixel = 0
        button.AutoButtonColor = false
        button.ZIndex = 12
        button.Parent = parent
        local padding = Instance.new("UIPadding")
        padding.PaddingLeft = UDim.new(0, metrics.Padding / 2)
        padding.PaddingRight = UDim.new(0, metrics.Padding / 2)
        padding.Parent = button
        W.addCorner(button, UDim.new(0, metrics.Height / 2))
        W.addStroke(button)
        paintChip(button, false)
        return button
    end

    -- A chip's face has an Enum.Font only in Classic; elsewhere it reads back as Unknown
    -- and is measured as Constants says.
    local MEASURE_BOUNDS = Vector2.new(10000, 100)
    local function chipTextWidth(button, text)
        local font = button.Font
        if font == Enum.Font.Unknown then
            font = C.SOFT_MEASURE_FONT
        end
        return TextService:GetTextSize(text, button.TextSize, font, MEASURE_BOUNDS).X
    end

    -- Shared with UIBuilder/PropertiesTabs, whose chips and page slides match a deck's.
    W.makeChip = makeChip
    W.chipTextWidth = chipTextWidth
    W.paintChip = paintChip
    W.chipMetrics = chipMetrics
    function W.deckSlide()
        return Motion.info(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
    end

    -- Room for the header buttons beside the strip in Classic; other modes leave an icon
    -- slot for each control and for DeckSplit's button.
    local CLASSIC_STRIP_ROOM = 50
    -- Spare pixels past what the header needs, so a measured width never clips a chip.
    local FLOOR_MARGIN = 2

    function W.makeDeck(sg, spec)
        local pages = spec.pages
        local measure = W.measure
        -- spec.fitWidth: the width that holds the header, set once the tabs exist.
        local fitted = nil
        local function deckWidth()
            return fitted and fitted() or measure(spec.width)
        end
        -- The shell lays the deck's default size (the first page's); the deck lays the
        -- shown page's below.
        local frame, chrome = W.makeToolShell(sg, spec.name, deckWidth, function()
            return measure(pages[1].height)
        end)
        frame.Name = spec.name
        frame:SetAttribute("TrayTitle", spec.trayTitle or spec.title or spec.name)
        local header = chrome.header
        local title = chrome.title
        local classic = C.MODE.Structure.Classic
        local classicTitleWidth = 0
        -- Outside Classic: icon slots right of the strip for the header's controls and
        -- DeckSplit's button, counted before it is added.
        local stripSlots = classic and 0 or chrome.controls + 1
        local strip = Instance.new("Frame")
        strip.Name = "Tabs"
        strip.BackgroundTransparency = 1
        strip.Parent = header
        local layout = W.addListLayout(strip, chipMetrics().Gap, Enum.FillDirection.Horizontal)
        layout.VerticalAlignment = Enum.VerticalAlignment.Center
        -- Right of the chips: the split button (DeckSplit adds it), then minimize and
        -- close.
        if classic then
            if spec.title then
                title.Text = spec.title
                classicTitleWidth = spec.titleWidth or 22
                title.Size = UDim2.new(0, classicTitleWidth, 1, 0)
            else
                title.Visible = false
            end
            strip.Position = UDim2.new(0, classicTitleWidth + 4, 0, 2)
            strip.Size = UDim2.new(1, -(classicTitleWidth + 4 + CLASSIC_STRIP_ROOM), 1, -4)
            strip.ZIndex = 12
        else
            if spec.title then
                title.Text = spec.title
                title.Size = UDim2.new(0, 0, 1, 0)
                title.AutomaticSize = Enum.AutomaticSize.X
                title.LayoutOrder = 0
                title.Parent = strip
            else
                title.Visible = false
            end
            W.lay(strip, "Size", function()
                return UDim2.new(1, -stripSlots * LAYOUT.IconSlot, 1, 0)
            end)
            strip.ZIndex = 3
        end

        -- The narrowest the deck may be dragged: what the strip's title and chips need
        -- beside the header buttons, within the pages' minimum and its width. Measured on
        -- screen (with the UI scale).
        local pageMinWidth = spec.minWidth or spec.width
        -- nil until the deck has been laid out.
        local function leastWidth()
            local width = frame.Size.X.Offset
            if width <= 0 or frame.AbsoluteSize.X <= 0 then
                return nil
            end
            local scale = frame.AbsoluteSize.X / width
            local used = 0
            local count = 0
            for _, child in ipairs(strip:GetChildren()) do
                if child:IsA("GuiObject") and child.Visible then
                    used += child.AbsoluteSize.X
                    count += 1
                end
            end
            used += math.max(count - 1, 0) * layout.Padding.Offset * scale
            local spare = (strip.AbsoluteSize.X - used) / scale
            local floor = math.ceil(width - spare) + FLOOR_MARGIN
            return math.clamp(floor, measure(pageMinWidth), math.max(measure(spec.width), measure(pageMinWidth)))
        end
        W.setResizeMinimum(frame, function()
            return leastWidth() or measure(spec.width)
        end)

        local pageFrames, tabs, heights, order = {}, {}, {}, {}
        for index, page in ipairs(pages) do
            local pageFrame = Instance.new("Frame")
            pageFrame.Name = page.key .. "Page"
            pageFrame.BackgroundTransparency = 1
            pageFrame.Size = UDim2.new(1, 0, 1, 0)
            pageFrame.Visible = false
            pageFrame.ZIndex = 1
            pageFrame.Parent = chrome.body
            pageFrames[page.key] = pageFrame
            heights[page.key] = measure(page.height)
            order[page.key] = index
            local tab = makeChip(page.key .. "Tab", strip, page.label)
            tab.LayoutOrder = index
            tabs[page.key] = tab
        end

        -- What the header needs beside the strip's content, measured as the chips are
        -- laid out (text size set first: a relayout restyles text after the slots).
        local function headerNeeds()
            local metrics = chipMetrics()
            local used, count = 0, 0
            if spec.title and not classic then
                TypeScale.style(title, title:GetAttribute("_typeRole") or "Group")
                used += math.ceil(chipTextWidth(title, spec.title))
                count += 1
            end
            for _, page in ipairs(pages) do
                local tab = tabs[page.key]
                if not classic then
                    TypeScale.style(tab, "Chip")
                end
                used += math.ceil(chipTextWidth(tab, page.label)) + metrics.Padding
                count += 1
            end
            used += math.max(count - 1, 0) * metrics.Gap
            local padding = frame:FindFirstChildOfClass("UIPadding")
            local sides = padding and padding.PaddingLeft.Offset + padding.PaddingRight.Offset or 0
            local around = classic and classicTitleWidth + 4 + CLASSIC_STRIP_ROOM or stripSlots * LAYOUT.IconSlot
            return used + around + sides + FLOOR_MARGIN
        end
        if spec.fitWidth then
            fitted = function()
                return math.max(measure(pageMinWidth), headerNeeds())
            end
        end

        local active = nil
        local tweening = false
        -- DeckSplit's state; while split the show / hide / toggle / setTab calls go to
        -- it.
        local splitState = nil
        local showListeners, hideListeners, tabListeners = {}, {}, {}
        local api = {}

        local function fire(list, ...)
            for _, fn in ipairs(list) do
                fn(...)
            end
        end

        local function syncPages()
            if splitState and splitState.isSplit() then
                return
            end
            for key, pageFrame in pairs(pageFrames) do
                pageFrame.Visible = frame.Visible and key == active
                if not frame.Visible then
                    pageFrame.Position = UDim2.new(0, 0, 0, 0)
                end
            end
        end

        -- Slides the new page in from its side of the strip and grows the deck to its
        -- height.
        function api.setTab(key, animate)
            if splitState and splitState.isSplit() then
                splitState.routed.setTab(key)
                return
            end
            local target = pageFrames[key]
            if not target then
                return
            end
            local fromKey = active
            if fromKey == key then
                syncPages()
                return
            end
            active = key
            frame:SetAttribute("ActiveTab", key)
            for tabKey, tab in pairs(tabs) do
                paintChip(tab, tabKey == key)
            end
            if not frame.Visible then
                syncPages()
                fire(tabListeners, fromKey, key)
                return
            end
            local direction = (order[key] >= (order[fromKey] or 0)) and 1 or -1
            local outgoing = fromKey and pageFrames[fromKey] or nil
            if animate then
                tweening = true
                target.Position = UDim2.new(direction, 0, 0, 0)
                target.Visible = true
                local slide = W.deckSlide()
                TweenService:Create(target, slide, { Position = UDim2.new(0, 0, 0, 0) }):Play()
                local grow =
                    TweenService:Create(frame, slide, { Size = UDim2.new(0, frame.Size.X.Offset, 0, heights[key]) })
                grow.Completed:Connect(function()
                    tweening = false
                end)
                grow:Play()
                if outgoing then
                    local leave = TweenService:Create(outgoing, slide, { Position = UDim2.new(-direction, 0, 0, 0) })
                    leave.Completed:Connect(function()
                        if active ~= fromKey then
                            outgoing.Visible = false
                        end
                        outgoing.Position = UDim2.new(0, 0, 0, 0)
                    end)
                    leave:Play()
                end
            else
                frame.Size = UDim2.new(0, frame.Size.X.Offset, 0, heights[key])
                syncPages()
            end
            fire(tabListeners, fromKey, key)
        end

        function api.show(key)
            if splitState and splitState.isSplit() then
                splitState.routed.show(key)
                return
            end
            if key then
                api.setTab(key, false)
            end
            W.restoreChip(frame)
            frame.Visible = true
            task.defer(function()
                W.resolveOverlap(frame)
            end)
        end

        function api.hide()
            if splitState and splitState.isSplit() then
                splitState.routed.hide()
                return
            end
            frame.Visible = false
        end

        -- The deck closes when its shown page is asked for again; any other page just
        -- comes forward.
        function api.toggle(key)
            if splitState and splitState.isSplit() then
                splitState.routed.toggle(key)
                return
            end
            if frame.Visible and (key == nil or key == active) then
                api.hide()
            else
                api.show(key)
            end
        end

        function api.activeKey()
            return active
        end
        function api.onShow(fn)
            table.insert(showListeners, fn)
        end
        function api.onHide(fn)
            table.insert(hideListeners, fn)
        end
        function api.onTabChange(fn)
            table.insert(tabListeners, fn)
        end

        -- A tab switches on a click only: the cursor crossing the strip on its way leaves
        -- the page be.
        for key, tab in pairs(tabs) do
            tab.Activated:Connect(function()
                api.setTab(key, true)
            end)
        end
        table.insert(W.getThemed().repaints, function()
            for tabKey, tab in pairs(tabs) do
                paintChip(tab, tabKey == active)
            end
        end)
        frame:GetPropertyChangedSignal("Size"):Connect(function()
            if not tweening and frame.Visible and active then
                heights[active] = frame.Size.Y.Offset
            end
        end)
        frame:GetPropertyChangedSignal("Visible"):Connect(function()
            syncPages()
            if frame.Visible then
                fire(showListeners, active)
            else
                fire(hideListeners, active)
            end
        end)
        api.setTab(pages[1].key, false)

        -- A layout change: each page takes its new height and the deck its new width,
        -- unless the user sized them since.
        local laidWidth = frame.Size.X.Offset
        local laidHeights = table.clone(heights)
        W.layEach(frame, function()
            local width = deckWidth()
            for _, page in ipairs(pages) do
                local height = measure(page.height)
                if heights[page.key] == laidHeights[page.key] then
                    heights[page.key] = height
                end
                laidHeights[page.key] = height
            end
            if not tweening and active and not (splitState and splitState.isSplit()) then
                local x = frame.Size.X.Offset
                if x == laidWidth then
                    x = width
                end
                frame.Size = UDim2.new(0, x, 0, heights[active])
            end
            laidWidth = width
        end)

        -- A fitted deck opens at exactly its narrowest, measured on screen as it shows
        -- (text at a UI scale renders narrower than headerNeeds measures); a width the
        -- user set stays.
        if fitted then
            frame:GetPropertyChangedSignal("Visible"):Connect(function()
                local least = frame.Visible and frame.Size.X.Offset == laidWidth and leastWidth()
                if least then
                    laidWidth = least
                    frame.Size = UDim2.new(0, least, frame.Size.Y.Scale, frame.Size.Y.Offset)
                end
            end)
        end

        splitState = DeckSplit.attach(W, {
            sg = sg,
            frame = frame,
            chrome = chrome,
            title = spec.title,
            pages = pages,
            pageFrames = pageFrames,
            heights = heights,
            width = spec.width,
            minWidth = pageMinWidth,
            api = api,
            syncPages = syncPages,
            setActive = function(key)
                active = key
                frame:SetAttribute("ActiveTab", key)
                for tabKey, tab in pairs(tabs) do
                    paintChip(tab, tabKey == key)
                end
            end
        })
        deckApis[frame] = api
        deckSolos[frame] = splitState.solos
        return { Frame = frame, Pages = pageFrames, api = api, Solos = splitState.solos }
    end

    function W.makeTray(hud)
        -- A new tray is a new UI: the decks and panels listed for the one before it are
        -- destroyed.
        tidyPanels = {}
        deckApis = {}
        deckSolos = {}
        local frame = Instance.new("Frame")
        frame.Name = "Tray"
        frame.BackgroundTransparency = 1
        frame.Size = UDim2.new(1, 0, 0, 0)
        frame.AutomaticSize = Enum.AutomaticSize.Y
        frame.LayoutOrder = 1
        frame.Parent = hud
        local layout = W.addListLayout(frame, chipMetrics().Gap, Enum.FillDirection.Horizontal)
        pcall(function()
            layout.Wraps = true
        end)
        tray = { frame = frame, chips = {}, auto = {}, shown = {} }
        table.insert(W.getThemed().repaints, function()
            for _, chip in pairs(tray.chips) do
                paintChip(chip, false)
            end
        end)
        return frame
    end

    function W.restoreChip(panel)
        if not tray then
            return
        end
        local chip = tray.chips[panel]
        if not chip then
            return
        end
        chip:Destroy()
        tray.chips[panel] = nil
        tray.auto[panel] = nil
        local shownConn = tray.shown[panel]
        if shownConn then
            shownConn:Disconnect()
            tray.shown[panel] = nil
        end
    end

    local function addChip(panel, auto)
        if tray.chips[panel] then
            return
        end
        local chip = makeChip("Chip", tray.frame, panel:GetAttribute("TrayTitle") or panel.Name)
        chip.Size = UDim2.new(0, 0, 0, chipMetrics().TrayHeight)
        tray.chips[panel] = chip
        tray.auto[panel] = auto == true
        chip.Activated:Connect(function()
            W.restorePanel(panel)
        end)
        -- A panel shown by any other path (Q-menu, shortcut, toolbar) drops its chip.
        tray.shown[panel] = panel:GetPropertyChangedSignal("Visible"):Connect(function()
            if panel.Visible then
                W.restoreChip(panel)
            end
        end)
    end

    -- The chip is recorded before the panel hides: PanelPersistence asks foldState from
    -- the Visible signal, and saves a folded panel as not closed.
    function W.collapsePanel(panel, auto)
        if not tray or not panel.Visible then
            return
        end
        addChip(panel, auto)
        panel.Visible = false
    end

    function W.foldPanel(panel)
        if not tray or panel.Visible then
            return
        end
        addChip(panel, false)
    end

    function W.foldState(panel)
        if not tray or not tray.chips[panel] then
            return nil
        end
        return tray.auto[panel] and "auto" or "hand"
    end

    function W.restorePanel(panel)
        W.restoreChip(panel)
        local api = deckApis[panel]
        if api then
            api.show()
        else
            panel.Visible = true
            task.defer(function()
                W.resolveOverlap(panel)
            end)
        end
    end

    -- A deck brings its split-mode page panels along.
    function W.registerTidyPanel(panel)
        table.insert(tidyPanels, panel)
        for _, solo in pairs(deckSolos[panel] or {}) do
            table.insert(tidyPanels, solo)
        end
    end

    -- Nothing selected: fold the open selection tools into the tray; a selection brings
    -- them back (panels folded by hand stay folded).
    function W.autoTidy(hasSelection)
        if not tray then
            return
        end
        if hasSelection then
            local restore = {}
            for panel, isAuto in pairs(tray.auto) do
                if isAuto then
                    table.insert(restore, panel)
                end
            end
            for _, panel in ipairs(restore) do
                W.restorePanel(panel)
            end
        else
            for _, panel in ipairs(tidyPanels) do
                if panel.Visible then
                    W.collapsePanel(panel, true)
                end
            end
        end
    end
end
