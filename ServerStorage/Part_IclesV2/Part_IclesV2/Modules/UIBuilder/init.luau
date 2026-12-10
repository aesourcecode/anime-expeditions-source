--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    UIBuilder Module
    Builds the whole plugin UI and hands the theme modules and tables on to wiring.
      UIBuilder:Build(TypeRegistry) -> ui (every panel's refs), nil when teardown cancelled it
      hueTurn(), withTheme(doc, fn), buildAside(doc, build) / releaseAside: the Theme Editor's
      cleanup(): teardown
]]

-- task.wait between requires spreads the loads over frames, off the frame Part's mixins
-- load in.
local C = require(script.Constants)
task.wait()
local W = require(script.Widgets)
task.wait()
local Workspaces = require(script.Parent.Workspaces)
local TP = require(script.ToolPanels)
task.wait()
local BP = require(script.BuildProperties)
task.wait()
local IP = require(script.InventoryLayout)
task.wait()
local TD = require(script.ToolDecks)
task.wait()
local BuildPacer = require(script.BuildPacer)
local TypeScale = require(script.TypeScale)
local ThemeStore = require(script.ThemeStore)
local Skin = require(script.Skin)
local UISound = require(script.UISound)
local Log = require(script.Parent.Part.Log)

local T = C.T
local LAYOUT = C.LAYOUT

local UIBuilder = {}

local buildHUD = require(script.BuildHUD)

local buildSettings = require(script.BuildSettings)
local buildThemeEditor = require(script.BuildThemeEditor)

local buildToolbar = require(script.BuildToolbar)

-- Builds the whole UI a few milliseconds per frame (BuildPacer); nil when teardown
-- cancelled it. With buildHidden (set by PanelPersistence.restart, read once) the UI
-- stays hidden for the caller while the old one stays on screen as RETIRED_UI_NAME.
UIBuilder.RETIRED_UI_NAME = "PartIclesUIOld"
function UIBuilder:Build(TypeRegistry)
    local started = os.clock()
    local build = BuildPacer.begin()
    local ok, result = xpcall(self._buildAll, debug.traceback, self, TypeRegistry)
    BuildPacer.finish(build)
    if ok and not build.cancelled then
        Log.print(string.format("[Part-Icles] UI built in %.2f s over %d frames", os.clock() - started, build.frames))
        return result
    end
    if build.screenGui then
        build.screenGui:Destroy()
    end
    if build.cancelled then
        return nil
    end
    error(result, 0)
end

-- Wired in init.server.lua (RandomizerWiring needs ctx); its refs join `ui` with a
-- "Randomizer" prefix.
local function buildRandomizer(sg)
    local refs = require(script.RandomizerPanel).build(sg)
    return refs,
        {
            RandomizerPanel = refs.panel,
            RandomizerSectionList = refs.sectionList,
            RandomizerRollAllBtn = refs.rollAllBtn,
            RandomizerApplyBtn = refs.applyBtn,
            RandomizerCancelBtn = refs.cancelBtn,
            RandomizerHeaderCloseBtn = refs.headerCloseBtn
        }
end

-- Shortcuts/Bootstrap wires the Settings "Shortcuts" button and the header close to it.
local function buildShortcuts(sg)
    local refs = require(script.ShortcutPanel).build(sg)
    return refs,
        {
            ShortcutPanel = refs.panel,
            ShortcutsList = refs.scrollList,
            ShortcutsSearch = refs.searchBox,
            ShortcutsReset = refs.resetBtn,
            ShortcutsHeaderClose = refs.headerCloseBtn,
            ShortcutsLeaderLabel = refs.leaderLabel,
            ShortcutsLeaderSet = refs.leaderSetBtn,
            ShortcutsLeaderClear = refs.leaderClearBtn
        }
end

