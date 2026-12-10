const Fusion = require("@packages/Fusion")
local UIParticles = require(script.Parent.Dependencies).GetUIParticles()
local W = require(script.Parent.Widgets)
local S = require(script.Parent.Schema)
local Editors = require(script.Parent.Editors)
local Serialize = require(script.Parent.Parent.SerializeParticleConfig)
const PreviewHandles = require("./PreviewHandles")
local C = W.Colors
local RunService = game:GetService("RunService")
type Scope = W.Scope
type Settings = {
    Width: number,
    Height: number,
    Zoom: number,
    PanX: number,
    PanY: number,
    GridMode: string,
    GridSize: number,
    ScaleSnap: number,
    OffsetSnap: number,
    RotationSnap: number,
    TimelineSnap: number,
    ShiftMultiplier: number,
    ShiftRotationSnap: number,
    SnapVersion: number,
    OriginUnits: string,
    Duration: number,
    Speed: number,
    Burst: number,
    Loop: boolean,
    Guides: boolean,
    Grid: boolean,
    Enabled: boolean,
    Background: Color3,
    BackgroundTransparency: number,
    [string]: number | string | boolean | Color3
}
type EditorSettings = {
    BackgroundColor: Color3,
    BackgroundTransparency: number,
    CanvasSize: Vector2,
    Grid: boolean,
    Guides: boolean,
    PreviewDuration: number
}
type SpreadHandle = { Gui: GuiObject, X: number, Y: number }
type CanvasPreset = { Height: number, Name: string, Width: number }
type NumberOption = {
    Help: string,
    Integer: boolean?,
    Key: string,
    Label: string,
    Max: number,
    Min: number,
    MinimumStep: number?,
    Step: number
}
type PreviewSession = { Cleared: boolean?, Playing: boolean?, Settings: { [string]: unknown }?, Time: number? }
local Preview = {}
Preview.__index = Preview
local STEP = 1 / 60
local function simulationSource(config): string
    local value = table.clone(config)
    value.CanvasSize = nil
    return Serialize(value)
end
local function endless(config: { EmissionMode: string?, LifetimeMode: string? }): boolean
    return (config.EmissionMode or "Continuous") == "Continuous" or config.LifetimeMode == "Hold"
end
local function scaleGridStep(pixels: number): number
    -- Readable normalized intervals, with roughly 40 editor pixels per cell. The lower
    -- bound keeps at most 129 lines per axis; the upper bound keeps both edges and the
    -- center useful even when zoomed far out.
    local needed = math.clamp(40 / math.max(pixels, 1), 1 / 128, 0.5)
    local decade = 10 ^ math.floor(math.log10(needed))
    for _, multiple in { 1, 2, 2.5, 5, 10 } do
        local step = multiple * decade
        if step >= needed - 0.000000001 then
            return math.min(0.5, W.SnapNumber(step, 0.000000001))
        end
    end
    return 0.5
end

local defaults: Settings = {
    Width = 360,
    Height = 360,
    Zoom = 1,
    PanX = 0,
    PanY = 0,
    GridMode = "Scale",
    GridSize = 32,
    ScaleSnap = 0.01,
    OffsetSnap = 1,
    RotationSnap = 1,
    TimelineSnap = 1,
    ShiftMultiplier = 10,
    ShiftRotationSnap = 15,
    SnapVersion = 2,
    OriginUnits = "Scale",
    Duration = 3,
    Speed = 1,
    Burst = 8,
    Loop = true,
    Guides = true,
    Grid = true,
    Enabled = true,
    Background = Color3.fromRGB(16, 22, 33),
    BackgroundTransparency = 0
}
local limits: { [string]: { [number]: number | boolean } } = {
    Width = { 32, 4096, true },
    Height = { 32, 4096, true },
    Zoom = { 0.1, 4 },
    PanX = { -1000000, 1000000 },
    PanY = { -1000000, 1000000 },
    GridSize = { 1, 4096, true },
    ScaleSnap = { 0, 1 },
    OffsetSnap = { 0, 4096 },
    RotationSnap = { 0, 360 },
    TimelineSnap = { 0, 3600, true },
    ShiftMultiplier = { 1, 100, true },
    ShiftRotationSnap = { 1, 360, true },
    Duration = { 0.1, 3600 },
    Speed = { 0, 4 },
    Burst = { 0, 10000, true }
}
local function settingsFor(rawSaved: unknown, config): Settings
    local settings: Settings = table.clone(defaults)
    settings.Loop = false
    for _, layer in S.AsProject(config).Layers do
        if layer.Enabled ~= false and endless(layer.Config) then
            settings.Loop = true
        end
    end
    const saved: { [string]: unknown } = (if type(rawSaved) == "table" then rawSaved else {}) :: { [string]: unknown }
    for key, limit in limits do
        local n = saved[key]
        local snap = key == "ScaleSnap" or key == "OffsetSnap" or key == "RotationSnap"
        if
            S.Finite(n)
            and (n :: number) >= (limit[1] :: number)
            and (n :: number) <= (limit[2] :: number)
            and (not limit[3] or (n :: number) % 1 == 0)
            and (not snap or n == 0 or (n :: number) >= 0.000001)
        then
            settings[key] = n :: number
        end
    end
    -- Upgrade the old overly precise default once, while preserving custom steps and any
    -- fine rotation step deliberately chosen after this update.
    if saved.SnapVersion ~= 2 and saved.RotationSnap == 0.01 then
        settings.RotationSnap = 1
    end
    if saved.OriginUnits == "Offset" then
        settings.OriginUnits = "Offset"
    end
    if saved.GridMode == "Square pixels" then
        settings.GridMode = "Square pixels"
    end
    -- Preserve a previous custom pixel step while introducing Scale snapping.
    if
        saved.OffsetSnap == nil
        and S.Finite(saved.OriginSnap)
        and (saved.OriginSnap :: number) >= 0.000001
        and (saved.OriginSnap :: number) <= 4096
    then
        settings.OffsetSnap = saved.OriginSnap :: number
    end
    for _, key in { "Loop", "Guides", "Grid", "Enabled" } do
        local value = saved[key]
        if type(value) == "boolean" then
            settings[key] = value
        end
    end
    if type(saved.Background) == "string" then
        local ok, color = pcall(W.ParseHex, saved.Background)
        if ok then
            settings.Background = color
        end
    end
    local editor: EditorSettings = S.WithPreview(config, saved).Editor
    settings.Width = editor.CanvasSize.X
    settings.Height = editor.CanvasSize.Y
    settings.Duration = editor.PreviewDuration
    settings.Background = editor.BackgroundColor
    settings.BackgroundTransparency = editor.BackgroundTransparency
    settings.Guides = editor.Guides
    settings.Grid = editor.Grid
    return settings
