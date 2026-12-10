--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

-- Editor only: never runs in a running game (Play or a live server). Release builds put
-- the same line above the packed code (server/release.js); keep both alike.
if game:GetService("RunService"):IsRunning() then
    return
end

local PLUGIN_VERSION = 50.01
local pluginn = plugin
local toolbar = pluginn:CreateToolbar("Qwinkle's Part-Icles 2")
local button = toolbar:CreateButton("Toggle", "Click To Toggle On/Off", "rbxassetid://107486394742557")
local selection = game:GetService("Selection")
local ChangeHistoryService = game:GetService("ChangeHistoryService")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local HttpService = game:GetService("HttpService")

-- A yield after each require spreads the load over frames: all at once freezes Studio
-- long enough to show Not Responding.
local TypeRegistry = require(script.Modules.Part.TypeRegistry)
task.wait()
local TexturePin = require(script.Modules.Part.TexturePin)
task.wait()
local UIBuilder = require(script.Modules.UIBuilder)
task.wait()
local GraphEditor = require(script.Modules.GraphEditor)
task.wait()
local ColorGradientEditor = require(script.Modules.ColorGradientEditor)
task.wait()
local ColorPicker = require(script.Modules.ColorPicker)
task.wait()
local Migrate = require(script.Modules.Migrate)
task.wait()
local QOL = require(script.Modules.QOL)
task.wait()
local OptCalc = require(script.Modules.OptCalc)
task.wait()
local ConnectionManager = require(script.ConnectionManager)
task.wait()
local Utility = require(script.Utility)
task.wait()
local initSelection = require(script.Selection)
task.wait()
local initPopulate = require(script.Populate)
task.wait()
local initPopulateBlender = require(script.PopulateBlender)
task.wait()
local initPopulateDecals = require(script.PopulateDecals)
task.wait()
local initPopulateMeshFrames = require(script.PopulateMeshFrames)
task.wait()
local initConnectors = require(script.Connectors)
task.wait()
local initPropertyInputs = require(script.PropertyInputs)
task.wait()
local EventsConnectors = require(script.EventsConnectors)
task.wait()
local initThemeWiring = require(script.ThemeWiring)
task.wait()
local initQOLWiring = require(script.QOLWiring)
task.wait()
local initSelectionHandler = require(script.SelectionHandler)
task.wait()
local initInventoryWiring = require(script.InventoryWiring)
task.wait()
local InventoryData = require(script.Modules.InventoryData)
task.wait()
local LocalInventoryData = require(script.Modules.LocalInventoryData)
task.wait()
local Auth = require(script.Modules.Auth)
task.wait()
local initMotionPreview = require(script.Modules.MotionPreview)
task.wait()
local initEmitDispatch = require(script.EmitDispatch)
task.wait()
local Actions = require(script.Modules.Actions)
task.wait()
local ForgeConverter = require(script.Modules.ForgeConverter)
task.wait()
local Randomizer = require(script.Modules.Randomizer)
task.wait()
local Shortcuts = require(script.Modules.Shortcuts)
task.wait()
local PropertyCatalog = require(script.Modules.PropertyCatalog)
task.wait()
local ToolPanels = require(script.Modules.UIBuilder.ToolPanels)
task.wait()
local Widgets = require(script.Modules.UIBuilder.Widgets)
task.wait()
-- Last, as the heaviest.
local Part = require(script.Modules.Part)
task.wait()

-- Studio plays a plugin's Sounds in edit mode only under a DockWidgetPluginGui; Sound
-- emitters play here (VisualHost).
local audioWidget = pluginn:CreateDockWidgetPluginGui(
    "PartIclesAudio",
    DockWidgetPluginGuiInfo.new(Enum.InitialDockState.Float, false, true, 1, 1, 1, 1)
)
audioWidget.Title = "Part-Icles Audio"
require(script.Modules.Part.VisualHost).setEditAudioHost(audioWidget)

local active = false

local Lockout = require(script.Modules.Lockout)({ Auth = Auth, plugin = pluginn })
task.wait()

local _enabledConnections, _rtSyncConnections, _ptConnections = nil, nil, nil -- the last: PreloadTexture listeners per item

-- connectPartEnabled also wires PreloadTexture for raw PEs and Trails.
local _loopHelpers = require(script.EnabledLoop)(TypeRegistry, Part, ChangeHistoryService, selection)
task.wait()
local function connectPartEnabled(v)
    _loopHelpers.connectPartEnabled(v, _enabledConnections, _ptConnections)
    if v:IsA("ParticleEmitter") or v:IsA("Trail") then
        _loopHelpers.connectPreloadTexture(v, _ptConnections)
    end
