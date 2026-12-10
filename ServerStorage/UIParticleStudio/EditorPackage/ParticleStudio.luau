-- Reusable Fusion editor. The UI Labs story passes its widget input and Plugin.
local Fusion = require(script.Parent.Editor.Dependencies).Fusion
const AppCore = require("./Editor/AppCore")
local W = require(script.Parent.Editor.Widgets)
local S = require(script.Parent.Editor.Schema)
local Model = require(script.Parent.Editor.PresetModel)
local Store = require(script.Parent.Editor.PresetStore)
local Inspector = require(script.Parent.Editor.Inspector)
local Editors = require(script.Parent.Editor.Editors)
local TextureInfo = require(script.Parent.Editor.TextureInfo)
local TextureLibrary = require(script.Parent.Editor.TextureLibrary)
local Preview = require(script.Parent.Editor.ParticlePreview)
local Transfer = require(script.Parent.Editor.Transfer)
local Project = require(script.Parent.Editor.ProjectConfigs)
local ConfigBrowser = require(script.Parent.Editor.ConfigBrowser)
local Presets = require(script.Parent.UIParticlePresets)
local Serialize = require(script.Parent.SerializeParticleConfig)
local LayerPanel = require(script.Parent.Editor.LayerPanel)
local PanelLayout = require(script.Parent.Editor.PanelLayout)
local StudioHistory = require(script.Parent.Editor.StudioHistory)
local PresetBrowser = require(script.Parent.Editor.PresetBrowser)
local Parse = require(script.Parent.Editor.DataParser)
local StudioStorage = require(script.Parent.Editor.StudioStorage)
local AssetSources = require(script.Parent.Editor.AssetSources)
const LayerShortcuts = require("./Editor/LayerShortcuts")
local C = W.Colors
local editorCommands = LayerShortcuts.Commands
type LayerCommandApp<Self, Storage, Renderer> = AppCore.LayerCommandApp<Self, Storage, Renderer>
type PropertyCommandApp<Self, Storage, Entry> = AppCore.PropertyCommandApp<Self, Storage, Entry>

export type Properties = {
    Parent: Instance,
    Input: any?,
    MouseMoved: any?,
    FocusLost: any?,
    FocusGained: any?,
    Plugin: Plugin?,
    StoreKey: string?,
    InitialConfig: { [string]: any }?,
    RestoreSession: boolean? -- Default true; InitialConfig explicitly starts a new draft.
}