end
function Preview.new(scope: Scope, parent: GuiObject, app, config, savedSession: PreviewSession?)
    const session: PreviewSession = if type(savedSession) == "table" then savedSession else {}
    app.CanvasPresets = Preview.RestoreCanvasPresets(app.Session.CanvasPresets)
    local self: any = setmetatable({
        Project = S.AsProject(config),
        Config = app.Model.Config,
        Settings = settingsFor(session.Settings, config),
        ProjectSettings = S.WithPreview(config).Editor,
        App = app,
        Playing = if type(session.Playing) == "boolean" then session.Playing else true,
        Completed = false,
        Cleared = false,
        ExtraEnd = 0,
        Tick = 0,
        Target = nil,
        Accumulator = 0,
        Pending = nil,
        LayerSeeks = {},
        LayerStarts = {}
    }, Preview)
    local function button(text: string, x: number, w: number, action: () -> ()): (TextButton, GuiObject)
        return W.IconButton(scope, parent, text, text, action, {
            Position = UDim2.fromOffset(x, 8),
            Size = UDim2.fromOffset(w, 30)
        })
    end
    local play, playIcon = button("Pause", 0, 68, function()
        self:Toggle()
    end)
    button("Replay", 74, 74, function()
        self:Replay()
    end)
    button("Emit", 154, 60, function()
        app:Try(function()
            self:Emit()
        end)
    end)
    button("Clear", 220, 64, function()
        self:Clear()
    end)
    button("Options", 290, 82, function()
        self:Options(app)
    end)
    button("Fit", 378, 54, function()
        self.Settings.Zoom = 1
        self.Settings.PanX = 0
        self.Settings.PanY = 0
        self.Layout()
        app:Touch()
    end)
    local holder: GuiObject = W.Frame(scope, parent, {
        Name = "CanvasViewport",
        Position = UDim2.fromOffset(0, 48),
        Size = UDim2.new(1, 0, 1, -156),
        BackgroundTransparency = 0,
        BackgroundColor3 = C.Background,
        ClipsDescendants = true,
        Active = true
    })
    W.Corner(scope, holder, W.Metrics.PanelRadius)
    local canvas: GuiObject = W.Frame(scope, holder, {
        Name = "EffectCanvas",
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromOffset(640, 360),
        BackgroundTransparency = self.Settings.BackgroundTransparency,
        BackgroundColor3 = self.Settings.Background,
        ClipsDescendants = app.Model.Project.Clip == true
    })
    local uiScale = scope:New "UIScale" { Parent = canvas } :: UIScale
    local grid: GuiObject = W.Frame(scope, canvas, { Name = "Grid", ClipsDescendants = true })
    local gridReadout: TextLabel = W.Text(scope, holder, "", {
        Name = "GridReadout",
        AnchorPoint = Vector2.new(1, 0),
        Position = UDim2.new(1, -10, 0, 8),
        Size = UDim2.fromOffset(240, 26),
        TextSize = 11,
        TextColor3 = C.Muted,
        TextXAlignment = Enum.TextXAlignment.Right,
        TextTruncate = Enum.TextTruncate.AtEnd,
        BackgroundTransparency = 0.1,
        BackgroundColor3 = C.Panel,
        ZIndex = 13000,
        Active = false
    })
    W.Corner(scope, gridReadout, W.Metrics.ControlRadius)
    scope:New "UIPadding" { Parent = gridReadout, PaddingLeft = UDim.new(0, 7), PaddingRight = UDim.new(0, 7) }
    PreviewHandles.tooltip(scope, app, gridReadout, "Grid")
    local gridX: { [number]: GuiObject }, gridY: { [number]: GuiObject } = {}, {}
    local gridSize: Vector2?, gridStepX: number?, gridStepY: number?, gridPixels: number?, gridMode: string?, gridTextSize: number?, gridHolderWidth: number? =
        nil, nil, nil, nil, nil, nil, nil
    local function updateGrid(): ()
        local screenSize = canvas.AbsoluteSize
        gridReadout.Visible = self.Settings.Grid and screenSize.X > 0 and screenSize.Y > 0
        if screenSize.X <= 0 or screenSize.Y <= 0 then
            return
        end
        local scaled = self.Settings.GridMode == "Scale"
        local stepX, stepY, pixelStep
        if scaled then
            local editorScale = math.max(app:Scale(), 0.001)
            stepX, stepY = scaleGridStep(screenSize.X / editorScale), scaleGridStep(screenSize.Y / editorScale)
        else
            pixelStep = self.Settings.GridSize
            -- Keep the previous square-pixel option, with bounded adaptive density.
            while math.max(self.Settings.Width, self.Settings.Height) / pixelStep > 128 do
                pixelStep *= 2
            end
            local pixelScale = math.min(screenSize.X / self.Settings.Width, screenSize.Y / self.Settings.Height)
            local maxStep = math.min(self.Settings.Width, self.Settings.Height) * 0.5
            while pixelStep * pixelScale < 10 and pixelStep * 2 <= maxStep do
                pixelStep *= 2
            end
            stepX, stepY = pixelStep / self.Settings.Width, pixelStep / self.Settings.Height
        end
        if
            gridSize == screenSize
            and gridStepX == stepX
            and gridStepY == stepY
            and gridPixels == pixelStep
            and gridMode == self.Settings.GridMode
            and gridTextSize == gridReadout.TextSize
            and gridHolderWidth == holder.AbsoluteSize.X
        then
            return
        end
        gridSize, gridStepX, gridStepY, gridPixels, gridMode, gridTextSize, gridHolderWidth =
            screenSize, stepX, stepY, pixelStep, self.Settings.GridMode, gridReadout.TextSize, holder.AbsoluteSize.X
        gridReadout.Text = if scaled
            then "Grid  X " .. W.ReadoutNumber(stepX) .. " / Y " .. W.ReadoutNumber(stepY) .. " scale"
            else "Grid  " .. W.ReadoutNumber(pixelStep) .. " px"
        local width = game:GetService("TextService"):GetTextSize(
            gridReadout.Text,
            gridReadout.TextSize,
            gridReadout.Font,
            Vector2.new(1000, 1000)
        ).X + 16
        gridReadout.Size = UDim2.fromOffset(
            math.min(math.ceil(width), math.max(40, holder.AbsoluteSize.X / math.max(app:Scale(), 0.001) - 20)),
            W.ControlHeight(app)
        )
        -- UDim offsets store integers: inverse zoom in an Offset can become 0. Scale
        -- fractions preserve one rendered pixel, including editor scaling.
        local thickness = Vector2.new(1 / math.max(screenSize.X, 1), 1 / math.max(screenSize.Y, 1))
        for axis, pool in { gridX, gridY } do
            local step = if axis == 1 then stepX else stepY
            -- Center both zero axes on the canvas, with equal steps on each side. Layer
            -- origins never move this grid, even when the size is not a multiple of the
            -- spacing.
            local halfCount = math.min(64, math.floor(0.5 / step + 0.000000001))
            local count = halfCount * 2 + 1
            for i = 1, math.max(count, #pool) do
                if not pool[i] then
                    pool[i] = W.Frame(scope, grid, {
                        Name = if axis == 1 then "GridVertical" else "GridHorizontal",
                        AnchorPoint = if axis == 1 then Vector2.new(0.5, 0) else Vector2.new(0, 0.5),
                        BackgroundTransparency = 0.5,
                        BackgroundColor3 = C.Border
                    })
                end
                local line = pool[i]
                line.Visible = i <= count
                if i <= count then
                    local offset = (i - halfCount - 1) * step
                    local location = math.clamp(0.5 + offset, 0, 1)
                    line.Position = if axis == 1 then UDim2.fromScale(location, 0) else UDim2.fromScale(0, location)
                    line.Size = if axis == 1 then UDim2.fromScale(thickness.X, 1) else UDim2.fromScale(1, thickness.Y)
                    W.SetColor(line, "BackgroundColor3", if offset == 0 then C.Muted else C.Border)
                end
            end
        end
    end
    table.insert(scope, gridReadout:GetPropertyChangedSignal("TextSize"):Connect(updateGrid))
    local center: TextLabel = W.Text(scope, canvas, "YOUR EFFECT", {
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromOffset(160, 24),
        TextXAlignment = Enum.TextXAlignment.Center,
        TextSize = 12,
        TextColor3 = C.Border
    })
    self.Rendered = self:RenderProject()
    local layer, emitter = UIParticles(scope, {
        Parent = canvas,
        Config = self.Rendered,
        AutoPlay = false,
        DestroyOnComplete = false,
        ZIndex = 20
    })
    self.Emitter, self.Canvas, self.Layer = emitter, canvas, layer
    -- Keep the guide overlay outside the canvas UIScale so handles and text stay usable
    -- at distant zoom. Coordinates still map to the same canvas.
    local guides: GuiObject =
        W.Frame(scope, holder, { Name = "PathGuides", ZIndex = 12000, AnchorPoint = Vector2.new(0.5, 0.5) })
    local designBounds: GuiObject = W.Frame(scope, guides, { Name = "LayerCanvasBounds", Visible = false })
    W.Stroke(scope, designBounds, { Color = C.Blue, Transparency = 0.45, Thickness = 1 })
    local spread: GuiObject = W.Frame(scope, guides, {
        Name = "SpreadIndicator",
        AnchorPoint = Vector2.new(0.5, 0.5),
        BackgroundTransparency = 1
    })
    local spreadCorner: UICorner = W.Corner(scope, spread, 0)
    W.Stroke(scope, spread, { Color = C.Blue, Transparency = 0.4, Thickness = 1 })
    local origin: TextButton = W.Button(scope, guides, "O", function()
        app:Status("Drag the emitter origin. Path points stay relative to it.")
    end, {
        Name = "OriginHandle",
        AnchorPoint = Vector2.new(0.5, 0.5),
        Size = UDim2.fromOffset(24, 24),
        BackgroundColor3 = C.Accent,
        TextColor3 = C.Background,
        TextSize = 11,
        ZIndex = guides.ZIndex + 6
    })
    local coords = PreviewHandles.coordinates(app, self, canvas)
    local layerDimensions, layerBounds = coords.LayerDimensions, coords.LayerBounds
    PreviewHandles.bindOrigin(scope, app, self, origin, coords)
    -- A small destination marker stays exact; its offset T handle remains draggable even
    -- when the target is directly on top of the origin handle.
    local targetGuide: GuiObject = W.Frame(scope, guides, {
        Name = "TargetGuide",
        Visible = false,
        Size = UDim2.fromOffset(0, 0),
        ZIndex = guides.ZIndex + 12
    })
    local targetLine: GuiObject = W.Line(scope, targetGuide, C.Blue, 1)
    W.SetLine(targetLine, Vector2.new(5, -5), Vector2.new(22, -22), 1)
    local targetMarker: GuiObject = W.Frame(scope, targetGuide, {
        Name = "TargetMarker",
        AnchorPoint = Vector2.new(0.5, 0.5),
        Size = UDim2.fromOffset(14, 14)
    })
    W.Corner(scope, targetMarker, 7)
    W.Stroke(scope, targetMarker, { Color = C.Blue, Thickness = 1 })
    local targetHandle: TextButton = W.Button(scope, targetGuide, "T", function()
        app:Status("Target is relative to Origin. Use Target.Progress to control arrival.")
    end, {
        Name = "TargetHandle",
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromOffset(22, -22),
        Size = UDim2.fromOffset(22, 22),
        BackgroundColor3 = C.Blue,
        TextColor3 = C.Background,
        TextSize = 11,
        ZIndex = targetGuide.ZIndex + 3
    })
    PreviewHandles.bindTarget(scope, app, targetHandle, coords)
    local spreadHandles: { SpreadHandle } = PreviewHandles.spreadHandles(scope, app, guides, coords)
    local pathIndicators: GuiObject = W.Frame(scope, guides, { Name = "PathIndicators" })
    local rotationGuide: GuiObject =
        W.Frame(scope, guides, { Name = "RotationGuide", Visible = false, ZIndex = guides.ZIndex + 18 })
    local rotationLine: GuiObject = W.Line(scope, rotationGuide, C.Accent, 1)
    local rotationHandle: TextButton = W.Button(scope, rotationGuide, "R", function()
        app:Status("Drag R around the origin to set Rotation. Options > Rotation snap step controls snapping.")
    end, {
        Name = "RotationHandle",
        AnchorPoint = Vector2.new(0.5, 0.5),
        Size = UDim2.fromOffset(24, 24),
        BackgroundColor3 = C.Accent,
        TextColor3 = C.Background,
        TextSize = 12,
        ZIndex = guides.ZIndex + 20
    })
    local rotationCorner = rotationHandle:FindFirstChildOfClass("UICorner") :: UICorner
    rotationCorner.CornerRadius = UDim.new(0, 12)
    PreviewHandles.bindRotation(scope, app, rotationHandle, origin)
    local pathScope: Scope? = nil
    local pointHandles = {}
    local pathLines = {}
    local handleLines = {}
    local lastCount = -1
    local function toCanvas(v: Vector2): Vector2
        local cfg = app.Model.Config
        local o = S.Get(cfg, "Origin")
        local dimensions = layerDimensions()
        local x, y = o.X.Scale + o.X.Offset / dimensions.X, o.Y.Scale + o.Y.Offset / dimensions.Y
        if (cfg.Space or "Offset") == "Scale" then
            return Vector2.new(x + v.X, y + v.Y)
        end
        return Vector2.new(x + v.X / dimensions.X, y + v.Y / dimensions.Y)
    end
    local function pathPoint(points: { Vector2 }, kind: string?, t: number): Vector2
        local n = #points
        if kind == "Polyline" or n == 2 then
            local s = math.min(math.floor(t * (n - 1)), n - 2)
            return points[s + 1]:Lerp(points[s + 2], t * (n - 1) - s)
        elseif n == 3 then
            local u = 1 - t
            return points[1] * (u * u) + points[2] * (2 * u * t) + points[3] * (t * t)
        else
            local count = (n - 1) / 3
            local seg = math.min(math.floor(t * count), count - 1)
            local f = t * count - seg
            local u = 1 - f
            local k = seg * 3 + 1
            return points[k] * (u ^ 3)
                + points[k + 1] * (3 * u * u * f)
                + points[k + 2] * (3 * u * f * f)
                + points[k + 3] * (f ^ 3)
        end
    end
    function self.UpdateGuides()
        updateGrid()
        guides.Visible = self.Settings.Guides and app.Model:SelectionCount() == 1 and not app.Model:IsLocked()
        grid.Visible = self.Settings.Grid
        canvas.ClipsDescendants = app.Model.Project.Clip == true
        guides.Position = canvas.Position
        -- Scale fractions avoid integer-offset rounding between the two layers.
        local _, screenSize = layerBounds()
        guides.Size = UDim2.fromScale(
            screenSize.X / math.max(holder.AbsoluteSize.X, 1),
            screenSize.Y / math.max(holder.AbsoluteSize.Y, 1)
        )
        canvas.BackgroundColor3 = self.Settings.Background
        canvas.BackgroundTransparency = self.Settings.BackgroundTransparency
        local cfg = app.Model.Config
        local points = if cfg.Path then cfg.Path.Points else {}
        local at = toCanvas(Vector2.zero)
        local open: { [string]: boolean } = app.InspectorOpenSections or {}
        designBounds.Visible = cfg.CanvasSize ~= nil and open["Layer canvas"] == true
        rotationGuide.Visible = open.Rotation == true
        local rotation = S.Get(cfg, "Rotation")
        local angle =
            math.rad(if typeof(rotation) == "NumberRange" then (rotation.Min + rotation.Max) * 0.5 else rotation)
        local imageSize = S.Get(cfg, "Size")
        local radius = math.clamp(
            (imageSize.X.Scale + imageSize.X.Offset / layerDimensions().X) * screenSize.X * 0.5 + 24,
            48,
            180
        )
        local endPoint = at
            + Vector2.new(
                math.cos(angle) * radius / math.max(guides.AbsoluteSize.X, 1),
                math.sin(angle) * radius / math.max(guides.AbsoluteSize.Y, 1)
            )
        rotationHandle.Position = UDim2.fromScale(endPoint.X, endPoint.Y)
        W.SetNormalLine(rotationLine, at, endPoint, guides, 1)
        origin.Visible = open["Origin & shape"] == true
        pathIndicators.Visible = open.Path == true and cfg.Path ~= nil
        origin.Position = UDim2.fromScale(at.X, at.Y)
        spread.Position = origin.Position
        targetGuide.Visible = open.Target == true and cfg.Target ~= nil
        if cfg.Target then
            local destination = toCanvas(S.Get(cfg, "Target.Position"))
            targetGuide.Position = UDim2.fromScale(destination.X, destination.Y)
        end
        local size = S.Get(cfg, "Spread")
        local scaled = (cfg.Space or "Offset") == "Scale"
        spread.Size = if scaled
            then UDim2.fromScale(size.X, size.Y)
            else UDim2.fromScale(size.X / layerDimensions().X, size.Y / layerDimensions().Y)
        spread.Visible = origin.Visible and S.Get(cfg, "SpawnShape") ~= "Point"
        local shape = S.Get(cfg, "SpawnShape")
        spreadCorner.CornerRadius = UDim.new(if shape == "Box" or shape == "BoxEdge" then 0 else 0.5, 0)
        local dimensions = layerDimensions()
        local half = (if scaled then size * dimensions else size) * 0.5
        -- Keep collapsed/zero-size regions draggable, clear of the origin button.
        local grip = Vector2.new(
            math.max(half.X, 22 * app:Scale() * dimensions.X / math.max(screenSize.X, 1)),
            math.max(half.Y, 22 * app:Scale() * dimensions.Y / math.max(screenSize.Y, 1))
        )
        for _, handle in spreadHandles do
            handle.Gui.Visible = spread.Visible
            handle.Gui.Position =
                UDim2.fromScale(at.X + handle.X * grip.X / dimensions.X, at.Y + handle.Y * grip.Y / dimensions.Y)
        end
        if #points ~= lastCount then
            if pathScope then
                Fusion.doCleanup(pathScope)
            end
            pathScope = Fusion.innerScope(scope)
            pointHandles = {}
            pathLines = {}
            handleLines = {}
            lastCount = #points
            if #points > 0 then
                for i = 1, 96 do
                    pathLines[i] = W.Line(pathScope, pathIndicators, C.Accent, 2)
                end
                for i = 1, #points - 1 do
                    handleLines[i] = W.Line(pathScope, pathIndicators, C.Border, 1)
                end
                for i = 1, #points do
                    local point = W.Button(pathScope, pathIndicators, tostring(i), function()
                        app:Status("Path point " .. i .. "; edit coordinates in Path.Points")
                    end, {
                        Name = "PathPoint" .. i,
                        AnchorPoint = Vector2.new(0.5, 0.5),
                        Size = UDim2.fromOffset(22, 22),
                        BackgroundColor3 = C.Blue,
                        TextColor3 = C.Background,
                        TextSize = 10,
                        ZIndex = guides.ZIndex + 10
                    })
                    pointHandles[i] = point
                    PreviewHandles.bindPathPoint(pathScope, app, point, i, coords)
                end
            end
        end
        if #points > 0 then
            for i, v in points do
                local point = toCanvas(v)
                pointHandles[i].Position = UDim2.fromScale(point.X, point.Y)
                if i < #points then
                    W.SetNormalLine(handleLines[i], point, toCanvas(points[i + 1]), guides, 1)
                end
            end
            for i = 1, 96 do
                W.SetNormalLine(
                    pathLines[i],
                    toCanvas(pathPoint(points, cfg.Path.Kind, (i - 1) / 96)),
                    toCanvas(pathPoint(points, cfg.Path.Kind, i / 96)),
                    guides,
                    2
                )
            end
        end
    end
    function self.Layout()
        PreviewHandles.layout(self, app, canvas, holder, uiScale)
    end
    local function canNavigate(point)
        return app.Alive
            and not app.ModalScope
            and not app.DropdownScope
            and not app.Hub.Drag
            and W.Contains(holder, point)
    end
    table.insert(
        scope,
        holder.InputBegan:Connect(function(event)
            local kind = event.UserInputType
            if
                kind ~= Enum.UserInputType.MouseButton1
                and kind ~= Enum.UserInputType.MouseButton2
                and kind ~= Enum.UserInputType.MouseButton3
                and kind ~= Enum.UserInputType.Touch
            then
                return
            end
            local start = Vector2.new(event.Position.X, event.Position.Y)
            if not canNavigate(start) then
                return
            end
            if kind == Enum.UserInputType.MouseButton1 or kind == Enum.UserInputType.Touch then
                -- Input can reach overlapping ancestors in either order. Give every
                -- visible editing handle priority before starting a background pan.
                if
                    W.Contains(origin, start)
                    or W.Contains(targetHandle, start)
                    or W.Contains(rotationHandle, start)
                then
                    return
                end
                for _, handle in spreadHandles do
                    if W.Contains(handle.Gui, start) then
                        return
                    end
                end
                for _, point in pointHandles do
                    if W.Contains(point, start) then
                        return
                    end
                end
            end
            local pan = Vector2.new(self.Settings.PanX, self.Settings.PanY)
            local moved = false
            app:HideTooltip()
            app.Hub:Start(event, function(p: Vector2)
                if (p - start).Magnitude >= 4 * math.max(app:Scale(), 0.001) then
                    moved = true
                end
                if not moved then
                    return
                end
                local nextPan = pan + (p - start) / math.max(app:Scale(), 0.001)
                local step = W.PixelSnapStep(W.DragStep(app, "OffsetSnap"))
                self.Settings.PanX = if p.X == start.X then pan.X else W.SnapNumber(nextPan.X, step, -1000000, 1000000)
                self.Settings.PanY = if p.Y == start.Y then pan.Y else W.SnapNumber(nextPan.Y, step, -1000000, 1000000)
                canvas.Position = UDim2.new(0.5, self.Settings.PanX, 0.5, self.Settings.PanY)
                guides.Position = canvas.Position
                app:MarkSessionDirty()
                app:ShowDragReadout(
                    "Canvas pan (px)",
                    "X: " .. W.ReadoutNumber(self.Settings.PanX) .. "   Y: " .. W.ReadoutNumber(self.Settings.PanY)
                )
            end, function(cancelled)
                if
                    not cancelled
                    and not moved
                    and (kind == Enum.UserInputType.MouseButton1 or kind == Enum.UserInputType.Touch)
                then
                    app:ClearLayerSelection()
                end
                app:MarkSessionDirty()
            end)
        end)
    )
    local function zoomAt(x: number, y: number, direction: number)
        local p = Vector2.new(x, y)
        if not canNavigate(p) then
            return
        end
        local old = self.Settings.Zoom
        local zoom = math.clamp(old * 1.15 ^ direction, limits.Zoom[1] :: number, limits.Zoom[2] :: number)
        if zoom == old then
            return
        end
        local center = canvas.AbsolutePosition + canvas.AbsoluteSize * 0.5
        local newCenter = p + (center - p) * (zoom / old)
        local pan = (newCenter - holder.AbsolutePosition - holder.AbsoluteSize * 0.5) / math.max(app:Scale(), 0.001)
        self.Settings.Zoom = zoom
        self.Settings.PanX = math.clamp(pan.X, -1000000, 1000000)
        self.Settings.PanY = math.clamp(pan.Y, -1000000, 1000000)
        self.Layout()
        app:MarkSessionDirty()
    end
    -- GuiObject wheel events supply widget-local mouse coordinates, including inside UI
    -- Labs. Do not also subscribe to InputChanged and zoom twice.
    table.insert(
        scope,
        holder.MouseWheelForward:Connect(function(x, y)
            zoomAt(x, y, 1)
        end)
    )
    table.insert(
        scope,
        holder.MouseWheelBackward:Connect(function(x, y)
            zoomAt(x, y, -1)
        end)
    )
    table.insert(scope, holder:GetPropertyChangedSignal("AbsoluteSize"):Connect(self.Layout))
    -- Native layout can settle after Layout() returns, including on story mount.
    table.insert(scope, canvas:GetPropertyChangedSignal("AbsoluteSize"):Connect(self.UpdateGuides))
    local footer = W.Frame(scope, parent, {
        Name = "PreviewFooter",
        AnchorPoint = Vector2.new(0, 1),
        Position = UDim2.fromScale(0, 1),
        Size = UDim2.new(1, 0, 0, 108)
    })
    local timeline = W.Frame(scope, footer, { Name = "PreviewTimeline", Size = UDim2.new(1, 0, 0, 16), Active = true })
    W.Frame(scope, timeline, {
        Position = UDim2.fromScale(0, 0.4),
        Size = UDim2.new(1, 0, 0, 4),
        BackgroundTransparency = 0,
        BackgroundColor3 = C.Border
    })
    local fill = W.Frame(scope, timeline, {
        Position = UDim2.fromScale(0, 0.4),
        Size = UDim2.new(0, 0, 0, 4),
        BackgroundTransparency = 0,
        BackgroundColor3 = C.Accent
    })
    local head = W.Frame(scope, timeline, {
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0, 0.5),
        Size = UDim2.fromOffset(10, 14),
        BackgroundTransparency = 0,
        BackgroundColor3 = C.Accent
    })
    W.Corner(scope, head, 3)
    W.Drag(
        scope,
        timeline,
        app,
        function(p: Vector2)
            self.Playing = false
            local ticks = math.clamp((p.X - timeline.AbsolutePosition.X) / timeline.AbsoluteSize.X, 0, 1)
                * self:GetDuration()
                / STEP
            local target = W.SnapNumber(
                ticks,
                math.max(1, W.DragStep(app, "TimelineSnap")),
                0,
                math.ceil(self:GetDuration() / STEP)
            )
            self:Seek(target * STEP)
            app:Touch()
        end,
        nil,
        function()
            local frame = self.Target or self.Tick
            return "Preview time",
                W.ReadoutNumber(W.SnapNumber(frame * STEP, 0.01), 0.01)
                    .. " / "
                    .. W.ReadoutNumber(self:GetDuration())
                    .. " s\nFrame: "
                    .. frame
        end
    )
    -- Compact groups size their inputs to the displayed text and keep suffixes inside the
    -- input border. Groups wrap when the side panels grow wider.
    local bottomBoxes: { [string]: TextBox } = {}
    local groups: { GuiObject } = {}
    local contentWidths: { [GuiObject]: number } = {}
    local layoutFooter: (() -> ())?
    local controlHeight = W.ControlHeight(app)
    local textService = game:GetService("TextService")
    local measuredWidths: { [TextLabel | TextButton | TextBox]: { Text: string, Size: number, Font: Enum.Font, Width: number } } =
        {}
    local function widthOf(gui: TextLabel | TextButton | TextBox, text: string?): number
        text = text or gui.Text
        local saved = measuredWidths[gui]
        if saved and saved.Text == text and saved.Size == gui.TextSize and saved.Font == gui.Font then
            return saved.Width
        end
        local width = math.ceil(textService:GetTextSize(text, gui.TextSize, gui.Font, Vector2.new(10000, 1000)).X)
        -- Retain just the latest measurement per control, even during typing.
        measuredWidths[gui] = { Text = text, Size = gui.TextSize, Font = gui.Font, Width = width }
        return width
    end
    local function valueText(key: string): string
        return if key == "Time"
            then string.format("%.2f", (self.Target or self.Tick) * STEP)
            else W.ReadoutNumber(self.Settings[key])
    end
    local function group(name: string): GuiObject
        local frame = W.Frame(scope, footer, { Name = "Readout" .. name, Size = UDim2.fromOffset(0, 30) })
        groups[#groups + 1] = frame
        return frame
    end
    local function caption(parent: GuiObject, text: string, help: string): TextLabel
        local label =
            W.Text(scope, parent, text, { Size = UDim2.fromOffset(0, 30), TextColor3 = C.Text, TextSize = 11 })
        app:BindTooltip(scope, label, text, help)
        return label
    end
    local fieldContext: PreviewHandles.FieldContext = {
        BottomBoxes = bottomBoxes,
        Limits = limits,
        ValueText = valueText,
        LayoutFooter = function()
            return layoutFooter
        end
    }
    local function field(parent: GuiObject, key: string, help: string, unit: string?): TextBox
        return PreviewHandles.field(scope, app, self, parent, key, help, unit, fieldContext)
    end
    local timeGroup = group("Time")
    local timeHelp = "Click the bordered value to type a time in seconds. Seeking pauses playback."
    local timeLabel = caption(timeGroup, "Time", timeHelp)
    local timeBox = field(timeGroup, "Time", timeHelp, "s")
    local durationGroup = group("Duration")
    local durationHelp =
        "Project preview duration in seconds, saved with this project. Continuous and held effects loop at this boundary. Finite layers and extra bursts may run longer to finish safely. Does not change runtime emission or lifetime."
    local durationLabel = caption(durationGroup, "Duration", durationHelp)
    local durationBox = field(durationGroup, "Duration", durationHelp, "s")
    local speedGroup = group("Speed")
    local speedLabel =
        caption(speedGroup, "Speed", "Preview speed multiplier, from 0 to 4. Does not change the exported project.")
    local speedBox = field(speedGroup, "Speed", "Click to type the preview speed multiplier, from 0 to 4.", "x")
    local canvasGroup = group("Canvas")
    local canvasLabel = caption(
        canvasGroup,
        "Canvas",
        "Resize the preview parent to test responsive layouts. Each dimension supports 32 to 4096. Locked layer design sizes stay unchanged; configure them under Properties > Layer canvas."
    )
    local widthBox = field(canvasGroup, "Width", "Canvas width in pixels, from 32 to 4096.")
    local cross = W.Text(scope, canvasGroup, "x", { Size = UDim2.fromOffset(12, 30), TextColor3 = C.Muted })
    local heightBox = field(canvasGroup, "Height", "Canvas height in pixels, from 32 to 4096.")
    local canvasPresets = W.Button(scope, canvasGroup, "", function()
        self:CanvasPresets()
    end, { Name = "CanvasPresets", Size = UDim2.fromOffset(28, 28) })
    W.Icon(scope, canvasPresets, "Chevron", C.Text, { Rotation = 90, Size = UDim2.fromOffset(14, 14) })
    PreviewHandles.tooltip(scope, app, canvasPresets, "CanvasPresets")
    local loopGroup = group("Loop")
    local loop, loopIcon = W.IconButton(scope, loopGroup, "Loop", "Loop", function()
        self.Settings.Loop = not self.Settings.Loop
        app:Touch()
    end, { Name = "PreviewLoop", Size = UDim2.fromOffset(74, 30) })
    PreviewHandles.tooltip(scope, app, loop, "Loop")
    W.Watch(scope, app.Revision, function()
        W.SetColor(loop, "TextColor3", if self.Settings.Loop then C.Accent else C.Muted)
        W.SetIcon(loopIcon, "Loop", self.Settings.Loop)
    end)
    local stats = W.Text(scope, footer, "", {
        Name = "PreviewStats",
        TextColor3 = C.Muted,
        TextSize = 11,
        TextTruncate = Enum.TextTruncate.AtEnd
    })
    local slider, refreshZoom = W.Slider(scope, footer, app, function()
        return self.Settings.Zoom
    end, function(n: number)
        self.Settings.Zoom = n
        self.Layout()
        app:MarkSessionDirty()
    end, { Name = "ZoomSlider", Size = UDim2.fromOffset(326, 28) }, {
        Label = "Zoom",
        Min = 0.1,
        Max = 4,
        Step = 0.01,
        InputName = "BottomZoom",
        ValueScale = 100,
        Unit = "%",
        Format = function(n: number)
            return string.format("%.2f", n * 100):gsub("0+$", ""):gsub("%.$", "")
        end,
        Help = "Type a zoom percentage from 10 to 400, or drag the slider. Hold Shift for larger slider steps (10 percentage points by default). 100% is Fit. The mouse wheel zooms around the pointer; Fit resets zoom and pan."
    })
    self.RefreshZoom = refreshZoom
    local function place(gui: GuiObject, x: number, width: number): number
        gui.Position = UDim2.fromOffset(x, 0)
        gui.Size = UDim2.fromOffset(width, controlHeight)
        return x + width
    end
    local function inputWidth(box: TextBox, minimum: number?, text: string?): number
        local unit = box:FindFirstChild("InputUnit")
        return math.clamp(
            widthOf(box, text) + 14 + (if unit then widthOf(unit :: TextLabel) + 4 else 0),
            minimum or 40,
            112
        )
    end
    layoutFooter = function()
        controlHeight = W.ControlHeight(app)
        local width = math.max(420, parent.AbsoluteSize.X / math.max(app:Scale(), 0.001))
        local clockSample = if timeBox:IsFocused()
            then timeBox.Text
            else (string.format("%.2f", self:GetDuration()):gsub("%d", "8"))
        local x = place(timeLabel, 0, widthOf(timeLabel)) + 6
        x = place(timeBox, x, inputWidth(timeBox, 62, clockSample)) + 5
        contentWidths[timeGroup] = x - 5
        x = place(durationLabel, 0, widthOf(durationLabel)) + 6
        contentWidths[durationGroup] = place(durationBox, x, inputWidth(durationBox, 54))
        x = place(speedLabel, 0, widthOf(speedLabel)) + 6
        contentWidths[speedGroup] = place(speedBox, x, inputWidth(speedBox))
        x = place(canvasLabel, 0, widthOf(canvasLabel)) + 6
        x = place(widthBox, x, inputWidth(widthBox, 44)) + 4
        x = place(cross, x, widthOf(cross)) + 4
        x = place(heightBox, x, inputWidth(heightBox, 44)) + 6
        contentWidths[canvasGroup] = place(canvasPresets, x, 26)
        contentWidths[loopGroup] = math.max(72, widthOf(loop) + 30)
        loop.Size = UDim2.fromOffset(contentWidths[loopGroup], controlHeight)
        local y = 20
        x = 0
        for _, item in groups do
            local w = contentWidths[item]
            if x > 0 and x + w > width then
                x = 0
                y += controlHeight + 8
            end
            item.Position = UDim2.fromOffset(x, y)
            item.Size = UDim2.fromOffset(w, controlHeight)
            x += w + 12
        end
        y += controlHeight + 8
        local zoomWidth = math.min(326, width * 0.57)
        slider.Position = UDim2.new(1, -zoomWidth, 0, y)
        slider.Size = UDim2.fromOffset(zoomWidth, controlHeight)
        stats.Position = UDim2.fromOffset(0, y)
        stats.Size = UDim2.new(1, -zoomWidth - 16, 0, controlHeight)
        local height = y + controlHeight + 4
        footer.Size = UDim2.new(1, 0, 0, height)
        holder.Size = UDim2.new(1, 0, 1, -height - 56)
    end
    table.insert(scope, parent:GetPropertyChangedSignal("AbsoluteSize"):Connect(layoutFooter))
    W.Watch(scope, app.Revision, layoutFooter)
    local statsTimer = 0
    local lastClock = os.clock()
    table.insert(
        scope,
        RunService.Heartbeat:Connect(function(dt)
            if not app.Alive then
                return
            end
            local now = os.clock()
            if dt <= 0 then
                dt = now - lastClock
            end
            lastClock = now
            self:FlushPending()
            self:UpdateLayerSeeks()
            if self.Target then
                self.Target = math.min(self.Target, self:EndTick())
                local direct = true
                for _, entry in self.Rendered.Layers do
                    if
                        entry.Enabled ~= false
                        and entry.Config.EmissionMode ~= "Burst"
                        and (entry.Config.Rate or 8) > 0
                    then
                        direct = false
                        break
                    end
                end
                for _ = 1, 16 do
                    if self.Tick >= self.Target then
                        self.Target = nil
                        break
                    end
                    local ticks = if direct then math.min(self.Target - self.Tick, 3600) else 1
                    self:Step(ticks * STEP)
                    self.Tick += ticks
                end
                if self.Target and self.Tick >= self.Target then
                    self.Target = nil
                end
                self.Completed = self.Emitter:IsComplete()
                if not self.Target and (self.Completed or self:AtEnd()) and not self.Settings.Loop then
                    self.Playing = false
                end
            elseif self.Playing then
                self.Accumulator = math.min(self.Accumulator + math.min(dt, 0.25) * self.Settings.Speed, 0.25)
                for _ = 1, 16 do
                    if self.Accumulator < STEP then
                        break
                    end
                    self.Accumulator -= STEP
                    if self.Completed or self:AtEnd() then
                        if self.Settings.Loop then
                            self:Reset()
                        else
                            self.Playing = false
                            break
                        end
                    end
                    self:Step(STEP)
                    self.Tick += 1
                    self.Completed = self.Emitter:IsComplete()
                    if self:AtEnd() then
                        -- Restart at the fixed boundary. Never stop emission early to
                        -- drain.
                        if self.Settings.Loop then
                            self:Reset()
                        else
                            self.Playing = false
                            self.Accumulator = 0
                        end
                        break
                    elseif self.Completed and not self.Settings.Loop then
                        self.Playing = false
                        break
                    end
                end
            end
            local duration = self:GetDuration()
            local progress = if self.Completed
                    and not self.Target
                    and not self.Cleared
                then 1
                else math.clamp((self.Target or self.Tick) * STEP / duration, 0, 1)
            head.Position = UDim2.fromScale(progress, 0.5)
            fill.Size = UDim2.new(progress, 0, 0, 4)
            play.Text = if self.Playing then "Pause" else "Play"
            W.SetIcon(playIcon, if self.Playing then "Pause" else "Play")
            app:TickTooltip(dt)
            if app.TickLayerDrag then
                app:TickLayerDrag(dt)
            end
            statsTimer += dt
            if statsTimer >= 0.1 then
                statsTimer = 0
                local s = self.Emitter:GetStats()
                for key, box in bottomBoxes do
                    if not box:IsFocused() then
                        local text = valueText(key)
                        if box.Text ~= text then
                            box.Text = text
                        end
                    end
                end
                stats.Text = string.format(
                    "%d alive / %d pooled / %d capacity / %d dropped%s",
                    s.Alive,
                    s.Pooled,
                    s.Capacity,
                    s.Dropped,
                    if self.Target
                        then " / Seeking"
                        else if next(self.LayerSeeks)
                            then " / Updating layer"
                            else if self.Completed then " / Complete" else ""
                )
                center.Visible = s.Alive == 0
            end
        end)
    )
    self.Layout()
    self:Reset()
    if session.Cleared == true then
        self:Clear()
    elseif S.Finite(session.Time) and (session.Time :: number) > 0 then
        self:Seek(session.Time :: number)
    end
    return self
end
function Preview:RenderProject()
    local project = S.Clone(self.Project)
    local solo = self.App.SoloId
    for _, entry in project.Layers do
        if solo and entry.Id ~= solo then
            entry.Enabled = false
        end
    end
    return project
end
function Preview:GetDuration()
    local duration = math.max(STEP, self.ExtraEnd)
    for _, entry in (self.Rendered or self.Project).Layers do
        if entry.Enabled == false then
            continue
        end
        local config = entry.Config
        local life = config.Lifetime or 1
        local maxLife = if typeof(life) == "NumberRange" then life.Max else life
        local mode = config.EmissionMode or "Continuous"
        if endless(config) then
            duration = math.max(duration, self.Settings.Duration)
            continue
        end
        local window = if mode == "Burst" then 0 else (config.EmissionDuration or 1)
        local skipped = if mode == "Continuous" then 0 else (config.StartTime or 0)
        duration = math.max(duration, (self.LayerStarts[entry.Id] or 0) + window + maxLife - skipped)
    end
    return duration
end
function Preview:EndTick()
    return math.max(1, math.ceil(self:GetDuration() / STEP - 0.000001))
end
function Preview:AtEnd()
    return self:HasEndless() and self.Tick >= self:EndTick()
end
function Preview:HasEndless()
    for _, entry in (self.Rendered or self.Project).Layers do
        if entry.Enabled ~= false and endless(entry.Config) then
            return true
        end
    end
    return false
end
function Preview:Step(seconds)
    if next(self.LayerSeeks) == nil then
        self.Emitter:Step(seconds)
        return
    end
    for _, entry in self.Rendered.Layers do
        local control = self.Emitter:GetLayer(entry.Id)
        if control then
            local job = self.LayerSeeks[entry.Id]
            if job then
                job.Target += math.round(seconds / STEP)
            else
                control:Step(seconds)
            end
        end
    end
    self.Emitter:Step(0) -- Update composite completion without advancing unaffected clocks twice.
end
function Preview:Snapshot()
    local settings = table.clone(self.Settings)
    settings.Background = W.Hex(settings.Background)
    settings.Width = nil
    settings.Height = nil
    settings.Duration = nil
    settings.Background = nil
    settings.BackgroundTransparency = nil
    settings.Guides = nil
    settings.Grid = nil -- Project.Editor owns these.
    return {
        Settings = settings,
        Time = if self.Pending and self.Pending.Reset then 0 else (self.Target or self.Tick) * STEP,
        Playing = self.Playing,
        Cleared = self.Cleared
    }
end
function Preview:Reset()
    if self.Pending then
        self.Project = self.Pending.Config
        self.Pending = nil
        local rendered = self:RenderProject()
        self.Emitter:SetConfig(rendered, false)
        self.Rendered = rendered
    end
    self.Config = self.App.Model.Config
    table.clear(self.LayerSeeks)
    table.clear(self.LayerStarts)
    -- Play already resets clocks, seeds and the particle pool. Recompiling the same
    -- project at every loop/seek/replay adds a synchronous spike per layer.
    self.Emitter:SetEnabled(self.Settings.Enabled)
    self.Emitter:Play()
    self.Tick = 0
    self.Target = nil
    self.Accumulator = 0
    self.Completed = self.Emitter:IsComplete()
    self.Cleared = false
    self.ExtraEnd = 0
end
function Preview:Replay()
    self:Reset()
    self.Playing = true
    self.App:Touch()
end
function Preview:Toggle()
    if self.Completed or self.Cleared or self:AtEnd() then
        self:Replay()
    else
        self.Playing = not self.Playing
        self.App:Touch()
    end
end
function Preview:Emit()
    self:FlushPending()
    local layers = self.App.Model:SelectedLayers()
    if #layers == 0 then
        layers = self.Project.Layers
    end
    for _, layer in layers do
        self.Emitter:Emit(self.Settings.Burst, layer.Id)
        local life = layer.Config.Lifetime or 1
        self.ExtraEnd =
            math.max(self.ExtraEnd, self.Tick * STEP + (if typeof(life) == "NumberRange" then life.Max else life))
    end
    self.Completed = false
    self.Cleared = false
    self.Playing = true
    self.App:Touch()
end
function Preview:Clear()
    if self.Pending then
        self:Reset()
    end
    self.Emitter:Stop()
    self.Emitter:Clear()
    self.Emitter:Step(0)
    self.Playing = false
    self.Completed = true
    self.Cleared = true
    self.Tick = 0
    self.Target = nil
    self.Accumulator = 0
    self.ExtraEnd = 0
    self.App:Touch()
end
function Preview:Seek(seconds)
    local tick = math.min(self:EndTick(), math.round(math.clamp(seconds, 0, self:GetDuration()) / STEP))
    self.Cleared = false
    if self.Target and tick >= self.Tick then
        self.Target = tick
        return
    end
    if tick < self.Tick or self.Completed then
        self:Reset()
    end
    self.Target = tick
end
function Preview:Select()
    self.Config = self.App.Model.Config
    self.UpdateGuides()
end
function Preview:Apply(config, reset)
    reset = reset or (self.Pending and self.Pending.Reset) == true
    if reset then
        local persistent = false
        for _, entry in config.Layers do
            if entry.Enabled ~= false and endless(entry.Config) then
                persistent = true
            end
        end
        if not persistent then
            self.Settings.Loop = false
        end
    end
    self.Config = self.App.Model.Config
    self.Pending = { Config = config, Reset = reset }
    self.UpdateGuides()
end

function Preview:FlushPending()
    local pending = self.Pending
    if not pending then
        return
    end
    if pending.Reset then
        self:Reset()
        return
    end
    local previous = {}
    for _, entry in self.Rendered.Layers do
        previous[entry.Id] = entry
    end
    self.Project = pending.Config
    self.Pending = nil
    local rendered = self:RenderProject()
    local changed = {}
    local targets = {}
    for _, entry in rendered.Layers do
        if entry.Enabled == false then
            continue
        end
        local old = previous[entry.Id]
        local control = self.Emitter:GetLayer(entry.Id)
        if not control or not old or simulationSource(old.Config) ~= simulationSource(entry.Config) then
            changed[entry.Id] = true
            local job = self.LayerSeeks[entry.Id]
            local time = if job
                then job.Target * STEP
                else if control and old
                    then math.max(0, control:GetStats().Elapsed - (old.Config.StartTime or 0))
                    else 0
            if old and (old.Config.EmissionMode or "Continuous") ~= (entry.Config.EmissionMode or "Continuous") then
                time = 0
            end
            targets[entry.Id] = math.round(time / STEP)
        end
    end
    self.Emitter:SetConfig(rendered, changed)
    self.Rendered = rendered
    for id, job in self.LayerSeeks do
        if not self.Emitter:GetLayer(id) then
            self.LayerSeeks[id] = nil
        end
    end
    for id in self.LayerStarts do
        if not self.Emitter:GetLayer(id) then
            self.LayerStarts[id] = nil
        end
    end
    for _, entry in rendered.Layers do
        if changed[entry.Id] then
            local control = self.Emitter:GetLayer(entry.Id)
            control:Play()
            local target = targets[entry.Id]
            self.LayerStarts[entry.Id] = (self.Tick - target) * STEP
            self.LayerSeeks[entry.Id] = if target > 0
                then {
                    Control = control,
                    Tick = 0,
                    Target = target,
                    Direct = entry.Config.EmissionMode == "Burst" or (entry.Config.Rate or 8) == 0
                }
                else nil
        end
    end
    if next(changed) then
        self.Cleared = false
    end
    self.Emitter:Step(0)
    self.Completed = self.Emitter:IsComplete()
end

function Preview:UpdateLayerSeeks()
    local budget = 16
    for _, entry in self.Rendered.Layers do
        local job = self.LayerSeeks[entry.Id]
        if not job then
            continue
        end
        while job.Tick < job.Target and budget > 0 do
            local ticks = if job.Direct then math.min(job.Target - job.Tick, 3600) else 1
            job.Control:Step(ticks * STEP)
            job.Tick += ticks
            budget -= 1
        end
        if job.Tick >= job.Target then
            self.LayerSeeks[entry.Id] = nil
        end
        if budget == 0 then
            break
        end
    end
    self.Completed = self.Emitter:IsComplete()
end

function Preview:SyncProjectSettings(project)
    local editor = S.WithPreview(project).Editor
    local last = self.ProjectSettings
    self.ProjectSettings = editor
    local changed = false
    if not last or last.CanvasSize ~= editor.CanvasSize then
        self.Settings.Width = editor.CanvasSize.X
        self.Settings.Height = editor.CanvasSize.Y
        changed = true
    end
    if not last or last.PreviewDuration ~= editor.PreviewDuration then
        self.Settings.Duration = editor.PreviewDuration
        changed = true
    end
    for _, key in { "BackgroundColor", "BackgroundTransparency", "Guides", "Grid" } do
        if not last or not S.Equal(last[key], editor[key]) then
            self.Settings[if key == "BackgroundColor" then "Background" else key] = editor[key]
            changed = true
        end
    end
    if changed then
        self.Layout()
    end
end
function Preview:UpdateMetadata(project)
    if self.Pending then
        self.Pending.Config = project
    else
        self.Project = project
    end
    if math.max(self.Tick, self.Target or 0) > self:EndTick() then
        self:Seek(self:GetDuration())
    end
end
function Preview:SetCanvasDimension(key, value)
    local size = Vector2.new(
        if key == "Width" then value else self.Settings.Width,
        if key == "Height" then value else self.Settings.Height
    )
    self.App.Model:SetPreview("CanvasSize", size)
end
local canvasSizes = {
    { Name = "Square / 1:1", Width = 360, Height = 360 },
    { Name = "Landscape / 16:9", Width = 640, Height = 360 },
    { Name = "Portrait / 9:16", Width = 360, Height = 640 },
    { Name = "Standard / 4:3", Width = 480, Height = 360 },
    { Name = "Portrait / 3:4", Width = 360, Height = 480 },
    { Name = "Wide / 21:9", Width = 840, Height = 360 }
}
function Preview.RestoreCanvasPresets(saved: unknown): { CanvasPreset }
    local result: { CanvasPreset } = {}
    local names: { [string]: boolean } = {}
    if type(saved) ~= "table" then
        return result
    end
    for _, preset in ipairs(saved :: { unknown }) do
        if #result >= 64 then
            break
        end
        if type(preset) ~= "table" then
            continue
        end
        local name = (preset :: { [string]: unknown }).Name
        if type(name) ~= "string" or #name < 1 or #name > 60 or names[name:lower()] then
            continue
        end
        local w, h = (preset :: { [string]: unknown }).Width, (preset :: { [string]: unknown }).Height
        if
            not S.Finite(w)
            or not S.Finite(h)
            or (w :: number) < 32
            or (w :: number) > 4096
            or (h :: number) < 32
            or (h :: number) > 4096
            or (w :: number) % 1 ~= 0
            or (h :: number) % 1 ~= 0
        then
            continue
        end
        result[#result + 1] = { Name = name, Width = w :: number, Height = h :: number }
        names[name:lower()] = true
    end
    return result
end
function Preview:CanvasPresets()
    local app = self.App
    local scope, body = app:Modal("Canvas size presets", 540, 570)
    W.Text(scope, body, "Choose a size for this project", {
        Size = UDim2.new(1, 0, 0, 26),
        Font = Enum.Font.SourceSansSemibold
    })
    local scroll = W.Scroll(scope, body, {
        Name = "CanvasPresetList",
        Position = UDim2.fromOffset(0, 34),
        Size = UDim2.new(1, 0, 1, -126)
    })
    W.List(scope, scroll, 6)
    local function row(preset: CanvasPreset, index: number, custom: number?)
        local holder =
            W.Frame(scope, scroll, { Size = UDim2.new(1, 0, 0, W.ControlHeight(app) + 4), LayoutOrder = index })
        local label = preset.Name .. "   " .. preset.Width .. " x " .. preset.Height
        local button = W.Button(scope, holder, label, function()
            app:Try(function()
                app.Model:SetPreview("CanvasSize", Vector2.new(preset.Width, preset.Height))
                app:CloseModal()
            end)
        end, {
            Name = "CanvasPreset" .. index,
            Size = UDim2.new(1, if custom then -36 else 0, 1, 0),
            TextXAlignment = Enum.TextXAlignment.Left
        })
        scope:New "UIPadding" { Parent = button, PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) }
        if custom then
            local remove = W.Button(scope, holder, "", function()
                table.remove(app.CanvasPresets, custom)
                app:MarkSessionDirty()
                self:CanvasPresets()
            end, {
                Name = "RemoveCanvasPreset" .. custom,
                Position = UDim2.new(1, -30, 0, 0),
                Size = UDim2.new(0, 30, 1, 0)
            })
            W.Icon(scope, remove, "Delete", C.Muted)
            app:BindTooltip(
                scope,
                remove,
                "Remove canvas preset",
                "Remove this saved size from the picker. Existing projects keep their dimensions."
            )
        end
    end
    for i, preset in canvasSizes do
        row(preset, i, nil)
    end
    for i, preset in app.CanvasPresets do
        row(preset, #canvasSizes + i, i)
    end
    W.Text(scope, body, "Save current: " .. self.Settings.Width .. " x " .. self.Settings.Height, {
        Position = UDim2.new(0, 0, 1, -78),
        Size = UDim2.new(1, 0, 0, 24),
        TextColor3 = C.Muted
    })
    local name = W.Box(scope, body, "", nil, {
        Name = "CanvasPresetName",
        PlaceholderText = "Preset name",
        Position = UDim2.new(0, 0, 1, -42),
        Size = UDim2.new(1, -138, 0, 32)
    })
    W.IconButton(scope, body, "Save size", "Save", function()
        app:Try(function()
            local text = name.Text:match("^%s*(.-)%s*$")
            assert(#text > 0 and #text <= 60, "Enter a preset name from 1 to 60 characters")
            assert(#app.CanvasPresets < 64, "Remove a saved size before adding another (64 maximum)")
            for _, entry in app.CanvasPresets do
                assert(entry.Name:lower() ~= text:lower(), "A canvas preset already uses this name")
            end
            table.insert(app.CanvasPresets, { Name = text, Width = self.Settings.Width, Height = self.Settings.Height })
            app:MarkSessionDirty()
            self:CanvasPresets()
        end)
    end, { Name = "SaveCanvasPreset", Position = UDim2.new(1, -126, 1, -42), Size = UDim2.fromOffset(126, 32) })
end

function Preview:Options(app)
    local scope, body = app:Modal("Editor options", 560, 650)
    local scroll = W.Scroll(scope, body)
    W.List(scope, scroll, 6)
    W.Text(scope, scroll, "Appearance", {
        LayoutOrder = -30,
        Size = UDim2.new(1, 0, 0, 28),
        Font = Enum.Font.SourceSansBold
    })
    local themeRow = W.Frame(scope, scroll, { Size = UDim2.new(1, -8, 0, 32), LayoutOrder = -29 })
    local themeLabel = W.Text(scope, themeRow, "Theme", { Size = UDim2.new(0.5, 0, 1, 0) })
    app:BindTooltip(
        scope,
        themeLabel,
        "Theme",
        "Choose Studio Dark, Midnight, Graphite, Nord, or Amethyst. Every palette keeps the workspace dark with distinct bordered inputs. Particle colors and the canvas background are preserved."
    )
    W.Dropdown(scope, themeRow, app, function()
        return app.ThemeName
    end, function(value)
        app:SetTheme(value)
    end, W.ThemeNames, { Name = "EditorTheme", Position = UDim2.fromScale(0.5, 0), Size = UDim2.new(0.5, 0, 0, 30) })
    local sizeRow = W.Frame(scope, scroll, { Size = UDim2.new(1, -8, 0, 32), LayoutOrder = -28 })
    local sizeLabel = W.Text(scope, sizeRow, "Text size", { Size = UDim2.new(0.5, 0, 1, 0) })
    app:BindTooltip(
        scope,
        sizeLabel,
        "Text size",
        "Base size of Source Sans Pro text throughout the editor, from 13 to 20. This preference is restored when reopening the story."
    )
    W.Number(scope, sizeRow, app, function()
        return app.TextSize
    end, function(value)
        app:SetTextSize(value)
    end, { Name = "EditorTextSize", Position = UDim2.fromScale(0.5, 0), Size = UDim2.new(0.5, 0, 0, 30) }, {
        Min = 13,
        Max = 20,
        Step = 1,
        Integer = true
    })
    W.Text(scope, scroll, "Project Canvas", {
        LayoutOrder = -20,
        Size = UDim2.new(1, 0, 0, 28),
        Font = Enum.Font.SourceSansBold
    })
    W.Text(scope, scroll, "Preview and snapping", {
        LayoutOrder = -1,
        Size = UDim2.new(1, 0, 0, 28),
        Font = Enum.Font.SourceSansBold
    })
    local gridRow = W.Frame(scope, scroll, { Size = UDim2.new(1, -8, 0, 32), LayoutOrder = 1 })
    local gridLabel = W.Text(scope, gridRow, "Grid units", { Size = UDim2.new(0.5, 0, 1, 0) })
    app:BindTooltip(
        scope,
        gridLabel,
        "Grid units",
        "Scale uses automatic intervals such as 0.1, 0.2 and 0.25 of the canvas width/height, adapting each axis to zoom. On rectangular canvases these cells can be rectangular. Square pixels uses equal pixel spacing on both axes. Both keep zero at canvas center and ignore layer origins. The current spacing is shown above the canvas."
    )
    W.Dropdown(scope, gridRow, app, function()
        return self.Settings.GridMode
    end, function(value)
        self.Settings.GridMode = value
        self.Layout()
        app:Touch()
    end, { "Scale", "Square pixels" }, {
        Name = "GridUnitsDropdown",
        Position = UDim2.fromScale(0.5, 0),
        Size = UDim2.new(0.5, 0, 0, 28)
    })
    const definitions: { NumberOption } = {
        {
            Key = "PanX",
            Label = "Canvas pan X",
            Min = -1000000,
            Max = 1000000,
            Step = 10,
            Help = "Horizontal view offset in editor pixels. Drag empty preview space to pan. This does not move Origin or change the exported effect."
        },
        {
            Key = "PanY",
            Label = "Canvas pan Y",
            Min = -1000000,
            Max = 1000000,
            Step = 10,
            Help = "Vertical view offset in editor pixels. Fit recenters the canvas. Pan and zoom are restored when reopening the story."
        },
        {
            Key = "GridSize",
            Label = "Grid spacing (px)",
            Min = 1,
            Max = 4096,
            Step = 1,
            Help = "Base spacing for Square pixels mode. The zero axes cross at canvas center. At distant zoom it uses larger multiples of this spacing to remain readable, with at most 129 lines per axis. Scale mode chooses its own normalized intervals automatically.",
            Integer = true
        },
        {
            Key = "ScaleSnap",
            Label = "Scale snap step",
            Min = 0,
            Max = 1,
            Step = 0.01,
            Help = "Step for Scale-space origin, target, spread and path coordinates, size/progress/transparency curves, keyframe time, and normalized color controls. For example, 0.01 means hundredths. Set 0 to disable; the smallest positive step is 0.000001. Typed values remain exact.",
            Integer = false,
            MinimumStep = 0.000001
        },
        {
            Key = "OffsetSnap",
            Label = "Offset snap step (px)",
            Min = 0,
            Max = 4096,
            Step = 1,
            Help = "Step for Offset-space origin, target, spread and path coordinates, plus canvas panning. Set 0 to disable. UDim offsets and pan use whole pixels; fractional steps use a compatible whole-pixel multiple. The smallest positive step is 0.000001.",
            Integer = false,
            MinimumStep = 0.000001
        },
        {
            Key = "RotationSnap",
            Label = "Rotation snap step (deg)",
            Min = 0,
            Max = 360,
            Step = 1,
            Help = "Step for the canvas rotation handle and RotationOverLife keyframe values, in degrees. Keyframe time still uses Scale snap step. Set 0 to disable; the smallest positive step is 0.000001.",
            Integer = false,
            MinimumStep = 0.000001
        },
        {
            Key = "TimelineSnap",
            Label = "Timeline snap step (frames)",
            Min = 0,
            Max = 3600,
            Step = 1,
            Help = "Step for preview timeline scrubbing, in simulation frames at 60 frames per second. 6 means 0.1 seconds. 0 or 1 permits every simulation frame.",
            Integer = true
        },
        {
            Key = "ShiftMultiplier",
            Label = "Shift snap multiplier",
            Min = 1,
            Max = 100,
            Step = 1,
            Help = "Hold either Shift key for larger steps while dragging positions, spread, path points, curve keys, color controls, timeline, zoom, canvas pan or panel borders. Multiplies their usual drag step; default 10. If normal snapping is disabled, Shift multiplies the standard step instead. Typed values are unaffected. Rotation uses its separate Shift rotation step.",
            Integer = true
        },
        {
            Key = "ShiftRotationSnap",
            Label = "Shift rotation step (deg)",
            Min = 1,
            Max = 360,
            Step = 1,
            Help = "Angle increment while holding Shift on the rotation handle or RotationOverLife curve. Default 15 degrees. Never uses a smaller increment than the regular Rotation snap step. Release Shift to restore normal precision within the same drag.",
            Integer = true
        },
        {
            Key = "Burst",
            Label = "Extra burst count (B / Emit)",
            Min = 0,
            Max = 10000,
            Step = 1,
            Help = "Number of additional particles created by B or Emit. The preset's BurstCount defines its saved initial burst independently.",
            Integer = true
        }
    }
    for order, d in definitions do
        local row = W.Frame(scope, scroll, { Size = UDim2.new(1, -8, 0, 32), LayoutOrder = order + 1 })
        if d.Key == "GridSize" then
            row.Name = "PixelGridSpacing"
            W.Watch(scope, app.Revision, function()
                row.Visible = self.Settings.GridMode == "Square pixels"
            end)
        end
        local label = W.Text(scope, row, d.Label, { Size = UDim2.new(0.5, 0, 1, 0) })
        app:BindTooltip(scope, label, d.Label, d.Help)
        W.Number(scope, row, app, function()
            return self.Settings[d.Key]
        end, function(n: number)
            assert(
                d.MinimumStep == nil or n == 0 or n >= d.MinimumStep,
                "Use 0 to disable snapping or a step of at least " .. tostring(d.MinimumStep)
            )
            self.Settings[d.Key] = n
            self.Layout()
            app:Touch()
        end, { Position = UDim2.fromScale(0.5, 0), Size = UDim2.new(0.5, 0, 0, 28) }, {
            Min = d.Min,
            Max = d.Max,
            Step = d.Step,
            Integer = d.Integer == true
        })
    end
    local unitsRow = W.Frame(scope, scroll, { Size = UDim2.new(1, -8, 0, 32), LayoutOrder = #definitions + 2 })
    local unitsLabel = W.Text(scope, unitsRow, "Origin drag units", { Size = UDim2.new(0.5, 0, 1, 0) })
    app:BindTooltip(
        scope,
        unitsLabel,
        "Origin drag units",
        "Scale edits Origin.X.Scale and Origin.Y.Scale using Scale snap step. Offset edits its pixel components using Offset snap step. The other components stay fixed. Spread and path handles instead follow the preset's Space setting."
    )
    W.Dropdown(scope, unitsRow, app, function()
        return self.Settings.OriginUnits
    end, function(value)
        self.Settings.OriginUnits = value
        app:Touch()
    end, { "Scale", "Offset" }, {
        Name = "OriginUnitsDropdown",
        Position = UDim2.fromScale(0.5, 0),
        Size = UDim2.new(0.5, 0, 0, 28)
    })
    local help = {
        Guides = "Show indicators for open property sections: Origin & shape shows origin and spread; Path shows its curve and points; Target shows its destination; Rotation shows its angle dragger. Collapsed or filtered-out sections hide their guides.",
        Grid = "Show the grid and spacing readout. Its zero axes cross at the canvas center, independent of every layer's Origin. Scale mode uses readable fractions that adapt to zoom; Square pixels mode preserves square cells.",
        Clip = "Exported project setting. Clips the preview and output component to their canvas bounds using ClipsDescendants on the containing frames. Saved projects and presets retain it; supports Studio undo. Each aspect-locked layer also clips at its own fitted design canvas. A component ClipsDescendants prop overrides the saved value.",
        Enabled = "Enable automatic rate emission in the preview. Explicit Emit bursts and the initial preset burst remain available."
    }
    for order, key in { "Guides", "Grid", "Clip", "Enabled" } do
        local row = W.Frame(scope, scroll, {
            Size = UDim2.new(1, -8, 0, 32),
            LayoutOrder = if key == "Enabled" then #definitions + 2 + order else -18 + order
        })
        local label =
            W.Text(scope, row, if key == "Clip" then "Clip (exported)" else key, { Size = UDim2.new(0.5, 0, 1, 0) })
        app:BindTooltip(scope, label, key, help[key])
        local button = W.Button(scope, row, "", function()
            if key == "Clip" then
                app:Try(function()
                    app.Model:SetClip(app.Model.Project.Clip ~= true)
                end)
            elseif key == "Guides" or key == "Grid" then
                app:Try(function()
                    app.Model:SetPreview(key, not self.Settings[key])
                end)
            else
                self.Settings[key] = not self.Settings[key]
                self.Layout()
                self:Reset()
                app:Touch()
            end
        end, {
            Name = if key == "Clip" then "ProjectClip" else "Preview" .. key,
            Position = UDim2.fromScale(0.5, 0),
            Size = UDim2.new(0.5, 0, 0, 28)
        })
        W.Watch(scope, app.Revision, function()
            local enabled = if key == "Clip" then app.Model.Project.Clip == true else self.Settings[key]
            button.Text = if enabled then "On" else "Off"
        end)
    end
    local row = W.Frame(scope, scroll, { Size = UDim2.new(1, -8, 0, 32), LayoutOrder = -19 })
    local label = W.Text(scope, row, "Background color", { Size = UDim2.new(0.5, 0, 1, 0) })
    app:BindTooltip(
        scope,
        label,
        "Background color",
        "Open the same HSV, RGB and hex color picker used by particle properties. Saved with this project, including through export/load and Studio undo. It affects the editor canvas; runtime particle backgrounds use their layer properties."
    )
    local colorButton = W.Button(scope, row, "", function()
        Editors.Color(app, "Canvas background", function()
            return self.Settings.Background
        end, function(color)
            app.Model:SetPreview("BackgroundColor", color)
        end, function()
            self:Options(app)
        end, true)
    end, {
        Name = "CanvasBackgroundColor",
        Position = UDim2.fromScale(0.5, 0),
        Size = UDim2.new(0.5, 0, 0, 28),
        TextXAlignment = Enum.TextXAlignment.Left
    })
    scope:New "UIPadding" { Parent = colorButton, PaddingLeft = UDim.new(0, 32), PaddingRight = UDim.new(0, 8) }
    local swatch = W.Frame(scope, colorButton, {
        Name = "CanvasBackgroundSwatch",
        Position = UDim2.new(0, -25, 0.5, -8),
        Size = UDim2.fromOffset(16, 16),
        BackgroundTransparency = 0,
        BackgroundColor3 = self.Settings.Background
    })
    W.Corner(scope, swatch, 2)
    W.Watch(scope, app.Revision, function()
        colorButton.Text = W.Hex(self.Settings.Background) .. " / Edit"
        swatch.BackgroundColor3 = self.Settings.Background
    end)

    local alphaRow = W.Frame(scope, scroll, { Size = UDim2.new(1, -8, 0, 32), LayoutOrder = -18 })
    local alphaLabel = W.Text(scope, alphaRow, "Background transparency", { Size = UDim2.new(0.5, 0, 1, 0) })
    app:BindTooltip(
        scope,
        alphaLabel,
        "Background Transparency",
        "0 is opaque, 1 is fully transparent. Saved with this project's canvas background and included in Studio undo. Particle opacity is independent."
    )
    W.Number(scope, alphaRow, app, function()
        return self.Settings.BackgroundTransparency
    end, function(value)
        app.Model:SetPreview("BackgroundTransparency", value)
    end, {
        Name = "CanvasBackgroundTransparency",
        Position = UDim2.fromScale(0.5, 0),
        Size = UDim2.new(0.5, 0, 0, 28)
    }, { Min = 0, Max = 1, Step = 0.05 })
end
return Preview