end
local function connectRenderTemplateSync(v)
    _loopHelpers.connectRenderTemplateSync(v, _rtSyncConnections)
end
local function insertScript()
    _loopHelpers.insertScript(script.Modules.Part)
end

local UI, Connections, EnabledConnections, RTSyncConnections
local _graphEditor, _colorPicker, _colorGradientEditor, _ctx = nil, nil, nil, nil
local setup, teardown -- forward declarations: showLockout calls setup(); ctx.restartUI calls both
-- A GitHub copy that sees the store copy run here steps aside for the session
-- (Modules/SettingsHandoff).
local stepAside
local _steppedAside = false
-- A setup ran this session; the latest one has ended (teardown clears it).
local _setupBegun, _setupDone = false, false
-- What a handoff that came before the first build brought, for a toast once it is built.
local _handoffMessage = nil

local StoreChannel = require(script.Modules.StoreChannel)
task.wait()
local SettingsHandoff = require(script.Modules.SettingsHandoff)
task.wait()
local PanelPersistence = require(script.Modules.PanelPersistence)
task.wait()

local _usage = require(script.Usage)({
    Auth = Auth,
    getActive = function()
        return active
    end
})
task.wait()

local showLockout = Lockout.showLockout

-- A GitHub copy builds nothing while a store copy runs here: both name their UI
-- PartIclesUI and a build replaces another of that name.
local function storeCopyHere()
    return StoreChannel.NAME ~= "store" and SettingsHandoff.storeCopyRuns()
end

