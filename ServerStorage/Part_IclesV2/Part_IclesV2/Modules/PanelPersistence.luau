--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    PanelPersistence  -  keeps the panels' layout across sessions (plugin settings) and across a
    rebuild of the UI in place (a theme mode or text size change).
      attach(UI, plugin, editors): puts the saved layout into a new UI and keeps saving it. The
        editors (graph editor, colour picker, gradient editor) keep their place once moved by hand,
        and their size when ResizesByHand().
      settingKeys() -> { key, ... }: the settings named after a panel or deck (Panel_, Tab_, Split_)
        this module keeps; SettingsHandoff carries them.
      restart(teardown, setup, current): rebuilds the UI hidden (ctx.UIBuilder.buildHidden) and swaps
        it in one frame, keeping the Properties toggle and the selection's panels. current() -> UI, ctx.
    Plugin settings:
      Panel_<name>    true, "folded" (a chip in the HUD tray) or false; a tool autoTidy folded counts
                      as open (Studio usually closes with nothing selected). Tab_ / Split_<deck>: decks.
      PanelPositions  { [name] = { xScale, xOffset, yScale, yOffset } }, SAVE_DELAY_SECONDS after a
                      move and at once on destroy; a panel parked on another workspace is not saved.
      PanelSizes      { [name] = { width, height } }: offsets ADDED to the default size, written per
                      dragged axis, so a resize carries across modes.
    Reset Layout moves the panels (saving the defaults) and drops the sizes it reset.
    Cross-file: Widgets.makeResizable calls Widgets.onPanelResized(panel, axis), set here. Sizes are
    restored before PropertiesTabs.bindStore, which reads the Properties panel's height.
    WidgetDeck.collapsePanel records a fold before hiding the panel, so W.foldState is right when
    Visible fires here. restart reads ctx.propsToggleEnabled, ctx.togglePropsVisible (QOLWiring),
    ctx.SelectionHandler and ctx._refreshOpt (init.server.lua).
]]

local Selection = game:GetService("Selection")

local W = require(script.Parent.UIBuilder.Widgets)
local DeckPages = require(script.Parent.UIBuilder.DeckPages)

local SAVE_DELAY_SECONDS = 1
local POSITIONS_SETTING = "PanelPositions"
local SIZES_SETTING = "PanelSizes"
local OPEN_KEYS = { "HuePanel", "EmitCodePanel", "SettingsPanel", "ReDeck", "PropertyToolsDeck", "QMenu" }
local FOLDED = "folded"
local DECK_KEYS = { "ReDeck", "PropertyToolsDeck" }
local POSITION_KEYS = {
    "HUD",
    "PropsPanel",
    "SettingsPanel",
    "QMenu",
    "ReDeck",
    "PropertyToolsDeck",
    "HuePanel",
    "EmitCodePanel",
    "InventoryPanel"
}
-- Resizable panels whose size is the user's alone. A deck keeps a height per page and is
-- left out.
local SIZE_KEYS = { "PropsPanel", "InventoryPanel", "HuePanel", "EmitCodePanel" }
-- A restored size keeps at least this share of the default, so one from a smaller text
-- size fits.
local LEAST_SIZE_SHARE = 0.6

local PanelPersistence = {}

-- Writes the positions still waiting out their delay. Set by attach; restart calls it.
local flushPositions = nil

local function readTable(pluginRef, settingName)
    local ok, saved = pcall(function()
        return pluginRef:GetSetting(settingName)
    end)
    if ok and type(saved) == "table" then
        return saved
    end
    return {}
end

local function openState(panel)
    if panel.Visible then
        return true
    end
    local fold = W.foldState(panel)
    if fold == "auto" then
        return true
    end
    if fold == "hand" then
        return FOLDED
    end
    return false
end