function UIBuilder:_buildAll(TypeRegistry)
    W.reset()
    -- Widgets read colours and metrics at build time.
    C.refresh()
    local hidden = UIBuilder.buildHidden == true
    UIBuilder.buildHidden = nil
    -- Also sweeps a UI a failed restart retired, unless it is on screen for this build.
    for _, old in pairs(game:GetService("CoreGui"):GetChildren()) do
        if
            old:IsA("ScreenGui")
            and (old.Name == "PartIclesUI" or (old.Name == UIBuilder.RETIRED_UI_NAME and not hidden))
        then
            old:Destroy()
        end
    end
    local sg = Instance.new("ScreenGui")
    sg.Name = "PartIclesUI"
    sg.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    sg.ResetOnSpawn = false
    sg.Enabled = false
    sg.Parent = game:GetService("CoreGui")
    UIBuilder._screenGui = sg
    -- The layout this UI is built for: UpdateTheme lays it out again when the theme's
    -- differs.
    UIBuilder._laidKey = C.layoutKey()
    BuildPacer.claim(sg)
    TypeScale.watch(sg)
    if W.setToastParent then
        W.setToastParent(sg)
    end
    -- The panel last pressed or opened draws on top (PanelStack): frames with a ZIndex
    -- under 20. Popups and modals built here keep theirs at 20 or above.
    W.watchPanelStack(sg)
    local uiScale = Instance.new("UIScale")
    uiScale.Scale = C.DEFAULT_UI_SCALE_PERCENT / 100 * C.BASE_UI_SCALE
    uiScale.Parent = sg

    local hudRefs = buildHUD(sg)
    W.makeTray(hudRefs.HUD)
    -- The workspace bar lives outside this ScreenGui; it repaints with every theme
    -- change.
    table.insert(W.getThemed().repaints, Workspaces.refreshTheme)
    local propRefs = BP.buildProperties(sg)
    local settingsRefs = buildSettings(sg)
    local toolbar = buildToolbar(sg)
    local counter, counterLabel = toolbar.counter, toolbar.counterLabel
    local optIndicator, optLabel = toolbar.optIndicator, toolbar.optLabel
    local toggleRefs = toolbar.toggles
    local toolBuilders = TP.builders()
    local qMenuRefs = toolBuilders.buildQMenu(sg)
    local deckRefs = TD.build(sg, TypeRegistry)
    local hueRefs = toolBuilders.buildHueChanger(sg)
    local emitCodeRefs = toolBuilders.buildEmitCode(sg)
    local renameRefs = require(script.RenamePanel).build(sg)
    local fixRefs = toolBuilders.buildFixBanner(sg)
    local themeRefs = buildThemeEditor(sg)
    local dotsMenuRefs = W.buildDotsMenu(sg)
    local inventoryRefs = IP.build(sg)
    local randomizerRefs, randomizerUI = buildRandomizer(sg)
    local shortcutRefs, shortcutUI = buildShortcuts(sg)

    -- A panel's default size: the one its builder lays for the layout, or the one it was
    -- made at.
    local function defaultSize(panel)
        return W.laidValue(panel, "Size") or panel.Size
    end

    -- Default positions from the default sizes: [Re:][PropertyTools][Properties] left to
    -- right, Hue and Emit Code bottom-left.
    local function defaultPositions()
        local dockGap = 6
        local toolsWidth = defaultSize(deckRefs.PropertyToolsDeck).X.Offset
        local reWidth = defaultSize(deckRefs.ReDeck).X.Offset
        local col1 = -(LAYOUT.PropsX + dockGap + toolsWidth)
        local col2 = -(LAYOUT.PropsX + dockGap + toolsWidth + dockGap + reWidth)
        local hueSize = defaultSize(hueRefs.HuePanel)
        local emitCodeSize = defaultSize(emitCodeRefs.EmitCodePanel)
        local randomizerSize = defaultSize(randomizerRefs.panel)
        local shortcutSize = defaultSize(shortcutRefs.panel)
        local bottomGap = 40
        return {
            [deckRefs.PropertyToolsDeck] = UDim2.new(1, col1, 0, LAYOUT.PropsY),
            [deckRefs.ReDeck] = UDim2.new(1, col2, 0, LAYOUT.PropsY),
            [hueRefs.HuePanel] = UDim2.new(0, 12, 1, -(hueSize.Y.Offset + bottomGap)),
            [emitCodeRefs.EmitCodePanel] = UDim2.new(
                0,
                12 + hueSize.X.Offset + 8,
                1,
                -(emitCodeSize.Y.Offset + bottomGap)
            ),
            -- Centred modals: makeToolPanel sets no Position, so without an entry they
            -- pin to the top-left.
            [randomizerRefs.panel] = UDim2.new(0.5, -randomizerSize.X.Offset / 2, 0.5, -randomizerSize.Y.Offset / 2),
            [shortcutRefs.panel] = UDim2.new(0.5, -shortcutSize.X.Offset / 2, 0.5, -shortcutSize.Y.Offset / 2)
        }
    end

    -- The panels Reset Layout gives their default size again.
    local resizedPanels = { inventoryRefs.InventoryPanel }
    for panel in pairs(defaultPositions()) do
        table.insert(resizedPanels, panel)
        W.lay(panel, "Position", function()
            return defaultPositions()[panel]
        end)
    end
    -- From here Properties and the Inventory give way to a panel opened or moved over
    -- them (PanelPush).
    W.watchPanelPush(sg)

    W.registerPanel(hudRefs.HUD)
    W.registerPanel(propRefs.PropsPanel)
    W.registerPanel(settingsRefs.SettingsPanel)
    W.registerPanel(qMenuRefs.QMenu)
    W.registerPanel(deckRefs.ReDeck)
    W.registerPanel(deckRefs.PropertyToolsDeck)
    W.registerPanel(hueRefs.HuePanel)
    -- Selection tools fold into the HUD tray while nothing is selected (SelectionHandler
    -- calls autoTidy).
    W.registerTidyPanel(deckRefs.ReDeck)
    W.registerTidyPanel(deckRefs.PropertyToolsDeck)
    W.registerTidyPanel(hueRefs.HuePanel)
    W.registerPanel(inventoryRefs.InventoryPanel)
    -- Outside Classic the details are a bar inside the inventory panel, not a panel of
    -- their own.
    if inventoryRefs.InvDetail and inventoryRefs.InvDetail.Parent == sg then
        W.registerPanel(inventoryRefs.InvDetail)
    end

    local function resetLayout()
        -- Positions are set outright below: a pushed panel goes back to its own place
        -- first (PanelPush).
        W.releasePushes()
        for panel, pos in pairs(defaultPositions()) do
            panel.Position = pos
        end
        for _, panel in ipairs(resizedPanels) do
            panel.Size = defaultSize(panel)
        end
        hudRefs.HUD.Position = UDim2.new(0, LAYOUT.HudX, 0, LAYOUT.HudY)
        propRefs.PropsPanel.Position = UDim2.new(1, -LAYOUT.PropsX, 0, LAYOUT.PropsY)
        qMenuRefs.QMenu.Position = W.laidValue(qMenuRefs.QMenu, "Position") or qMenuRefs.QMenu.Position
        inventoryRefs.InventoryPanel.Position = inventoryRefs.InvHome or UDim2.new(0.5, -240, 0.2, 0)
        if inventoryRefs.InvDetail then
            inventoryRefs.InvDetail.Visible = false
        end
        if inventoryRefs.InvImportDialog then
            inventoryRefs.InvImportDialog.Visible = false
        end
        if inventoryRefs.InvAddDialog then
            inventoryRefs.InvAddDialog.Visible = false
        end
    end

    -- QOLWiring wires the HUD and Properties close buttons (it has ctx).
    local function dimToggle(btn, panel)
        btn.Activated:Connect(function()
            panel.Visible = not panel.Visible
        end)
    end
    -- A panel's toggle is lit exactly while the panel is visible, however it was shown or
    -- hidden.
    local function followPanel(btn, panel)
        toggleRefs.set(btn, panel.Visible)
        panel:GetPropertyChangedSignal("Visible"):Connect(function()
            toggleRefs.set(btn, panel.Visible)
        end)
    end
    followPanel(toggleRefs.counterToggle, counter)
    followPanel(toggleRefs.qolToggle, qMenuRefs.QMenu)
    followPanel(toggleRefs.settingsToggle, settingsRefs.SettingsPanel)
    followPanel(toggleRefs.inventoryToggle, inventoryRefs.InventoryPanel)
    settingsRefs.SettingsClose.Activated:Connect(function()
        settingsRefs.SettingsPanel.Visible = false
    end)
    dimToggle(toggleRefs.counterToggle, counter)
    dimToggle(toggleRefs.qolToggle, qMenuRefs.QMenu)

    -- QMenu buttons and shortcut Actions share these (deck tabs, deferred resolveOverlap,
    -- Settings colour); returned in `ui`.
    local function _toggleSolo(panel)
        panel.Visible = not panel.Visible
        if panel.Visible then
            task.defer(function()
                W.resolveOverlap(panel)
            end)
        end
    end
    local toolToggles = {
        toggleResize = function()
            deckRefs.ReDeckApi.toggle("Size")
        end,
        toggleRetime = function()
            deckRefs.ReDeckApi.toggle("Time")
        end,
        toggleReDeck = function()
            deckRefs.ReDeckApi.toggle()
        end,
        toggleClipboard = function()
            deckRefs.PropertyToolsDeckApi.toggle("Clipboard")
        end,
        toggleShifter = function()
            deckRefs.PropertyToolsDeckApi.toggle("Shifter")
        end,
        togglePropertyTools = function()
            deckRefs.PropertyToolsDeckApi.toggle()
        end,
        toggleHue = function()
            _toggleSolo(hueRefs.HuePanel)
        end,
        toggleEmitCode = function()
            _toggleSolo(emitCodeRefs.EmitCodePanel)
        end,
        toggleSettings = function()
            settingsRefs.SettingsPanel.Visible = not settingsRefs.SettingsPanel.Visible
        end
    }
    qMenuRefs.ReSizeTime.Activated:Connect(toolToggles.toggleReDeck)
    qMenuRefs.Hue.Activated:Connect(toolToggles.toggleHue)
    qMenuRefs.PropertyTools.Activated:Connect(toolToggles.togglePropertyTools)
    qMenuRefs.EmitCode.Activated:Connect(toolToggles.toggleEmitCode)
    toggleRefs.settingsToggle.Activated:Connect(toolToggles.toggleSettings)
    settingsRefs.ResetLayout = resetLayout

    if settingsRefs.EditThemeButton then
        settingsRefs.EditThemeButton.Activated:Connect(function()
            themeRefs.ThemeEditor.Visible = true
        end)
    end

    local ui = {}
    for _, tbl in ipairs({
        hudRefs,
        propRefs,
        settingsRefs,
        qMenuRefs,
        deckRefs,
        hueRefs,
        emitCodeRefs,
        renameRefs,
        fixRefs,
        themeRefs,
        dotsMenuRefs,
        inventoryRefs,
        randomizerUI,
        shortcutUI
    }) do
        for k, v in pairs(tbl) do
            ui[k] = v
        end
    end
    -- The theme's surfaces: drawn now, before it shows (over frames at start-up), and on
    -- widgets that later builds add (Skin); its sounds.
    Skin.apply(W.getThemed())
    -- Shown once built, so no half-built UI flashes; a hidden build is shown by its
    -- caller once wired.
    sg.Enabled = not hidden
    ui.ScreenGui = sg
    ui.UIScale = uiScale
    ui.Counter = counter
    ui.CounterLabel = counterLabel
    ui.OptIndicator = optIndicator
    ui.OptLabel = optLabel
    ui.Toggles = toggleRefs
    for k, v in pairs(toolToggles) do
        ui[k] = v
    end
    ui.autoTidy = W.autoTidy
    Skin.watch(sg, W.getThemed())
    UISound.watch(sg, W.getThemed())
    return ui