setup = function()
    _setupBegun = true
    _setupDone = false
    Auth.init(pluginn)
    -- Console gate hydrated before the first Output line; SettingsToggles keeps it in
    -- sync afterwards.
    Part.Log.enabled = pluginn:GetSetting("ConsoleOutput") ~= false
    local authResult = Auth.check()
    Auth.announce(authResult, PLUGIN_VERSION)
    if storeCopyHere() then
        stepAside()
        return
    end
    -- Part-Icles is free to use: only a blocked account is locked out (Auth.licenceOf).
    if Auth.licenceOf(authResult) == "blocked" then
        -- Closing the lockout unpresses the toolbar button.
        showLockout(authResult, function()
            setup()
        end, function()
            active = false
            pcall(function()
                button:SetActive(false)
            end)
        end)
        return
    end

    -- Auth is checked only at a session's start, a toggle on and a re-verify.

    -- Started once; keeps running while this UI is off.
    require(script.Modules.Workspaces).start(pluginn)

    for _, child in game.ServerStorage:GetChildren() do
        if child.Name:match("^Part_IclesV2_OLD_v") then
            child:Destroy()
        end
    end
    -- Inserted only when missing, so a restored session keeps user scripts' require
    -- caches; the toolbar toggle replaces it.
    do
        local RS = game:GetService("ReplicatedStorage")
        if not RS:FindFirstChild("Part_Icles") then
            local m = script.Modules.Part:Clone()
            m.Name = "Part_Icles"
            m.Parent = RS
        end
    end
    -- A banner left in CoreGui by an earlier session in this Studio, then this copy's
    -- own.
    StoreChannel.clear()
    StoreChannel.notify(pluginn)

    _usage.start()

    -- Emitted particles left by a session that ended uncleanly, in Lighting (screen
    -- effects) and CoreGui's PartIclesScreenHost (ImageLabels) too.
    for _, _folderName in ipairs({ "EmittedPartsUsingPart_icle", "Part_IclesPooled" }) do
        local _camera = workspace.CurrentCamera
        local _leftover = (_camera and _camera:FindFirstChild(_folderName))
            or workspace.Terrain:FindFirstChild(_folderName)
        if _leftover then
            _leftover:Destroy()
        end
    end
    for _, root in ipairs({ workspace, game:GetService("Lighting") }) do
        for _, desc in root:GetDescendants() do
            if desc:GetAttribute("_PartIcleEmit") then
                pcall(desc.Destroy, desc)
            end
        end
    end
    local _coreGui = game:GetService("CoreGui")
    for _, child in _coreGui:GetChildren() do
        if child.Name == "PartIclesScreenHost" then
            pcall(child.Destroy, child)
        end
    end
    -- Viewport helper folders and texture pin guis of a session that ended without
    -- teardown.
    require(script.Modules.Leftovers).sweep(workspace.CurrentCamera, _coreGui)

    -- Emit Code snippets and Insert Module never run an older runtime. EventsSchema is a
    -- child of Part_Icles, so one Clone takes both.
    for _, root in ipairs({ game:GetService("ReplicatedStorage"), workspace }) do
        Utility.replaceRuntimeModule(script.Modules.Part, root, false)
    end
    Connections, EnabledConnections, RTSyncConnections =
        ConnectionManager.new(), ConnectionManager.new(), ConnectionManager.new()
    local PTConnections = ConnectionManager.new()
    _enabledConnections, _rtSyncConnections, _ptConnections = EnabledConnections, RTSyncConnections, PTConnections
    Widgets.loadSectionState(pluginn)
    UIBuilder.ThemeStore.moveToDefaults(pluginn) -- once: the stock look moves to the default look
    UIBuilder.ThemeStore.loadForBuild(pluginn) -- the Theme Editor's draft while one is open, else the saved theme
    if storeCopyHere() then
        stepAside()
        return
    end
    -- A rebuild in place shows the selection itself (PanelPersistence.restart); Build
    -- clears the flag.
    local rebuilding = UIBuilder.buildHidden == true
    UI = UIBuilder:Build(TypeRegistry)
    -- nil when the plugin was switched off while the UI was still being built.
    if not UI then
        return
    end
    if storeCopyHere() then
        stepAside()
        return
    end
    Part:Activate()

    -- Resumes Animate loops, yielding per item so Studio never shows Not Responding.
    task.spawn(function()
        local resumeServices = {
            workspace,
            game:GetService("Lighting"),
            game:GetService("StarterGui"),
            game:GetService("StarterPack"),
            game:GetService("ReplicatedFirst"),
            game:GetService("ReplicatedStorage"),
            game:GetService("ServerStorage")
        }
        for _, service in ipairs(resumeServices) do
            for _, obj in ipairs(service:GetDescendants()) do
                if
                    obj:GetAttribute("Transformed")
                    and obj:GetAttribute("EmissionMode") == "Animate"
                    and obj:GetAttribute("AnimateLoop")
                then
                    local linkObj = obj:FindFirstChild("Link")
                    local linkValue = linkObj and linkObj:IsA("ObjectValue") and linkObj.Value or nil
                    pcall(function()
                        Part:EnableEmit(obj, linkValue)
                    end)
                    task.wait()
                end
            end
        end
    end)

    local graphEditor = GraphEditor.new(UI.ScreenGui, UIBuilder.Theme, pluginn)
    _graphEditor = graphEditor
    local graphClipboard = nil
    graphEditor:SetClipboardCallbacks(function(clipData)
        graphClipboard = clipData
    end, function()
        return graphClipboard
    end)
    local colorPicker = ColorPicker.new(UI.ScreenGui, UIBuilder.Theme, pluginn)
    _colorPicker = colorPicker
    local colorGradientEditor = ColorGradientEditor.new(UI.ScreenGui, UIBuilder.Theme, colorPicker, pluginn)
    _colorGradientEditor = colorGradientEditor
    -- Open panels, their places and sizes, and the active deck tabs survive restarts.
    require(script.Modules.PanelPersistence).attach(UI, pluginn, { graphEditor, colorPicker, colorGradientEditor })
    local configPanel = require(script.Modules.UIBuilder.ConfigPanel)({
        W = require(script.Modules.UIBuilder.Widgets),
        T = UIBuilder.Theme,
        screenGui = UI.ScreenGui,
        -- So teardown disconnects a picker left open.
        Connections = Connections
    })

    -- Add Exclude reuses configPanel.openInstancePicker, so teardown closes it too.
    local hitFilterPanel = require(script.Modules.UIBuilder.HitFilterPanel)({
        W = require(script.Modules.UIBuilder.Widgets),
        T = UIBuilder.Theme,
        screenGui = UI.ScreenGui,
        ConfigPanel = configPanel,
        EventsSchema = require(script.Modules.Part.EventsSchema),
        HitFilter = require(script.Modules.Part.HitFilter),
        ChangeHistoryService = ChangeHistoryService
    })

    local ctx = {
        plugin = pluginn,
        Selection = selection,
        ChangeHistoryService = ChangeHistoryService,
        HttpService = HttpService,
        UserInputService = UserInputService,
        Connections = Connections,
        EnabledConnections = EnabledConnections,
        RTSyncConnections = RTSyncConnections,
        Part = Part,
        UIBuilder = UIBuilder,
        TypeRegistry = TypeRegistry,
        Migrate = Migrate,
        QOL = QOL,
        InventoryData = InventoryData,
        LocalInventoryData = LocalInventoryData,
        graphEditor = graphEditor,
        colorPicker = colorPicker,
        colorGradientEditor = colorGradientEditor,
        configPanel = configPanel,
        HitFilterPanel = hitFilterPanel,
        UI = UI,
        util = Utility,
        -- Selection buckets, shared by reference.
        selectedParts = {},
        selectedBeams = {},
        selectedBeamNatives = {},
        selectedTrails = {},
        selectedPointLights = {},
        selectedHighlights = {},
        selectedTrailEmitters = {},
        selectedAttachments = {},
        selectedModels = {},
        selectedBlurs = {},
        selectedBlooms = {},
        selectedColorCorrections = {},
        selectedAtmospheres = {},
        selectedImageLabels = {},
        selectedLightnings = {},
        selectedCameraShakes = {},
        selectedRocks = {},
        selectedContainers = {},
        selectedMattes = {},
        selectedForces = {},
        selectedReactors = {},
        selectedRopes = {},
        selectedDistortions = {},
        selectedPEs = {},
        selectedSounds = {},
        currentParts = {},
        currentTransformed = {},
        currentValidParents = {},
        active = true,
        hudToggleEnabled = true,
        propsToggleEnabled = true,
        copiedData = nil,
        inventoryToggleEnabled = true,
        AutoEmitActive = false,
        AutoEmitDelay = tonumber(pluginn:GetSetting("AutoEmitDelay")) or 1,
        AutoEmitMode = pluginn:GetSetting("AutoEmitMode") == "Every" and "Every" or "After",
        _refreshSnapshots = nil,
        _showDotsMenu = nil,
        connectPartEnabled = connectPartEnabled,
        connectRenderTemplateSync = connectRenderTemplateSync,
        -- A theme mode or text size change rebuilds the UI and opens again what was open.
        restartUI = function()
            require(script.Modules.PanelPersistence).restart(teardown, setup, function()
                return UI, _ctx
            end)
        end
    }

    _ctx = ctx

    local sel = initSelection(ctx)
    ctx.sel = sel
    local populate = initPopulate(ctx)
    initPopulateBlender(ctx, populate)
    ctx.populate = populate
    local connectors = initConnectors(ctx)
    initPopulateDecals(ctx, populate, connectors)
    initPopulateMeshFrames(ctx, populate, connectors)

    -- Runs the per-type, PE and Screen wirings too.
    initPropertyInputs(ctx, connectors)
    -- One call per type; EventsConnectors puts the type in each connection key.
    EventsConnectors.wire(ctx, "Part", function()
        return ctx.selectedParts
    end)
    EventsConnectors.wire(ctx, "Beam", function()
        return ctx.selectedBeams
    end)
    EventsConnectors.wire(ctx, "PointLight", function()
        return ctx.selectedPointLights
    end)
    EventsConnectors.wire(ctx, "Highlight", function()
        return ctx.selectedHighlights
    end)
    EventsConnectors.wire(ctx, "TrailEmitter", function()
        return ctx.selectedTrailEmitters
    end)
    EventsConnectors.wire(ctx, "Attachment", function()
        return ctx.selectedAttachments
    end)
    EventsConnectors.wire(ctx, "Model", function()
        return ctx.selectedModels
    end)
    EventsConnectors.wire(ctx, "Blur", function()
        return ctx.selectedBlurs
    end)
    EventsConnectors.wire(ctx, "Bloom", function()
        return ctx.selectedBlooms
    end)
    EventsConnectors.wire(ctx, "ColorCorrection", function()
        return ctx.selectedColorCorrections
    end)
    EventsConnectors.wire(ctx, "Atmosphere", function()
        return ctx.selectedAtmospheres
    end)
    EventsConnectors.wire(ctx, "ImageLabel", function()
        return ctx.selectedImageLabels
    end)
    EventsConnectors.wire(ctx, "Lightning", function()
        return ctx.selectedLightnings
    end)
    EventsConnectors.wire(ctx, "CameraShake", function()
        return ctx.selectedCameraShakes
    end)
    EventsConnectors.wire(ctx, "Sound", function()
        return ctx.selectedSounds
    end)
    EventsConnectors.wire(ctx, "Rocks", function()
        return ctx.selectedRocks
    end)
    EventsConnectors.wire(ctx, "Rope", function()
        return ctx.selectedRopes
    end)
    EventsConnectors.wire(ctx, "Distortion", function()
        return ctx.selectedDistortions
    end)
    initThemeWiring(ctx)
    ctx.MotionPreview = initMotionPreview(ctx)
    ctx.ForceGizmo = require(script.Modules.ForceGizmo)(ctx)
    local qolResult = initQOLWiring(ctx)
    local takeSnapshots = qolResult.takeSnapshots
    local updateFixBanner = qolResult.updateFixBanner
    InventoryData.init(pluginn)
    LocalInventoryData.init(pluginn)
    initInventoryWiring(ctx)

    local lastParticleCount = -1
    Connections["Counter"] = RunService.Heartbeat:Connect(function()
        if UI and UI.CounterLabel and UI.Counter and UI.Counter.Visible then
            local count = #Part.ActiveEmits
            if count ~= lastParticleCount then
                lastParticleCount = count
                UI.CounterLabel.Text = count .. " particles"
            end
        end
    end)
    local function refreshOpt()
        if not (UI.OptLabel and UI.OptIndicator and UI.OptIndicator.Visible) then
            return
        end
        local s =
            OptCalc.computeScore(ctx.currentTransformed, ctx.selectedPEs, ctx.selectedTrails, ctx.selectedBeamNatives)
        UI.OptLabel.Text = s < 0 and "Optimization: --" or ("Optimization: " .. s .. "%")
        UI.OptLabel.TextColor3 = s < 0 and UIBuilder.Theme.MutedGold or OptCalc.getColor(s)
    end
    -- Attribute listeners (SelectionHandler) refresh the score while values are edited.
    ctx._refreshOpt = refreshOpt
    if UI.OptToggle then
        Connections["OptToggle"] = UI.OptToggle:GetAttributeChangedSignal("IsOn"):Connect(function()
            local isOn = UI.OptToggle:GetAttribute("IsOn")
            UI.OptIndicator.Visible = isOn
            if isOn then
                refreshOpt()
            end
        end)
    end

    -- A click on a panel can empty Studio's selection; the last one is put back.
    local lastValidSelection = {}
    local uiClickTime = 0
    local function guardUIClick(frame)
        if not frame then
            return
        end
        frame.InputBegan:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 then
                uiClickTime = os.clock()
            end
        end)
    end
    guardUIClick(UI.HUDPanel)
    guardUIClick(UI.PropsPanel)
    guardUIClick(UI.PropsScroll)
    guardUIClick(UI.SettingsPanel)
    guardUIClick(UI.PropsTabsHost)
    if UI.Toggles and UI.Toggles.bar then
        guardUIClick(UI.Toggles.bar)
    end

    local setToggleState = Utility.setToggleState
    local handleSelection = initSelectionHandler(ctx, {
        sel = sel,
        populate = populate,
        takeSnapshots = takeSnapshots,
        refreshSnapshots = qolResult.refreshSnapshots,
        updateFixBanner = updateFixBanner,
        refreshClipShifterFilter = qolResult.refreshClipShifterFilter
    })
    -- Actions call it to fill the panels again after changing what they show.
    ctx.SelectionHandler = handleSelection
    ctx.Actions = Actions

    -- Every close of the Randomizer goes through cancel(), which restores its preview
    -- snapshot.
    Randomizer.Bootstrap.attach({
        ctx = ctx,
        UI = UI,
        Connections = Connections,
        Randomizer = Randomizer,
        PropertyCatalog = PropertyCatalog,
        QOL = QOL,
        TypeRegistry = TypeRegistry,
        ChangeHistoryService = ChangeHistoryService,
        ToolPanels = ToolPanels,
        Widgets = Widgets,
        Theme = UIBuilder.Theme
    })

    -- teardown stops Shortcuts.Runtime itself.
    Shortcuts.Bootstrap.attach({
        ctx = ctx,
        UI = UI,
        Connections = Connections,
        Shortcuts = Shortcuts,
        Widgets = Widgets,
        Theme = UIBuilder.Theme
    })
    -- Undo and redo: a Configuration Studio selected goes back to its item; with the same
    -- items still selected, the panels are filled again to show the reverted values. The
    -- randomizer preview, the config picker and the hit filter close here, the graph
    -- editor in the selection handler; the Color editor and a row's colour picker stay
    -- while the same items are listed.
    do
        local function onUndoRedo()
            task.defer(function()
                if ctx.RandomizerWiring and ctx.RandomizerWiring.cancel then
                    pcall(function()
                        ctx.RandomizerWiring.cancel()
                    end)
                end
                if configPanel and configPanel.closeActive then
                    pcall(function()
                        configPanel.closeActive()
                    end)
                end
                if ctx.HitFilterPanel and ctx.HitFilterPanel.close then
                    pcall(function()
                        ctx.HitFilterPanel.close()
                    end)
                end
                local s = selection:Get()
                local r = sel.redirectInternals(s)
                if r ~= s then
                    selection:Set(r) -- fires SelectionChanged, which fills the panels
                else
                    handleSelection(s)
                    refreshOpt()
                end
            end)
        end
        Connections["UndoR"] = ChangeHistoryService.OnUndo:Connect(onUndoRedo)
        Connections["RedoR"] = ChangeHistoryService.OnRedo:Connect(onUndoRedo)
    end
    Connections["Selection"] = selection.SelectionChanged:Connect(function()
        local selected = selection:Get()
        -- While a ConfigPanel picker is open, Studio's selection is the pick: the panels
        -- stay on the items the picker was opened for.
        if configPanel and configPanel.isOpen and configPanel.isOpen() then
            return
        end
        if #selected == 0 and (os.clock() - uiClickTime) < 0.1 and #lastValidSelection > 0 then
            task.defer(function()
                selection:Set(lastValidSelection)
            end)
            return
        end
        if #selected > 0 then
            lastValidSelection = selected
        end
        handleSelection(selected)
        refreshOpt()
    end)

    local function isPECoveredByParents(pe, parents)
        for _, vp in pairs(parents) do
            if pe:IsDescendantOf(vp) then
                return true
            end
        end
        return false
    end

    -- The Emit button, AutoEmit and the EmitNow shortcut all emit through this.
    local _doEmitOnce =
        initEmitDispatch({ Part = Part, Utility = Utility, isPECoveredByParents = isPECoveredByParents }).doEmitOnce
    ctx.doEmitOnce = _doEmitOnce

    require(script.ToolWiring)(ctx, UI, Connections, Actions, {
        insertScript = insertScript,
        ForgeConverter = ForgeConverter,
        Widgets = Widgets
    })

    -- Rename popup (key N): names the selection by a pattern.
    require(script.RenameTool).wire(ctx)

    require(script.Modules.EmitCode).wire(ctx, UI, Connections, {
        Part = Part,
        Utility = Utility,
        runtime = script.Modules.Part
    })

    -- Exposes ctx.UI.toggleAutoEmit for the shortcut.
    require(script.Modules.AutoEmitLoop)(ctx, UI, Connections, { doEmitOnce = _doEmitOnce, UIBuilder = UIBuilder })
    -- Its autosave loop ends when the ScreenGui is destroyed.
    require(script.Modules.InventoryAutosave)(ctx, {
        LocalInventoryData = LocalInventoryData,
        ChangeHistoryService = ChangeHistoryService
    })

    -- The toolbar and the shortcut share one body; exposes ctx.UI.toggleEnableAll.
    require(script.ToggleEnableWiring)(ctx, {
        UIBuilder = UIBuilder,
        TypeRegistry = TypeRegistry,
        Part = Part,
        setToggleState = setToggleState
    })

    guardUIClick(UI.ReDeck)
    guardUIClick(UI.PropertyToolsDeck)
    guardUIClick(UI.HuePanel)
    for _, solos in ipairs({ UI.ReDeckSolos or {}, UI.PropertyToolsDeckSolos or {} }) do
        for _, solo in pairs(solos) do
            guardUIClick(solo)
        end
    end
    if UI.ClipboardScroll then
        guardUIClick(UI.ClipboardScroll)
    end
    if UI.ShifterScroll then
        guardUIClick(UI.ShifterScroll)
    end
    guardUIClick(UI.QMenu)
    if UI.FixBanner then
        guardUIClick(UI.FixBanner)
    end
    if UI.ThemeEditor then
        guardUIClick(UI.ThemeEditor)
    end
    if UI.EmitCodePanel then
        guardUIClick(UI.EmitCodePanel)
    end
    -- A click here would empty the selection that Apply and Cancel act on.
    if UI.RandomizerPanel then
        guardUIClick(UI.RandomizerPanel)
    end
    if UI.RandomizerSectionList then
        guardUIClick(UI.RandomizerSectionList)
    end
    if UI.ShortcutPanel then
        guardUIClick(UI.ShortcutPanel)
    end
    if UI.ShortcutsList then
        guardUIClick(UI.ShortcutsList)
    end
    for _, ed in ipairs({ graphEditor, colorGradientEditor, colorPicker }) do
        if ed and ed:GetPanel() then
            guardUIClick(ed:GetPanel())
        end
    end

    -- Lighting holds Blur, Bloom, CC and Atmosphere; StarterGui, StarterPack and
    -- ReplicatedFirst hold ImageLabel sources.
    local svc = {
        workspace,
        game:GetService("ReplicatedStorage"),
        game:GetService("Lighting"),
        game:GetService("StarterGui"),
        game:GetService("StarterPack"),
        game:GetService("ReplicatedFirst")
    }
    for _, service in ipairs(svc) do
        for _, d in ipairs(service:GetDescendants()) do
            connectPartEnabled(d)
            connectRenderTemplateSync(d)
        end
        Connections["DA_" .. service.Name] = service.DescendantAdded:Connect(function(v)
            connectPartEnabled(v)
            connectRenderTemplateSync(v)
        end)
        Connections["DR_" .. service.Name] = service.DescendantRemoving:Connect(function(v)
            if EnabledConnections[v] then
                EnabledConnections[v]:Disconnect()
                EnabledConnections[v] = nil
            end
            if RTSyncConnections[v] then
                RTSyncConnections[v]:Disconnect()
                RTSyncConnections[v] = nil
            end
            if PTConnections[v] then
                PTConnections[v]:Disconnect()
                PTConnections[v] = nil
            end
            TexturePin.releaseOwner(v)
        end) -- shared pins stay while another owner holds them
    end
    if Auth.licenceOf(authResult) == "unregistered" then
        -- The mark in the 3D view, and once a session the window that asks for a licence.
        Auth.remind(UI.ScreenGui, pluginn)
    end
    if Auth.licenceOf(authResult) == "trial" and UI.HUD then
        local tb = Instance.new("TextLabel")
        tb.Name = "TrialBanner"
        tb.BackgroundTransparency = 1
        tb.Text = "Trial: " .. authResult.daysLeft .. " day" .. (authResult.daysLeft == 1 and "" or "s") .. " left"
        tb.TextColor3 = Color3.fromRGB(200, 160, 80)
        tb.Font = Enum.Font.FredokaOne
        tb.TextSize = 9
        tb.Size = UDim2.new(1, 0, 0, 14)
        tb.Position = UDim2.new(0, 0, 1, -14)
        tb.Parent = UI.HUD
    end
    -- Switched on with something selected: its panels show at once.
    if not rebuilding then
        handleSelection(selection:Get())
        refreshOpt()
    end
    if _handoffMessage then
        local message = _handoffMessage
        _handoffMessage = nil
        task.delay(1, function()
            Widgets.showToast(message, "info", 8)
        end)
    end
    _setupDone = true
