--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    DeckSplit  -  lets a tool deck come apart into one panel per page, and back.
    DeckSplit.attach(W, deck) builds one hidden panel per page (title "<deck title> <page label>", its
    own close / minimize / resize, and a merge button) and adds to deck.api:
      setSplit(on)   on: each page into its own panel, the shown ones side by side where the deck
                     was; off: the pages go back into the deck
      isSplit()
      solos()        { [pageKey] = panel }
    While split, show / hide / toggle / setTab act on the page panels (WidgetDeck routes them here), a
    page frame is Visible exactly when its panel is (QOLWiring and SelectionHandler read it), and the
    deck frame stays hidden. The deck frame's Split attribute mirrors the state (PanelPersistence saves it).
    deck is WidgetDeck.makeDeck's: { sg, frame, chrome (its ToolShell; page frames live in a shell's
      body), title, pages, pageFrames, heights, width, minWidth (numbers or functions), api, getActive,
      setActive, syncPages }
    A page panel is no narrower than deck.minWidth, its header buttons and a few letters of its title.
    Mutates the deck's LIVE page frames: Parent and Visible.
]]

local DeckSplit = {}

-- "Pull apart" on the deck, "put together" on a page panel. The theme fonts carry these
-- glyphs.
local SPLIT_TEXT = "\u{25C0}\u{25B6}"
local MERGE_TEXT = "\u{25B6}\u{25C0}"
local PANEL_GAP = 4
-- Width a page panel's title keeps beside its header buttons at the panel's narrowest.
local TITLE_ROOM = 40

function DeckSplit.attach(W, deck)
    local api = deck.api
    local solos = {}
    local split = false

    for _, page in ipairs(deck.pages) do
        local panel, chrome = W.makeToolShell(deck.sg, deck.frame.Name .. page.key, deck.width, function()
            return deck.heights[page.key]
        end)
        panel.Name = deck.frame.Name .. page.key
        local title = (deck.title and (deck.title .. " ") or "") .. page.label
        panel:SetAttribute("TrayTitle", title)
        chrome.addButton("Split", MERGE_TEXT, function()
            api.setSplit(false)
        end)
        chrome.title.Text = title
        W.lay(chrome.title, "Size", function()
            return UDim2.new(1, -(chrome.controlsWidth() + 4), 1, 0)
        end)
        chrome.title.TextTruncate = Enum.TextTruncate.AtEnd
        local padding = panel:FindFirstChildOfClass("UIPadding")
        W.setResizeMinimum(panel, function()
            local sidePadding = 0
            if padding then
                sidePadding = padding.PaddingLeft.Offset + padding.PaddingRight.Offset
            end
            return math.max(W.measure(deck.minWidth), chrome.controlsWidth() + TITLE_ROOM + sidePadding)
        end)
        panel:GetPropertyChangedSignal("Visible"):Connect(function()
            if split then
                deck.pageFrames[page.key].Visible = panel.Visible
            end
        end)
        solos[page.key] = panel
    end

    local function anySoloShowing()
        for _, panel in pairs(solos) do
            if panel.Visible then
                return true
            end
        end
        return false
    end

    -- Opens the page panels in `keys` side by side, starting at the deck's place.
    local function openSideBySide(keys)
        local origin = deck.frame.Position
        local offset = 0
        for _, key in ipairs(keys) do
            local panel = solos[key]
            panel.Position = origin + UDim2.fromOffset(offset, 0)
            panel.Visible = true
            offset += panel.Size.X.Offset + PANEL_GAP
            task.defer(function()
                W.resolveOverlap(panel)
            end)
        end
    end

    function api.setSplit(on)
        if on == split then
            return
        end
        if on then
            local wasShowing = deck.frame.Visible
            split = true
            deck.frame.Visible = false
            for _, page in ipairs(deck.pages) do
                local pageFrame = deck.pageFrames[page.key]
                local panel = solos[page.key]
                panel.Size = UDim2.new(0, deck.frame.Size.X.Offset, 0, deck.heights[page.key])
                pageFrame.Parent = W.toolChrome(panel).body
                pageFrame.Position = UDim2.new(0, 0, 0, 0)
                pageFrame.Visible = false
            end
            if wasShowing then
                local keys = {}
                for _, page in ipairs(deck.pages) do
                    table.insert(keys, page.key)
                end
                openSideBySide(keys)
            end
        else
            local reopen = anySoloShowing()
            local first = nil
            for _, page in ipairs(deck.pages) do
                local panel = solos[page.key]
                if panel.Visible and not first then
                    first = page.key
                end
                deck.heights[page.key] = panel.Size.Y.Offset
                panel.Visible = false
                deck.pageFrames[page.key].Parent = deck.chrome.body
            end
            split = false
            if first then
                deck.setActive(first)
            end
            deck.syncPages()
            if reopen then
                api.show()
            end
        end
        deck.frame:SetAttribute("Split", split)
    end

    function api.isSplit()
        return split
    end

    function api.solos()
        return solos
    end

    -- Split-mode versions of the deck calls; WidgetDeck asks `handles(key)` first.
    local routed = {}
    function routed.show(key)
        if key and solos[key] then
            W.restoreChip(solos[key])
            solos[key].Visible = true
            deck.setActive(key)
            task.defer(function()
                W.resolveOverlap(solos[key])
            end)
            return
        end
        local keys = {}
        for _, page in ipairs(deck.pages) do
            table.insert(keys, page.key)
        end
        openSideBySide(keys)
    end
    function routed.hide()
        for _, panel in pairs(solos) do
            panel.Visible = false
        end
    end
    function routed.toggle(key)
        if key and solos[key] then
            if solos[key].Visible then
                solos[key].Visible = false
            else
                routed.show(key)
            end
            return
        end
        if anySoloShowing() then
            routed.hide()
        else
            routed.show()
        end
    end
    function routed.setTab(key)
        if solos[key] then
            deck.setActive(key)
        end
    end

    -- A path that shows the deck itself while split (a stale tray chip) opens the page
    -- panels.
    deck.frame:GetPropertyChangedSignal("Visible"):Connect(function()
        if split and deck.frame.Visible then
            deck.frame.Visible = false
            routed.show()
        end
    end)

    deck.chrome.addButton("Split", SPLIT_TEXT, function()
        api.setSplit(true)
    end)
    deck.frame:SetAttribute("Split", false)
    return {
        isSplit = function()
            return split
        end,
        routed = routed,
        solos = solos
    }
end

return DeckSplit