end

require(script.ThemeApply)(UIBuilder, W)

UIBuilder.Theme = T
UIBuilder.ThemeStore = ThemeStore
UIBuilder.ThemeModes = require(script.ThemeModes)
UIBuilder.ThemeSchema = require(script.ThemeSchema)
UIBuilder.ThemeCode = require(script.ThemeCode)
UIBuilder.ThemeEditorCatalogue = require(script.ThemeEditor.Catalogue)
UIBuilder.ThemeEditorRows = require(script.ThemeEditor.Rows)
UIBuilder.ThemeEditorPick = require(script.ThemeEditor.Pick)
UIBuilder.MODE = C.MODE
UIBuilder.LAYOUT = C.LAYOUT
UIBuilder.DEFAULT_UI_SCALE_PERCENT = C.DEFAULT_UI_SCALE_PERCENT
UIBuilder.BASE_UI_SCALE = C.BASE_UI_SCALE
UIBuilder.color3ToHex = C.color3ToHex
UIBuilder.hexToColor3 = C.hexToColor3
-- The theme's accent as made and its hue turn in degrees (nil without one): the Theme
-- Editor's Hue row.
function UIBuilder.hueTurn()
    return C.HueBase, C.HueTurn
end

-- Runs fn with Constants worked out from `doc`'s theme, then puts the UI's back; returns
-- fn's result. The Theme Editor reads a draft through it.
function UIBuilder.withTheme(doc, fn)
    local held = ThemeStore.hold()
    ThemeStore.apply(ThemeStore.fromDocument(doc))
    local ok, result = pcall(fn)
    ThemeStore.putBack(held)
    if not ok then
        error(result, 0)
    end
    return result