return function(outerScope: W.Scope, props: Properties): Frame
    StudioStorage.Initialize()
    local scope, revision = AppCore.deriveScope(outerScope)
    local app: any = {
        Alive = true,
        Name = "Sparkle rise",
        Record = nil,
        SavedRecords = {},
        ModalScope = nil,
        SessionLoading = true,
        SessionDirty = false,
        DraftId = 0,
        ProjectBusy = false
    }
    app.Revision = revision
    app.TextureLibrary = TextureLibrary.new(scope, props.Plugin)
    app.TextureInfo = TextureInfo.new(scope, app.TextureLibrary)
    app.AssetSources = AssetSources.new(scope, props.Plugin)
    app.Store = Store.new(props.Plugin, props.StoreKey)
    local session, sessionError = nil, nil
    if props.RestoreSession ~= false and props.InitialConfig == nil then
        local ok, result = pcall(function()
            return app.Store:ReadSession()
        end)
        if ok then
            session = result
        else
            sessionError = tostring(result)
        end
    end
    app.Session = session or {}
    local resumed = if props.Plugin
            and props.InitialConfig == nil
            and props.RestoreSession ~= false
        then StudioHistory.Resume(session)
        else nil
    if resumed and session then
        session.Config = resumed.Project
        session.Name = resumed.Name
        session.SelectedLayer = resumed.SelectedId
        session.SelectedLayers = resumed.SelectedIds
        session.SelectionAnchor = resumed.SelectionAnchor
        -- A native undo while the story was closed can switch working documents.
        if resumed.DocumentId ~= session.DocumentId and type(resumed.Context) == "table" then
            const context = resumed.Context :: { [string]: unknown }
            session.ProjectLink = context.ProjectLink
            session.SavedSource = context.SavedSource
            session.SavedName = context.SavedName
        end
        session.DocumentId = resumed.DocumentId
    end
    app.CurveRanges = Editors.RestoreCurveRanges(app.Session.CurveRanges)
    app.CurvePresets = Editors.RestoreCurvePresets(app.Session.CurvePresets)
    local legacyPreview = if session and session.Preview then session.Preview.Settings else nil
    local initial = S.WithPreview(props.InitialConfig or (if session
        then session.Config
        else Presets.IdleSparkles("rbxasset://textures/sparkle.png")), legacyPreview)
    S.Validate(initial)
    if session then
        app.Name = session.Name
        app.Record = session.Record
    end
    if session and session.ProjectLink then
        local ok, link = pcall(Project.Restore, session.ProjectLink)
        if ok then
            app.ConfigLink = link
            app.Record = nil
        else
            sessionError = tostring(link)
        end
    end
    local function baseline(source: string?): string?
        if not source then
            return nil
        end
        local ok, result = pcall(function()
            return Serialize(S.WithPreview(Parse(source), legacyPreview))
        end)
        return if ok then result else nil
    end
    app.SavedSource = if session then baseline(session.SavedSource) else Serialize(initial)
    app.PresetSearch = if type(app.Session.PresetSearch) == "string" then app.Session.PresetSearch else ""
    app.TextureThumbnailSize = if table.find({ "Small", "Medium", "Large" }, app.Session.TextureThumbnailSize)
        then app.Session.TextureThumbnailSize
        else "Small"
    local texturePreview = if type(app.Session.TexturePreview) == "table" then app.Session.TexturePreview else {}
    app.TexturePreview = {
        Loop = texturePreview.Loop ~= false,
        Speed = if S.Finite(texturePreview.Speed) then math.clamp(texturePreview.Speed, 0, 4) else 1
    }
    app.SavedName = if session then (session.SavedName or app.Name) else app.Name
    local root: Frame = W.Frame(scope, props.Parent, {
        Name = "ParticleStudio",
        BackgroundTransparency = 0,
        BackgroundColor3 = C.Background,
        ClipsDescendants = true
    })
    local desktop: Frame = W.Frame(scope, root, { Size = UDim2.fromOffset(1280, 780) })
    local scale = scope:New "UIScale" { Parent = desktop } :: UIScale
    function app:Scale()
        return desktop.AbsoluteSize.X / math.max(desktop.Size.X.Offset, 1)
    end
    local function layout()
        local size = root.AbsoluteSize
        local ratio = math.max(0.05, math.min(1, size.X / 1280, size.Y / 760))
        scale.Scale = ratio
        desktop.Size = UDim2.fromOffset(math.max(1280, size.X / ratio), math.max(760, size.Y / ratio))
    end
    table.insert(scope, root:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout))
    layout()
    W.InstallTypography(scope, desktop, app, app.Session.TextSize, app.Session.Theme)
    local header = W.Frame(scope, desktop, {
        Size = UDim2.new(1, 0, 0, 58),
        BackgroundTransparency = 0,
        BackgroundColor3 = C.Panel
    })
    W.Icon(scope, header, "Sparkle", C.Accent, {
        Name = "StudioTitleIcon",
        Position = UDim2.new(0, 24, 0.5, 0),
        Size = UDim2.fromOffset(22, 22)
    })
    W.Text(scope, header, "PARTICLE STUDIO", {
        Name = "StudioTitle",
        AnchorPoint = Vector2.new(0, 0.5),
        Position = UDim2.new(0, 44, 0.5, 2),
        Size = UDim2.fromOffset(210, 28),
        TextSize = 15,
        Font = Enum.Font.SourceSansBold
    })
    local projectBar = W.Frame(scope, desktop, {
        Position = UDim2.fromOffset(0, 60),
        Size = UDim2.new(1, 0, 0, 42),
        BackgroundTransparency = 0,
        BackgroundColor3 = C.Panel
    })
    local nameBox: TextBox = W.Box(scope, projectBar, app.Name, function(text)
        app:Try(function()
            app.Model:RenameProject(text)
        end)
    end, {
        Name = "ProjectName",
        Position = UDim2.fromOffset(10, 6),
        Size = UDim2.fromOffset(268, 30),
        PlaceholderText = "Project name"
    })
    local title = W.Text(scope, projectBar, "", {
        Position = UDim2.fromOffset(292, 6),
        Size = UDim2.new(1, -308, 0, 30),
        TextSize = 11,
        TextColor3 = C.Muted,
        TextTruncate = Enum.TextTruncate.AtEnd
    })
    local sidebar = W.Frame(scope, desktop, {
        Name = "LayersPanel",
        Position = UDim2.fromOffset(10, 112),
        Size = UDim2.new(0, 220, 1, -154),
        BackgroundTransparency = 0,
        BackgroundColor3 = C.Panel
    })
    local center = W.Frame(scope, desktop, {
        Name = "PreviewPanel",
        Position = UDim2.fromOffset(242, 112),
        Size = UDim2.new(1, -644, 1, -154)
    })
    local inspector = W.Frame(scope, desktop, {
        Name = "PropertiesPanel",
        Position = UDim2.new(1, -390, 0, 112),
        Size = UDim2.new(0, 380, 1, -154),
        BackgroundTransparency = 0,
        BackgroundColor3 = C.Panel
    })
    for _, panel in { sidebar, inspector } do
        W.Corner(scope, panel, W.Metrics.PanelRadius)
        W.Stroke(scope, panel, {
            Color = C.Border,
            Thickness = 1,
            Transparency = 0.55,
            ApplyStrokeMode = Enum.ApplyStrokeMode.Border
        })
    end
    local status = W.Text(scope, desktop, "Ready", {
        Position = UDim2.new(0, 16, 1, -38),
        Size = UDim2.new(1, -32, 0, 30),
        TextColor3 = C.Muted,
        TextSize = 11,
        TextTruncate = Enum.TextTruncate.AtEnd
    })
    function app:Status(message: unknown, isError: boolean?)
        if not self.Alive then
            return
        end
        status.Text = tostring(message)
        W.SetColor(status, "TextColor3", if isError then C.Error else C.Muted)
        if self.ModalMessage then
            self.ModalMessage.Text = tostring(message)
            W.SetColor(self.ModalMessage, "TextColor3", if isError then C.Error else C.Muted)
        end
    end
    function app:Try(callback: () -> ()): boolean
        return AppCore.try(self, callback)
    end
    function app:MarkSessionDirty()
        AppCore.markSessionDirty(self)
    end
    function app.Touch<Self>(self: Self & AppCore.RevisionApp<Self>)
        AppCore.touch(self)
    end
    -- Plugin settings are synchronous. Save only at explicit boundaries (Save, widget
    -- focus loss, story close), never on a delayed editing/playback timer.
    function app:IsDirty()
        return Serialize(self.Model.Project) ~= self.SavedSource or self.Name ~= self.SavedName
    end
    function app:CloseModal()
        if self.CloseDropdown then
            self:CloseDropdown()
        end
        self.Hub:End(false, true)
        self.ModalMessage = nil
        self.ModalPage = nil
        self.ModalTitle = nil
        self.ModalField = nil
        if self.HideTooltip then
            self:HideTooltip()
        end
        if self.ModalScope then
            local modalScope = self.ModalScope
            self.ModalScope = nil
            Fusion.doCleanup(modalScope)
        end
    end
    function app:SetModalPage(owner, close: () -> (), title: string)
        local previous = self.ModalPage
        local previousTitle = self.ModalTitle.Text
        local page = { Close = close }
        self.ModalPage = page
        self.ModalTitle.Text = title
        table.insert(owner, function()
            if self.ModalPage == page then
                self.ModalPage = previous
                if self.ModalTitle then
                    self.ModalTitle.Text = previousTitle
                end
            end
        end)
    end
    function app:Modal(name: string, width: number, height: number, field: unknown)
        if field and self.Model and self.Model:SelectionCount() > 1 then
            name = name .. " / " .. self.Model:SelectionCount() .. " layers"
        end
        self:CloseModal()
        local modalScope = Fusion.innerScope(scope)
        self.ModalScope = modalScope
        self.ModalField = field
        local veil = W.Frame(modalScope, desktop, {
            BackgroundTransparency = 0.24,
            BackgroundColor3 = Color3.new(0, 0, 0),
            ZIndex = 30000,
            Active = true
        })
        local window = W.Frame(modalScope, veil, {
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromScale(0.5, 0.5),
            Size = UDim2.fromOffset(width, height),
            BackgroundTransparency = 0,
            BackgroundColor3 = C.Panel,
            Active = true
        })
        W.Corner(modalScope, window, W.Metrics.ModalRadius)
        W.Stroke(modalScope, window, { Color = C.Border, Thickness = 1 })
        self.ModalTitle = W.Text(modalScope, window, name, {
            Name = "ModalTitle",
            Position = UDim2.fromOffset(20, 12),
            Size = UDim2.new(1, -80, 0, 28),
            Font = Enum.Font.SourceSansBold,
            TextSize = 15,
            TextTruncate = Enum.TextTruncate.AtEnd
        })
        local close = W.Button(modalScope, window, "", function()
            if self.CloseDropdown then
                self:CloseDropdown()
            end
            self.Hub:End(false, true)
            self:HideTooltip()
            if self.ModalPage then
                self.ModalPage.Close()
            else
                self:CloseModal()
            end
        end, { Name = "CloseModal", Position = UDim2.new(1, -48, 0, 10), Size = UDim2.fromOffset(32, 32) })
        W.Icon(modalScope, close, "Close", C.Text)
        self:BindTooltip(modalScope, close, "Close", function()
            return if self.ModalPage then "Return to the previous view." else "Close this window."
        end)
        local body =
            W.Frame(modalScope, window, { Position = UDim2.fromOffset(20, 54), Size = UDim2.new(1, -40, 1, -90) })
        self.ModalMessage = W.Text(modalScope, window, "", {
            Position = UDim2.new(0, 20, 1, -28),
            Size = UDim2.new(1, -40, 0, 22),
            TextSize = 10,
            TextColor3 = C.Muted,
            TextTruncate = Enum.TextTruncate.AtEnd
        })
        return modalScope, body
    end
    function app:Confirm(message: string, confirm: () -> (), heading: string?)
        local modalScope, body = self:Modal(heading or "Unsaved changes", 560, 250)
        W.Text(modalScope, body, message, {
            Size = UDim2.new(1, 0, 0, 66),
            TextWrapped = true,
            TextYAlignment = Enum.TextYAlignment.Top,
            TextSize = 13
        })
        W.Button(modalScope, body, "Keep editing", function()
            self:CloseModal()
        end, { Position = UDim2.new(0, 0, 1, -32), Size = UDim2.fromOffset(120, 30) })
        W.Button(modalScope, body, if heading then "Confirm" else "Discard and continue", function()
            self:CloseModal()
            confirm()
        end, { Position = UDim2.new(1, -180, 1, -32), Size = UDim2.fromOffset(180, 30), TextColor3 = C.Error })
    end
    app.Model = Model.new(
        initial,
        function(config, reason)
            AppCore.applyModelChange(app, config, reason)
        end,
        app.Name,
        { ProjectLink = Project.Snapshot(app.ConfigLink), SavedSource = app.SavedSource, SavedName = app.SavedName },
        app.Session.DocumentId
    )
    app.DocumentId = app.Model.DocumentId
    if type(app.Session.LayerLocks) == "table" then
        for _, layer in app.Model.Project.Layers do
            app.Model.Locks[layer.Id] = app.Session.LayerLocks[layer.Id] == true
        end
    end
    for _, layer in app.Model.Project.Layers do
        if app.Session.SelectedLayer == layer.Id then
            app.Model:Select(layer.Id)
        end
        if app.Session.SoloLayer == layer.Id then
            app.SoloId = layer.Id
        end
    end
    if type(app.Session.SelectedLayers) == "table" then
        app.Model:SetSelection(app.Session.SelectedLayers, app.Session.SelectedLayer, app.Session.SelectionAnchor)
    end
    local input = props.Input or game:GetService("UserInputService")
    app.Hub = W.Hub(scope, input, props.MouseMoved, props.FocusLost)
    W.InstallTooltips(scope, desktop, app)
    app.Preview = Preview.new(scope, center, app, initial, app.Session.Preview)
    PanelLayout(scope, desktop, app, sidebar, center, inspector)
    app.History = StudioHistory.Attach(scope, app, props.Plugin)
    function app.PropertyCommand<Self, Storage, Entry>(self: Self & PropertyCommandApp<Self, Storage, Entry>, command: string): boolean
        return AppCore.propertyCommand(self, command)
    end
    function app.LayerCommand<Self, Storage, Renderer>(self: Self & LayerCommandApp<Self, Storage, Renderer>, command: string): boolean
        return AppCore.layerCommand(self, command)
    end
    function app:CanLayerShortcut()
        if not self.Alive or not self.ShortcutFocused or self.ModalScope or self.DropdownScope or self.Hub.Drag then
            return false
        end
        local current = root
        while current do
            if
                (current:IsA("GuiObject") and not current.Visible)
                or (current:IsA("LayerCollector") and not current.Enabled)
            then
                return false
            end
            current = current.Parent
        end
        local focused = nil
        pcall(function()
            focused = input:GetFocusedTextBox()
        end)
        if focused then
            return false
        end
        for _, object in root:GetDescendants() do
            if object:IsA("TextBox") and object:IsFocused() then
                return false
            end
        end
        return true
    end
    function app:OpenLayerShortcuts()
        local owner, body = self:Modal("Editor Shortcuts", 620, 580)
        local list = W.Scroll(owner, body, { Name = "LayerShortcutList" })
        W.List(owner, list, 8)
        W.Text(
            owner,
            list,
            if self.LayerShortcutsAvailable
                then "In Studio's Customize Shortcuts, search Particle Studio and assign unused key combinations to these actions. Copy Properties and Paste Properties use the inspector selection. Click this editor before using a shortcut. Existing Ctrl+D/C/V bindings are unchanged."
                else "This host did not expose Studio plugin actions. Layer and property Copy/Paste buttons remain available. Open the supplied UI Labs story with its Plugin to configure shortcuts.",
            {
                LayoutOrder = 0,
                Size = UDim2.new(1, -14, 0, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                TextWrapped = true,
                TextYAlignment = Enum.TextYAlignment.Top
            }
        )
        for i, command in editorCommands do
            W.Text(owner, list, "Particle Studio: " .. command[2], {
                LayoutOrder = i,
                Size = UDim2.new(1, -14, 0, W.RowHeight(self))
            })
        end
        W.Text(
            owner,
            list,
            "Shortcuts pause while typing, dragging, or using a dialog/dropdown. The layer and property clipboards are separate, and both work across projects and story reopenings. Paste Properties applies named values to the selected layer in one undoable edit.",
            {
                LayoutOrder = #editorCommands + 1,
                Size = UDim2.new(1, -14, 0, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                TextWrapped = true,
                TextYAlignment = Enum.TextYAlignment.Top,
                TextColor3 = C.Muted
            }
        )
    end
    LayerShortcuts.attach(scope, props.Plugin, app)
    if app.LayerShortcutsAvailable then
        table.insert(
            scope,
            root.InputBegan:Connect(function(event)
                if
                    event.UserInputType == Enum.UserInputType.MouseButton1
                    or event.UserInputType == Enum.UserInputType.MouseButton2
                    or event.UserInputType == Enum.UserInputType.Touch
                then
                    app:ClaimLayerShortcuts()
                end
            end)
        )
        if props.FocusGained then
            table.insert(
                scope,
                props.FocusGained:Connect(function()
                    app:ClaimLayerShortcuts()
                end)
            )
        end
        if app.Hub.FocusLost then
            table.insert(
                scope,
                app.Hub.FocusLost:Connect(function()
                    app:ReleaseLayerShortcuts()
                end)
            )
        end
    end
    -- Import a legacy preview-only Clip preference once into the current draft. New
    -- snapshots omit it from Settings, and explicit saved project values win.
    local oldPreview = app.Session.Preview
    if
        initial.Clip == nil
        and type(oldPreview) == "table"
        and type(oldPreview.Settings) == "table"
        and oldPreview.Settings.Clip == true
    then
        app:Try(function()
            app.Model:SetClip(true)
        end)
    end
    local pressed = {}
    table.insert(
        scope,
        input.InputBegan:Connect(function(event, processed)
            if event.UserInputType ~= Enum.UserInputType.Keyboard then
                return
            end
            local key = event.KeyCode
            if pressed[key] then
                return
            end
            pressed[key] = true
            if key ~= Enum.KeyCode.Space and key ~= Enum.KeyCode.R and key ~= Enum.KeyCode.B then
                return
            end
            if
                processed
                or not app.Alive
                or (app.ModalScope and not app.ModalPlayback)
                or app.DropdownScope
                or app.Hub.Drag
                or not root.Visible
            then
                return
            end
            if
                app.Hub:IsKeyDown(Enum.KeyCode.LeftControl)
                or app.Hub:IsKeyDown(Enum.KeyCode.RightControl)
                or app.Hub:IsKeyDown(Enum.KeyCode.LeftAlt)
                or app.Hub:IsKeyDown(Enum.KeyCode.RightAlt)
                or app.Hub:IsKeyDown(Enum.KeyCode.LeftMeta)
                or app.Hub:IsKeyDown(Enum.KeyCode.RightMeta)
            then
                return
            end
            local focused = nil
            pcall(function()
                focused = input:GetFocusedTextBox()
            end)
            if focused then
                return
            end
            -- Also check the editor's boxes for widget implementations that do not expose
            -- focused plugin TextBoxes through GetFocusedTextBox.
            for _, object in root:GetDescendants() do
                if object:IsA("TextBox") and object:IsFocused() then
                    return
                end
            end
            local playback = if app.ModalScope then app.ModalPlayback else app.Preview
            if key == Enum.KeyCode.Space then
                if app.Hub:IsKeyDown(Enum.KeyCode.LeftShift) or app.Hub:IsKeyDown(Enum.KeyCode.RightShift) then
                    playback:Replay()
                else
                    playback:Toggle()
                end
            elseif key == Enum.KeyCode.R then
                playback:Replay()
            elseif key == Enum.KeyCode.B and not app.ModalScope then
                app:Try(function()
                    app.Preview:Emit()
                end)
            end
        end)
    )
    table.insert(
        scope,
        input.InputEnded:Connect(function(event)
            if event.UserInputType == Enum.UserInputType.Keyboard then
                pressed[event.KeyCode] = nil
            end
        end)
    )
    if app.Hub.FocusLost then
        table.insert(
            scope,
            app.Hub.FocusLost:Connect(function()
                table.clear(pressed)
            end)
        )
    end
    function app:ClearLayerSelection()
        if self.ModalScope or self.DropdownScope then
            return
        end
        if self.CancelLayerRename then
            self.CancelLayerRename()
        end
        self.Model:Select(nil)
    end
    function app:OpenCurve(field)
        self:Try(function()
            assert(not self.Model:IsLocked(), "Unlock this layer to edit its properties")
            local reason = self.Model:UnusedReason(field.Path)
            assert(not reason, reason)
            Editors.Curve(self, field)
        end)
    end
    function app:OpenBlend(field)
        self:Try(function()
            assert(not self.Model:IsLocked(), "Unlock this layer to edit its properties")
            local reason = self.Model:UnusedReason(field.Path)
            assert(not reason, reason)
            Editors.BlendColor(self, field)
        end)
    end
    function app:OpenTextures(field)
        self:Try(function()
            assert(not self.Model:IsLocked(), "Unlock this layer to edit its properties")
            local reason = self.Model:UnusedReason(field.Path)
            assert(not reason, reason)
            Editors.Textures(self, field)
        end)
    end
    function app:OpenTextureSetup()
        self:Try(function()
            assert(not self.Model:IsLocked(), "Unlock this layer to edit its properties")
            Editors.Textures(self, if self.Model.Config.Textures then S.ByPath.Textures else S.ByPath.Texture, true)
        end)
    end
    function app:OpenList(field)
        self:Try(function()
            assert(not self.Model:IsLocked(), "Unlock this layer to edit its properties")
            Editors.List(self, field)
        end)
    end
    function app:RequestLoad(name, config, record, link)
        config = S.WithPreview(config)
        local function load()
            self:CloseModal()
            self.Record = nil
            self.Model:Load(config, name, {
                ProjectLink = Project.Snapshot(link),
                SavedSource = if link
                    then Serialize(S.WithPreview(Parse(link.LoadedConfigSource))) or Serialize(config)
                    else Serialize(config),
                SavedName = name
            })
            self:Status(if link
                then "Loaded " .. name .. ". Save updates " .. (if link.Mirror
                    then "the master and game copy."
                    else "this config module.")
                else "Created project " .. name .. " from a template. Save creates a project file.")
        end
        if self:IsDirty() then
            self:Confirm(
                "Your current draft has unsaved changes. Save it before switching if you want to keep it.",
                load
            )
        else
            load()
        end
    end
    function app:LoadProject(module)
        local config, link = Project.Read(module)
        self:RequestLoad(link.Key, config, nil, link)
    end
    function app:SaveProject(key, deploy, expected, copy)
        assert(not self.ProjectBusy, "A config save is already in progress")
        self.ProjectBusy = true
        local config = S.Clone(self.Model.Project)
        local token = self.DraftId
        local submittedName = self.Name
        local committed = nil
        local ok, result = pcall(function()
            local link = if copy then nil else self.ConfigLink
            local name = key or (if link then link.Key else Project.SuggestKey(self.Name))
            if not link or name ~= link.Key or (deploy and link.Kind ~= "Master") then
                link = Project.SaveNew(name, config)
                committed = link
            elseif not deploy then
                link = Project.Save(link, config)
            end
            if deploy then
                link = Project.UseInGame(link, config, name, expected)
            end
            return link
        end)
        self.ProjectBusy = false
        local saved = if ok then result else committed
        if saved and self.Alive and self.DraftId == token then
            self.ConfigLink = saved
            self.Record = nil
            self.SavedSource = Serialize(config)
            self.SavedName = saved.Key
            self.Model.Context =
                { ProjectLink = Project.Snapshot(saved), SavedSource = self.SavedSource, SavedName = self.SavedName }
            if self.Name == submittedName then
                self.Name = saved.Key
                self.Model.Name = saved.Key
            end
            self:Touch()
        end
        if not ok then
            error(
                (if committed then "Private master saved, but the game copy was not updated: " else "")
                    .. tostring(result),
                0
            )
        end
        self:FlushSession()
        self:Status("Saved " .. result.Key .. (if result.Mirror
            then " / master and game copy updated"
            else " / config module updated"))
        return result
    end
    function app:OpenPresets(mode)
        PresetBrowser(self, mode)
    end
    function app:Save(copy)
        self.Name = nameBox.Text:match("^%s*(.-)%s*$")
        self:Touch()
        if copy or not self.ConfigLink then
            Transfer.Export(self, copy)
        else
            self:SaveProject()
        end
    end
    Inspector(scope, inspector, app)
    LayerPanel(scope, sidebar, app)
    local x = 270
    local function command(text: string, icon: string, width: number, action: () -> (), name: string?): TextButton
        local button = W.IconButton(scope, header, text, icon, action, {
            Name = name or text,
            Position = UDim2.fromOffset(x, 14),
            Size = UDim2.fromOffset(width, 30)
        })
        x += width + 6
        return button
    end
    command("New", "New", 80, function()
        app:OpenPresets("New")
    end, "NewProject")
    command("Open", "Import", 82, function()
        ConfigBrowser(app)
    end, "ProjectConfigs")
    command("Save", "Save", 84, function()
        app:Try(function()
            app:Save(false)
        end)
    end, "SaveProject")
    command("Save as", "SaveCopy", 106, function()
        app:Try(function()
            app:Save(true)
        end)
    end, "SaveProjectAs")
    command("Import", "Import", 92, function()
        Transfer.Import(app)
    end, "ImportProject")
    command("Export", "Export", 94, function()
        Transfer.Export(app)
    end, "ExportProject")
    local undo = command("Undo", "Undo", 86, function()
        app:Try(function()
            app.Model:Undo()
        end)
    end)
    local redo = command("Redo", "Redo", 86, function()
        app:Try(function()
            app.Model:Redo()
        end)
    end)
    app:BindTooltip(
        scope,
        nameBox,
        "Project name",
        "The current project contains all particle layers. Save writes a project file; reusable presets are managed separately."
    )
    W.Watch(scope, app.Revision, function()
        title.Text = (if app:IsDirty() then "Unsaved changes / " else "")
            .. (
                if app.ConfigLink
                    then app.ConfigLink.Target.Module:GetFullName()
                    else "Draft project / Save to create a project file"
            )
        if not nameBox:IsFocused() then
            nameBox.Text = app.Name
        end
        W.SetColor(
            undo,
            "TextColor3",
            if if app.History then app.History:CanUndo() else #app.Model.UndoStack > 0 then C.Text else C.Muted
        )
        W.SetColor(
            redo,
            "TextColor3",
            if if app.History then app.History:CanRedo() else #app.Model.RedoStack > 0 then C.Text else C.Muted
        )
    end)
    table.insert(
        scope,
        nameBox:GetPropertyChangedSignal("Text"):Connect(function()
            app:MarkSessionDirty()
        end)
    )
    function app:FlushSession()
        if self.SessionLoading then
            return
        end
        local data = {
            Version = 1,
            ConfigSource = Serialize(self.Model.Project),
            Name = nameBox.Text,
            SavedName = self.SavedName,
            SavedSource = self.SavedSource,
            ProjectLink = Project.Snapshot(self.ConfigLink),
            Preview = self.Preview:Snapshot(),
            Inspector = self:GetInspectorSession(),
            PresetSearch = self.PresetSearch,
            TextureThumbnailSize = self.TextureThumbnailSize,
            TexturePreview = table.clone(self.TexturePreview),
            CurveRanges = S.Clone(self.CurveRanges),
            CurvePresets = S.Clone(self.CurvePresets),
            CanvasPresets = S.Clone(self.CanvasPresets),
            SelectedLayer = self.Model.SelectedId,
            SelectedLayers = self.Model:SelectionList(),
            SelectionAnchor = self.Model.SelectionAnchor,
            SoloLayer = self.SoloId,
            LayerLocks = S.Clone(self.Model.Locks),
            TextSize = self.TextSize,
            Theme = self.ThemeName,
            PanelWidths = table.clone(self.PanelWidths),
            DocumentId = self.Model.DocumentId,
            StudioHistory = if self.History then self.History:Reference() else nil
        }
        local ok, err = pcall(function()
            self.Store:WriteSession(data)
        end)
        if ok then
            self.SessionDirty = false
        else
            self:Status(tostring(err), true)
        end
    end
    if app.Hub.FocusLost then
        table.insert(
            scope,
            app.Hub.FocusLost:Connect(function()
                if app.Alive then
                    app:FlushSession()
                end
            end)
        )
    end
    app.SessionLoading = false
    if sessionError then
        app:Status("Could not restore editor session: " .. sessionError, true)
    elseif session then
        app:Status("Restored your project, selected layer, preview settings and playhead")
    else
        app:Status("Select a layer to edit. Space: play/pause / R: replay / B: emit / Drag canvas: pan / Wheel: zoom")
    end
    table.insert(
        scope,
        root.Destroying:Connect(function()
            if app.Alive then
                local index = table.find(scope, root)
                if index then
                    table.remove(scope, index)
                end
                Fusion.doCleanup(scope)
            end
        end)
    )
    -- Flush before widgets, preview state, and the inner scopes are destroyed.
    table.insert(scope, function()
        -- Finish a held parameter gesture before saving the session, without notifying UI
        -- scopes that may already be cleaning up.
        app.Alive = false
        if app.TextureLoadCache then
            table.clear(app.TextureLoadCache)
            app.TextureLoadCache = nil
        end
        if app.Model.Transaction then
            pcall(function()
                app.Model:Finish()
            end)
        end
        app:FlushSession()
    end)
    return root
end
