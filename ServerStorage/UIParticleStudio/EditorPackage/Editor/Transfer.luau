local W = require(script.Parent.Widgets)
local Parse = require(script.Parent.DataParser)
local S = require(script.Parent.Schema)
local Serialize = require(script.Parent.Parent.SerializeParticleConfig)
local Project = require(script.Parent.ProjectConfigs)
local ConfigBrowser = require(script.Parent.ConfigBrowser)
local C = W.Colors
local Transfer: any = {}
local function codeBox(scope: W.Scope, parent: GuiObject, text: string, editable: boolean)
    local scroll: ScrollingFrame = W.Scroll(scope, parent, {
        Position = UDim2.fromOffset(0, 42),
        Size = UDim2.new(1, 0, 1, -98),
        AutomaticCanvasSize = Enum.AutomaticSize.None,
        ScrollingDirection = Enum.ScrollingDirection.XY,
        BackgroundTransparency = 0,
        BackgroundColor3 = C.Background
    })
    local box: TextBox = W.Box(scope, scroll, text, nil, {
        MultiLine = true,
        TextWrapped = false,
        TextEditable = editable,
        TextYAlignment = Enum.TextYAlignment.Top,
        Font = Enum.Font.Code,
        TextSize = 14,
        Size = UDim2.fromOffset(700, 500)
    })
    local function resize()
        local count, longest = 1, 0
        for line in (box.Text .. "\n"):gmatch("(.-)\n") do
            count += 1
            longest = math.max(longest, #line)
        end
        local size = UDim2.fromOffset(
            math.max(720, longest * box.TextSize * 0.62 + 24),
            math.max(380, count * math.ceil(box.TextSize * 1.3) + 24)
        )
        box.Size = size
        scroll.CanvasSize = UDim2.new(
            size.X.Scale,
            size.X.Offset + W.Metrics.ScrollLeft + W.Metrics.ScrollRight,
            size.Y.Scale,
            size.Y.Offset + W.Metrics.ScrollTop + W.Metrics.ScrollBottom
        )
    end
    table.insert(scope, box:GetPropertyChangedSignal("Text"):Connect(resize))
    table.insert(scope, box:GetPropertyChangedSignal("TextSize"):Connect(resize))
    resize()
    return box
end
local function safeName(name: string): string
    name = name:gsub("[^%w_]", "_"):gsub("_+", "_")
    if name == "" then
        name = "ParticlePreset"
    end
    if name:match("^%d") then
        name = "Preset_" .. name
    end
    return name
end
function Transfer.ComponentSource(name)
    return string.format(
        [[-- Put this component beside your exported preset.
-- Install the shared renderer once at FusionPackage.Components.UIParticles.
-- Keep master exports in ServerStorage; copy the preset and this wrapper to
-- a client-accessible location (for example, beside the shared renderer).
local Package = game:GetService("ReplicatedStorage"):WaitForChild("FusionPackage")
local UIParticles = require(Package:WaitForChild("Components"):WaitForChild("UIParticles"):WaitForChild("UIParticles"))
local Preset = require(script.Parent[%q])

return function(scope, props)
    props = props or {}
    local oneShot = Preset.EmissionMode == "Burst" or Preset.EmissionMode == "Duration"
    local layer, emitter = UIParticles(scope, {
        Parent = props.Parent,
        Position = props.Position,
        Size = props.Size,
        AnchorPoint = props.AnchorPoint,
        ZIndex = props.ZIndex,
        Visible = props.Visible,
        ClipsDescendants = props.ClipsDescendants,
        Enabled = props.Enabled,
        Paused = props.Paused,
        TimeScale = props.TimeScale,
        AutoPlay = props.AutoPlay,
        SuspendWhenHidden = props.SuspendWhenHidden,
        DestroyOnComplete = if props.DestroyOnComplete == nil then oneShot else props.DestroyOnComplete,
        OnComplete = props.OnComplete,
        Config = Preset,
    })
    return layer, emitter
end
]],
        safeName(name)
    )
end
function Transfer.CreateModule(name, source)
    local storage = require(script.Parent.StudioStorage).Root(true) :: Folder
    local folder = storage:FindFirstChild("UIParticleExports")
    if folder then
        assert(folder:IsA("Folder"), "ServerStorage.UIParticleStudio.UIParticleExports must be a Folder")
    end
    local created = folder == nil
    if not folder then
        folder = Instance.new("Folder")
        folder.Name = "UIParticleExports"
        folder.Parent = storage
    end
    local base = safeName(name)
    local candidate = base
    local n = 2
    while (folder :: Folder):FindFirstChild(candidate) do
        candidate = base .. "_" .. n
        n += 1
    end
    local history = game:GetService("ChangeHistoryService")
    local recording = nil
    pcall(function()
        recording = history:TryBeginRecording("ParticleStudioExport", "Export particle preset")
    end)
    local module = Instance.new("ModuleScript")
    module.Name = candidate
    module.Parent = folder :: Folder
    local ok, err = pcall(function()
        game:GetService("ScriptEditorService"):UpdateSourceAsync(module, function()
            return source
        end)
    end)
    if not ok then
        module:Destroy()
        if created and #(folder :: Folder):GetChildren() == 0 then
            (folder :: Folder):Destroy()
        end
        if recording then
            pcall(function()
                history:FinishRecording(recording, Enum.FinishRecordingOperation.Cancel)
            end)
        end
        error("Studio could not create the module: " .. tostring(err) .. ". You can copy the export text instead.", 0)
    end
    if recording then
        pcall(function()
            history:FinishRecording(recording, Enum.FinishRecordingOperation.Commit)
        end)
    end
    game:GetService("Selection"):Set({ module })
    return module
end
function Transfer.UsageSource(key)
    return string.format(
        [[local Package = game:GetService("ReplicatedStorage"):WaitForChild("FusionPackage")
local UIParticles = require(Package:WaitForChild("Components"):WaitForChild("UIParticles"):WaitForChild("UIParticles"))

-- Inside your existing Fusion component:
local layer, emitter = UIParticles(scope, {
    Parent = panel,
    Preset = %q,
})

-- Named Burst/Duration presets clean up after the last particle finishes.
-- Pass DestroyOnComplete = false when retaining an emitter for replay.
]],
        key
    )
end
function Transfer.Export(app, forceCopy)
    local scope, body = app:Modal("Export config  /  " .. app.Name, 900, 650)
    local initial = if app.ConfigLink then app.ConfigLink.Key else Project.SuggestKey(app.Name)
    if forceCopy then
        local base = initial:sub(1, 140) .. "_copy"
        initial = base
        local n = 2
        while Project.Find("Master", initial) do
            initial = base .. "_" .. n
            n += 1
        end
    end
    local keyLabel = W.Text(scope, body, "Config key", { Size = UDim2.fromOffset(80, 30), TextSize = 12 })
    app:BindTooltip(
        scope,
        keyLabel,
        "Config key",
        "The name used by Preset in your UI code. Use / for folders, such as Events/Sparkles. A new key creates a new master; load an existing config to update it in place."
    )
    local key: TextBox = W.Box(scope, body, initial, nil, {
        Position = UDim2.fromOffset(88, 0),
        Size = UDim2.new(1, -284, 0, 30),
        Name = "ExportConfigKey",
        PlaceholderText = "FeatherSweep or Events/Sparkles"
    })
    W.IconButton(scope, body, "Browse project configs", "Import", function()
        ConfigBrowser(app)
    end, { Position = UDim2.new(1, -186, 0, 0), Size = UDim2.fromOffset(186, 30) })
    local destination = W.Text(scope, body, "", {
        Position = UDim2.fromOffset(0, 42),
        Size = UDim2.new(1, 0, 0, 38),
        TextSize = 11,
        TextColor3 = C.Muted,
        TextWrapped = true
    })
    local presetSource = Serialize(app.Model.Project)
    local mode = "Config"
    local expected: Project.Capture | false = false
    local validKey = nil
    local box = codeBox(scope, body, presetSource, false);
    (box.Parent :: GuiObject).Position = UDim2.fromOffset(0, 128);
    (box.Parent :: GuiObject).Size = UDim2.new(1, 0, 1, -210)
    W.Button(scope, body, "Config source", function()
        mode = "Config"
        box.Text = presetSource
    end, { Position = UDim2.fromOffset(0, 88), Size = UDim2.fromOffset(122, 28), Name = "ConfigSourceTab" })
    W.Button(scope, body, "Usage", function()
        mode = "Usage"
        box.Text = Transfer.UsageSource(validKey or key.Text)
    end, { Position = UDim2.fromOffset(130, 88), Size = UDim2.fromOffset(100, 28), Name = "ConfigUsageTab" })
    W.Text(scope, body, "No wrapper module required", {
        Position = UDim2.new(1, -232, 0, 88),
        Size = UDim2.fromOffset(232, 28),
        TextSize = 11,
        TextColor3 = C.Accent,
        TextXAlignment = Enum.TextXAlignment.Right
    })
    W.Text(
        scope,
        body,
        "Save keeps the master private. Use in game adds one config beneath Configs; later Save updates both linked copies.",
        {
            Position = UDim2.new(0, 0, 1, -78),
            Size = UDim2.new(1, 0, 0, 30),
            TextSize = 11,
            TextWrapped = true,
            TextColor3 = C.Muted
        }
    )
    local refresh: () -> ()
    W.Button(scope, body, "Select all", function()
        box:CaptureFocus()
        box.CursorPosition = #box.Text + 1
        box.SelectionStart = 1
    end, { Position = UDim2.new(0, 0, 1, -34), Size = UDim2.fromOffset(100, 30) })
    W.IconButton(scope, body, "Save config", "Save", function()
        app:Try(function()
            assert(validKey, "Enter a valid config key")
            app:SaveProject(validKey, false, nil :: (Project.Capture | false)?, forceCopy)
            if app.ModalScope == scope then
                forceCopy = false
                refresh()
            end
        end)
    end, { Position = UDim2.new(1, -294, 1, -34), Size = UDim2.fromOffset(132, 30), Name = "SaveProjectConfig" })
    local useButton = W.IconButton(scope, body, "Use in game", "Export", function()
        app:Try(function()
            assert(validKey, "Enter a valid config key")
            app:SaveProject(validKey, true, expected, forceCopy)
            if app.ModalScope == scope then
                forceCopy = false
                refresh()
            end
        end)
    end, {
        Position = UDim2.new(1, -150, 1, -34),
        Size = UDim2.fromOffset(150, 30),
        Name = "UseConfigInGame",
        BackgroundColor3 = C.Accent,
        TextColor3 = C.Background
    })
    refresh = function()
        local ok, result = pcall(function()
            local value = Project.Key(key.Text)
            return { Key = value, Target = Project.GameTarget(value) }
        end)
        if ok then
            validKey = result.Key
            expected = result.Target
            local linked = not forceCopy and app.ConfigLink and app.ConfigLink.Key == validKey
            local path = if linked
                then app.ConfigLink.Target.Module:GetFullName()
                else "ServerStorage.UIParticleStudio.UIParticleExports/" .. validKey
            destination.Text = "Save: " .. path .. "\nGame: FusionPackage.Components.UIParticles.Configs/" .. validKey
            W.SetColor(destination, "TextColor3", C.Muted)
            useButton.Text = if expected then "Update in game" else "Use in game"
        else
            validKey = nil
            expected = false
            destination.Text = tostring(result)
            W.SetColor(destination, "TextColor3", C.Error)
        end
        if mode == "Usage" then
            box.Text = Transfer.UsageSource(validKey or key.Text)
        end
    end
    table.insert(scope, key:GetPropertyChangedSignal("Text"):Connect(refresh))
    refresh()
end
function Transfer.Import(app)
    local scope, body = app:Modal("Import project data", 860, 610)
    W.Text(
        scope,
        body,
        "Paste a return-table project or particle config, or read the ModuleScript selected in Studio.",
        { TextColor3 = C.Muted, TextSize = 12 }
    )
    local box =
        codeBox(scope, body, 'return {\n    Texture = "rbxasset://textures/sparkle.png",\n    Rate = 6,\n}', true)
    local linked = nil
    W.Button(scope, body, "Read selected ModuleScript", function()
        app:Try(function()
            local selected = game:GetService("Selection"):Get()
            assert(
                #selected == 1 and selected[1]:IsA("ModuleScript"),
                "Select exactly one config ModuleScript in Explorer"
            )
            local _, link = Project.Read(selected[1])
            linked = link
            box.Text = game:GetService("ScriptEditorService"):GetEditorSource(selected[1] :: ModuleScript)
        end)
    end, { Position = UDim2.new(0, 0, 1, -36), Size = UDim2.fromOffset(220, 30) })
    W.Button(scope, body, "Load project", function()
        app:Try(function()
            local config = S.Validate(Parse(box.Text))
            app:RequestLoad(if linked then linked.Key else "Imported project", config, nil, linked)
        end)
    end, {
        Position = UDim2.new(1, -132, 1, -36),
        Size = UDim2.fromOffset(132, 30),
        BackgroundColor3 = C.Accent,
        TextColor3 = C.Background
    })
end
return Transfer