end

-- build() drawn in `doc`'s theme apart from the UI: the Theme Editor's Preview. Returns
-- build()'s result and the aside, let go by UIBuilder.releaseAside.
function UIBuilder.buildAside(doc, build)
    local result, aside
    UIBuilder.withTheme(doc, function()
        result, aside = W.buildAside(build)
        Skin.applyAside(aside.themed)
    end)
    return result, aside
end
UIBuilder.releaseAside = W.releaseAside
-- The Theme Editor's Preview's ScreenGui (ThemeWiring).
UIBuilder.PREVIEW_UI_NAME = "PartIclesThemePreview"
UIBuilder.paintSegment = W.paintSegment
UIBuilder.ThemeEditorShowcase = require(script.ThemeEditor.Showcase)
UIBuilder.FONT_OPTIONS = C.FONT_OPTIONS
UIBuilder.THEME_PRESETS = C.THEME_PRESETS
UIBuilder.DEFAULT_PRESET = C.DEFAULT_PRESET
UIBuilder.DEFAULT_THEME_CODE = C.DEFAULT_THEME_CODE
UIBuilder.presetNamed = C.presetNamed
UIBuilder.presetMatching = C.presetMatching
UIBuilder.hideDropdownExpansion = W.hideDropdownExpansion
-- InventoryWiring asks this before a tile reacts to the cursor (WidgetPointer).
UIBuilder.pointerBlocked = W.pointerBlocked
UIBuilder.getThemed = W.getThemed
-- Teardown: stops a build in progress, disconnects UIS connections, removes the Theme
-- Editor's Preview.
function UIBuilder.cleanup()
    BuildPacer.cancelAll()
    W.reset()
    local preview = game:GetService("CoreGui"):FindFirstChild(UIBuilder.PREVIEW_UI_NAME)
    if preview then
        preview:Destroy()
    end
end
return UIBuilder