-- Records `panel`'s open state and applies last session's now. `show` opens it (nil: not
-- this module's to show); `hide` is for a panel built showing.
local function persistOpen(pluginRef, panel, settingName, show, hide)
    local saved = pluginRef:GetSetting(settingName)
    if saved == true and show then
        show()
    elseif saved == FOLDED and show then
        W.foldPanel(panel)
    elseif saved == false and hide then
        hide()
    end
    panel:GetPropertyChangedSignal("Visible"):Connect(function()
        pluginRef:SetSetting(settingName, openState(panel))
    end)
end

-- editorOf: panel -> editor. Returns the editors' part of Reset Layout and the
-- pending-position flush. Mutates the LIVE panels' Position at build and on that reset.
local function persistPositions(pluginRef, panels, editorOf)
    local positions = readTable(pluginRef, POSITIONS_SETTING)
    local pending = {}
    local homes = {}

    -- A pushed panel (PanelPush) is saved where it belongs, not where the push holds it.
    local function record(panel)
        local position = W.restingPosition(panel)
        positions[panel.Name] = { position.X.Scale, position.X.Offset, position.Y.Scale, position.Y.Offset }
    end
    local function write()
        pcall(function()
            pluginRef:SetSetting(POSITIONS_SETTING, positions)
        end)
    end

    local function flush()
        local any = false
        for panel in pairs(pending) do
            if panel.Parent and not panel:GetAttribute("_workspaceParked") then
                record(panel)
                any = true
            end
        end
        table.clear(pending)
        if any then
            write()
        end
    end
    flushPositions = flush

    -- Positions are set outright below: a pushed panel goes back to its own place first
    -- (PanelPush).
    W.releasePushes()
    for _, panel in ipairs(panels) do
        local editor = editorOf[panel]
        local placesItself = editor ~= nil and editor.IsPlacedByHand ~= nil
        if editor then
            homes[panel] = panel.Position
            -- Hidden as built: a saved place off a smaller screen is pulled in when it
            -- shows.
            panel:GetPropertyChangedSignal("Visible"):Connect(function()
                if panel.Visible then
                    task.defer(W.resolveOverlap, panel)
                end
            end)
        end

        local place = positions[panel.Name]
        if type(place) == "table" and #place == 4 then
            panel.Position = UDim2.new(place[1], place[2], place[3], place[4])
            if placesItself then
                editor:SetPlacedByHand(true)
            end
            task.defer(function()
                W.resolveOverlap(panel)
            end)
        end
        panel:GetPropertyChangedSignal("Position"):Connect(function()
            if panel:GetAttribute("_workspaceParked") then
                return
            end
            if placesItself and not editor:IsPlacedByHand() then
                return
            end
            local stamp = os.clock()
            pending[panel] = stamp
            task.delay(SAVE_DELAY_SECONDS, function()
                if pending[panel] ~= stamp or panel:GetAttribute("_workspaceParked") then
                    return
                end
                pending[panel] = nil
                record(panel)
                write()
            end)
        end)
    end

    return function()
        for panel, home in pairs(homes) do
            local editor = editorOf[panel]
            if editor.SetPlacedByHand then
                editor:SetPlacedByHand(false)
            end
            pending[panel] = nil
            positions[panel.Name] = nil
            panel.Position = home
        end
        write()
    end,
        flush
end

-- Mutates the LIVE panels' Size once at build. Returns the sizes' part of Reset Layout,
-- run after UIBuilder's.
local function persistSizes(pluginRef, panels)
    local changes = readTable(pluginRef, SIZES_SETTING)
    local defaults = {}

    local function write()
        pcall(function()
            pluginRef:SetSetting(SIZES_SETTING, changes)
        end)
    end

    for _, panel in ipairs(panels) do
        local default = panel.Size
        defaults[panel] = default
        local change = changes[panel.Name]
        local added = type(change) == "table" and tonumber(change[1]) and tonumber(change[2])
        if added and (change[1] ~= 0 or change[2] ~= 0) then
            local width = math.max(default.X.Offset + change[1], default.X.Offset * LEAST_SIZE_SHARE)
            local height = math.max(default.Y.Offset + change[2], default.Y.Offset * LEAST_SIZE_SHARE)
            panel.Size = UDim2.new(default.X.Scale, math.floor(width), default.Y.Scale, math.floor(height))
        end
    end

    -- A pushed panel (PanelPush) counts at the size it has when nothing holds it.
    W.onPanelResized = function(panel, axis)
        local default = defaults[panel]
        if not default then
            return
        end
        local size = W.restingSize(panel)
        local change = changes[panel.Name]
        if type(change) ~= "table" then
            change = { 0, 0 }
        end
        if axis == "x" then
            change[1] = size.X.Offset - default.X.Offset
        else
            change[2] = size.Y.Offset - default.Y.Offset
        end
        changes[panel.Name] = change
        write()
    end

    return function()
        for panel, default in pairs(defaults) do
            if W.restingSize(panel) == default then
                changes[panel.Name] = nil
            end
        end
        write()
    end
end

function PanelPersistence.attach(UI, pluginRef, editors)
    local solosByDeck = { ReDeck = UI.ReDeckSolos, PropertyToolsDeck = UI.PropertyToolsDeckSolos }

    -- Split state first, so the open-panel pass below shows page panels rather than the
    -- deck.
    for _, key in ipairs(DECK_KEYS) do
        local panel = UI[key]
        local api = UI[key .. "Api"]
        if panel and api and api.setSplit then
            if pluginRef:GetSetting("Split_" .. key) == true then
                api.setSplit(true)
            end
            panel:GetAttributeChangedSignal("Split"):Connect(function()
                pluginRef:SetSetting("Split_" .. key, panel:GetAttribute("Split") == true)
            end)
        end
    end

    for _, key in ipairs(DECK_KEYS) do
        local panel = UI[key]
        local api = UI[key .. "Api"]
        if panel and api then
            local saved = pluginRef:GetSetting("Tab_" .. key)
            if type(saved) == "string" then
                api.setTab(saved, false)
            end
            panel:GetAttributeChangedSignal("ActiveTab"):Connect(function()
                pluginRef:SetSetting("Tab_" .. key, panel:GetAttribute("ActiveTab"))
            end)
        end
    end

    local positioned = {}
    for _, key in ipairs(POSITION_KEYS) do
        if UI[key] then
            table.insert(positioned, UI[key])
        end
    end
    for _, solos in pairs(solosByDeck) do
        for _, solo in pairs(solos) do
            table.insert(positioned, solo)
        end
    end
    local editorOf = {}
    for _, editor in ipairs(editors or {}) do
        local panel = editor:GetPanel()
        if panel then
            editorOf[panel] = editor
            table.insert(positioned, panel)
        end
    end
    local resetEditors, flush = persistPositions(pluginRef, positioned, editorOf)
    -- A panel moved within the save delay of Studio closing or the plugin being switched
    -- off.
    UI.ScreenGui.Destroying:Connect(flush)

    local sized = {}
    for _, key in ipairs(SIZE_KEYS) do
        if UI[key] then
            table.insert(sized, UI[key])
        end
    end
    -- An editor resized by hand keeps its size too; Reset Layout knows only the UI's
    -- panels, so it is reset here.
    local editorSizes = {}
    for _, editor in ipairs(editors or {}) do
        if editor.ResizesByHand and editor:ResizesByHand() then
            local panel = editor:GetPanel()
            editorSizes[panel] = panel.Size
            table.insert(sized, panel)
        end
    end
    local dropResetSizes = persistSizes(pluginRef, sized)

    local resetLayout = UI.ResetLayout
    if resetLayout then
        UI.ResetLayout = function()
            resetLayout()
            for panel, size in pairs(editorSizes) do
                panel.Size = size
            end
            dropResetSizes()
            resetEditors()
        end
    end

    for _, key in ipairs(OPEN_KEYS) do
        local panel = UI[key]
        if panel then
            local api = UI[key .. "Api"]
            local isSplit = api and api.isSplit and api.isSplit()
            -- A split deck's own frame stays hidden; its page panels are restored below.
            local show = nil
            if not isSplit then
                show = function()
                    if api then
                        api.show()
                    else
                        panel.Visible = true
                    end
                end
            end
            persistOpen(pluginRef, panel, "Panel_" .. key, show)
        end
    end
    for deckKey, solos in pairs(solosByDeck) do
        local api = UI[deckKey .. "Api"]
        local isSplit = api and api.isSplit and api.isSplit()
        for _, solo in pairs(solos) do
            -- Page panels hold their page only while the deck is split.
            local show = nil
            if isSplit then
                show = function()
                    solo.Visible = true
                end
            end
            persistOpen(pluginRef, solo, "Panel_" .. solo.Name, show)
        end
    end
    -- The bottom bar's strip of toggles is built closed and the counter showing.
    local strip = UI.Toggles and UI.Toggles.strip
    if strip then
        persistOpen(pluginRef, strip, "Panel_ToggleStrip", function()
            strip.Visible = true
        end)
    end
    local counter = UI.Counter
    if counter then
        persistOpen(pluginRef, counter, "Panel_Counter", nil, function()
            counter.Visible = false
        end)
    end

    if UI.PropsTabs then
        UI.PropsTabs.bindStore(pluginRef)
    end
end

function PanelPersistence.settingKeys()
    local keys = { "Panel_ToggleStrip", "Panel_Counter" }
    for _, key in ipairs(OPEN_KEYS) do
        table.insert(keys, "Panel_" .. key)
    end
    for _, key in ipairs(DECK_KEYS) do
        table.insert(keys, "Tab_" .. key)
        table.insert(keys, "Split_" .. key)
        for _, page in ipairs(DeckPages[key] or {}) do
            table.insert(keys, "Panel_" .. key .. page)
        end
    end
    return keys
end

-- What a session holds that no setting does.
local function capture(ctx)
    return {
        propsOff = ctx.propsToggleEnabled == false
    }
end

-- Mutates the LIVE panels of the rebuilt UI. The selection handler shows the Properties
-- panel, the HUD's rows and the selection tools for what is selected, as a selection
-- change would.
local function putBack(ctx, kept)
    if kept.propsOff and ctx.propsToggleEnabled and ctx.togglePropsVisible then
        ctx.togglePropsVisible()
    end
    if ctx.SelectionHandler then
        ctx.SelectionHandler(Selection:Get())
    end
    if ctx._refreshOpt then
        ctx._refreshOpt()
    end
end

function PanelPersistence.restart(teardown, setup, current)
    task.defer(function()
        local UI, ctx = current()
        local kept = (UI and ctx) and capture(ctx) or nil
        -- A panel moved within the save delay is written now: the new UI reads the
        -- setting.
        if flushPositions then
            flushPositions()
        end
        -- teardown leaves a ScreenGui it is not handed: the UI being replaced stays drawn
        -- until the swap.
        local builder = ctx and ctx.UIBuilder
        local old = UI and UI.ScreenGui
        if old and builder then
            old.Name = builder.RETIRED_UI_NAME
            UI.ScreenGui = nil
            builder.buildHidden = true
        end
        teardown()
        -- A failed setup still ends the swap: no old UI is left on screen and no later
        -- build stays hidden.
        local built, problem = pcall(setup)
        -- setup also stops short of a UI behind the licence gate or when the plugin is
        -- switched off, before any build has read the flag.
        if builder then
            builder.buildHidden = nil
        end
        UI, ctx = current()
        if built and kept and UI and ctx then
            putBack(ctx, kept)
        end
        if UI and UI.ScreenGui then
            UI.ScreenGui.Enabled = true
        end
        if old then
            old:Destroy()
        end
        if not built then
            error(problem, 0)
        end
    end)
end

return PanelPersistence