end

-- Must not yield: it also runs from plugin.Unloading, where Studio stops a handler at its
-- first yield. What a stopped or skipped teardown leaves is cleared at the next setup
-- (its sweeps, Modules/Leftovers, Engine's ShowStrandedReactors).
function teardown()
    _setupDone = false
    Lockout.destroyLockout()
    _usage.stop()
    StoreChannel.clear()
    if _ctx then
        _ctx.AutoEmitActive = false
        if _ctx._inventoryCleanup then
            _ctx._inventoryCleanup()
        end
        if _ctx._inventoryUploadTeardown then
            pcall(_ctx._inventoryUploadTeardown)
        end
        if _ctx.MotionPreview then
            _ctx.MotionPreview.cleanup()
        end
        if _ctx.ForceGizmo then
            _ctx.ForceGizmo.cleanup()
        end
        -- stop() also clears its onChanged hook and key index, which disconnecting would
        -- not.
        if _ctx.ShortcutsRuntime and _ctx.ShortcutsRuntime.stop then
            pcall(function()
                _ctx.ShortcutsRuntime.stop()
            end)
        end
        if _ctx.ShortcutsWiring and _ctx.ShortcutsWiring.destroy then
            pcall(function()
                _ctx.ShortcutsWiring.destroy()
            end)
        end
        -- Studio keeps the bindings by actionId; the PluginActions are never destroyed.
        if _ctx.ShortcutsPluginActions and _ctx.ShortcutsPluginActions.stop then
            pcall(function()
                _ctx.ShortcutsPluginActions.stop()
            end)
        end
        -- Restores the snapshot of a preview left open.
        if _ctx.RandomizerWiring and _ctx.RandomizerWiring.cancel then
            pcall(function()
                _ctx.RandomizerWiring.cancel()
            end)
        end
        -- Its SelectionChanged listener goes before the ScreenGui does.
        if _ctx.configPanel and _ctx.configPanel.closeActive then
            pcall(function()
                _ctx.configPanel.closeActive()
            end)
        end
        if _ctx.HitFilterPanel and _ctx.HitFilterPanel.close then
            pcall(function()
                _ctx.HitFilterPanel.close()
            end)
        end
    end
    _ctx = nil
    for _, ed in ipairs({ _colorGradientEditor, _colorPicker, _graphEditor }) do
        if ed then
            ed:Destroy()
        end
    end
    _colorGradientEditor = nil
    _colorPicker = nil
    _graphEditor = nil
    if UI and UI.ScreenGui then
        UI.ScreenGui:Destroy()
    end
    UIBuilder.cleanup() -- global connections, which outlive the ScreenGui
    UI = nil
    Part:Deactivate()
    if Connections then
        Connections:disconnectAll()
    end
    if EnabledConnections then
        EnabledConnections:disconnectAll()
    end
    if RTSyncConnections then
        RTSyncConnections:disconnectAll()
    end
    if _ptConnections then
        _ptConnections:disconnectAll()
    end
    _enabledConnections, _rtSyncConnections, _ptConnections = nil, nil, nil
end

-- On by default: GetSetting is nil on first install.
local PLUGIN_ACTIVE_KEY = "PartIcles_PluginActive"
local function persistActive(state)
    pcall(function()
        pluginn:SetSetting(PLUGIN_ACTIVE_KEY, state)
    end)
end

local function farewell()
    StoreChannel.farewell(pluginn:GetSetting("LocalTrialStart"))
end

-- What this GitHub copy started stops (a teardown sweeps names both copies use, so only
-- after a setup ran), and the thank-you shows. Its toolbar button shows the thank-you
-- again.
stepAside = function()
    if active then
        active = false
        pcall(function()
            button:SetActive(false)
        end)
    end
    if _steppedAside then
        return
    end
    _steppedAside = true
    if _setupBegun then
        teardown()
    end
    require(script.Modules.Workspaces).stop()
    farewell()
end

button.Click:Connect(function()
    if _steppedAside then
        pcall(function()
            button:SetActive(false)
        end)
        farewell()
        return
    end
    -- UI parked on another workspace: the click brings it to this one rather than
    -- toggling off.
    if active and require(script.Modules.Workspaces).bringHere(UI and UI.ScreenGui) then
        return
    end
    active = not active
    persistActive(active)
    pcall(function()
        button:SetActive(active)
    end)
    if active then
        -- A toggle on replaces the runtime module, so user scripts get this version.
        Utility.replaceRuntimeModule(script.Modules.Part, game:GetService("ReplicatedStorage"), true)
        setup()
    else
        teardown()
    end
end)
-- Stepped aside, there is nothing of this copy's left, and a teardown would sweep the
-- store copy's.
pluginn.Unloading:Connect(function()
    if not _steppedAside then
        teardown()
    end
end)

-- Before the first build: every copy names its UI PartIclesUI and a build replaces
-- another of that name, so the store copy marks that it runs first and a GitHub copy that
-- sees the mark builds none.
local HANDOFF_BUILD_WAITS = 120
-- A GitHub copy already here answers at once: its settings then go into the first build.
local HANDOFF_ANSWER_SECONDS = 3
local function familyKeys()
    return PanelPersistence.settingKeys()
end
if StoreChannel.NAME == "store" then
    SettingsHandoff.ask(pluginn, {
        familyKeys = familyKeys,
        importInventory = function(json)
            -- Loaded here too: the answer can come before setup loads it, or with the
            -- plugin off.
            LocalInventoryData.init(pluginn)
            return LocalInventoryData.importJSON(json).imported
        end,
        arrived = function(summary)
            local message = string.format(
                "Brought over from your GitHub copy: %d Inventory items and %d settings.",
                summary.items,
                summary.settings
            )
            Part.Log.print("[Part-Icles] " .. message)
            if not _setupBegun then
                _handoffMessage = message
                return
            end
            -- Rebuilt so the theme and layout that came across show, once a setup still
            -- running ends.
            task.spawn(function()
                for _ = 1, HANDOFF_BUILD_WAITS do
                    if not active or _setupDone then
                        break
                    end
                    task.wait(0.5)
                end
                if active and _setupDone and _ctx and _ctx.restartUI then
                    _ctx.restartUI()
                    task.wait(1)
                    Widgets.showToast(message, "info", 8)
                end
            end)
        end
    })
    SettingsHandoff.awaitAnswer(HANDOFF_ANSWER_SECONDS)
else
    SettingsHandoff.answer(pluginn, {
        familyKeys = familyKeys,
        storeCopy = function()
            stepAside()
        end
    })
end
pluginn.Unloading:Connect(SettingsHandoff.stop)

do
    local saved = nil
    pcall(function()
        saved = pluginn:GetSetting(PLUGIN_ACTIVE_KEY)
    end)
    if storeCopyHere() then
        stepAside()
    end
    active = not _steppedAside and ((saved == nil) or (saved == true))
    pcall(function()
        button:SetActive(active)
    end)
    if active then
        setup()
    end
end
