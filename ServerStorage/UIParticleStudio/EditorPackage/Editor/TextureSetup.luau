const Fusion = require("@packages/Fusion")
local W = require(script.Parent.Widgets)
local S = require(script.Parent.Schema)
local Info = require(script.Parent.TextureInfo)
local Library = require(script.Parent.TextureLibrary)
local History = require(script.Parent.StudioHistory) :: {
    TrackTexture: (Scope, App, string, (TextureSetupState) -> ()) -> DraftHistory?
}
local C = W.Colors
local Tool: any = {}

type Scope = Fusion.Scope
type TextureFlipbook = {
    Columns: number,
    FPS: number?,
    FrameSize: Vector2,
    Frames: number,
    Loop: boolean?,
    RandomStart: boolean?
}
type TextureNative = {
    Framerate: NumberRange,
    Layout: string,
    Lifetime: number | NumberRange?,
    Mode: string
}
type TextureSetup = {
    Flipbook: TextureFlipbook | false,
    ImageRectOffset: Vector2?,
    ImageRectSize: Vector2?,
    Native: TextureNative?,
    NeedsSize: boolean?,
    Note: string?
}
type TextureSetupState = {
    Columns: number,
    Crop: Vector2,
    DimensionsEdited: boolean?,
    Enabled: boolean,
    FPS: number,
    FrameHeight: number,
    Frames: number,
    FrameWidth: number,
    GridMode: string,
    Height: number,
    Lifetime: number,
    Loop: boolean,
    Manual: boolean,
    OffsetX: number,
    OffsetY: number,
    RandomStart: boolean,
    Rows: number,
    Width: number,
    [string]: unknown
}
type TextureInfoResult = {
    DetectedSize: Vector2?,
    Size: Vector2?,
    Status: string
}
type DraftHistory = {
    Record: (self: DraftHistory, before: TextureSetupState, after: TextureSetupState, label: string) -> ()
}
type Playback = {
    Replay: (self: Playback) -> (),
    Toggle: (self: Playback) -> ()
}
type TextGui = TextLabel | TextButton | TextBox
type ImportResult = {
    Added: number,
    Found: number,
    Skipped: number,
    Unique: number,
    Variants: number,
    Warning: string?
}
type Catalog = {
    Get: (self: Catalog, id: string) -> { Setup: TextureSetup? }?,
    Import: (
        self: Catalog,
        roots: { Instance },
        cancelled: () -> boolean,
        progress: (number, number, string, number?) -> ()
    ) -> ImportResult,
    Save: (self: Catalog, id: string, size: Vector2?, setup: TextureSetup) -> (),
    Warning: string?
}
type Dimensions = {
    Detect: (self: Dimensions, id: string) -> (),
    Peek: (self: Dimensions, id: string) -> TextureInfoResult,
    Watch: (self: Dimensions, scope: Scope, update: (TextureInfoResult) -> ()) -> (string) -> ()
}
type Hub = {
    End: (self: Hub, deferFinish: boolean?, cancelled: boolean?) -> (),
    Position: Vector2
}
type App = {
    Alive: boolean,
    BindTooltip: (self: App, scope: Scope, gui: GuiObject, name: string, help: string | (() -> string)) -> (),
    CloseDropdown: (self: App) -> (),
    Desktop: GuiObject,
    History: { Key: string, Service: ChangeHistoryService }?,
    HideTooltip: (self: App) -> (),
    Hub: Hub,
    MarkSessionDirty: (self: App) -> (),
    ModalPlayback: Playback?,
    Model: { Config: { Lifetime: (number | NumberRange)? } },
    RestoringHistory: boolean?,
    Scale: (self: App) -> number,
    SetModalPage: (self: App, scope: Scope, close: () -> (), title: string) -> (),
    Status: (self: App, message: string, isError: boolean?) -> (),
    TextureInfo: Dimensions,
    TextureLibrary: Catalog,
    TexturePreview: { Loop: boolean, Speed: number },
    Try: (self: App, action: () -> ()) -> boolean
}

function Tool.Build(state: TextureSetupState): TextureSetup
    Library.ValidateSize(Vector2.new(state.Width, state.Height))
    local setup = {
        Flipbook = if state.Enabled
            then {
                FrameSize = Vector2.new(state.FrameWidth, state.FrameHeight),
                Columns = state.Columns,
                Frames = state.Frames,
                FPS = state.FPS,
                Loop = state.Loop,
                RandomStart = state.RandomStart
            }
            else false,
        ImageRectOffset = Vector2.new(state.OffsetX, state.OffsetY),
        ImageRectSize = state.Crop or Vector2.zero
    }
    return Library.ValidateSetup(setup)
end
function Tool.FrameAt(state: TextureSetupState, seconds: number, start: number): number
    if not state.Enabled then
        return 0
    end
    local phase = math.floor((if state.FPS > 0 then seconds * state.FPS else seconds / state.Lifetime * state.Frames))
        + start
    return if state.Loop then phase % state.Frames else math.min(phase, state.Frames - 1)
end

function Tool.Open(
    owner: Scope,
    parent: GuiObject,
    app: App,
    id: string,
    initial: TextureSetup?,
    onClose: () -> (),
    onUse: (setup: TextureSetup) -> ()
)
    id = Info.Normalize(id)
    assert(id ~= "", "Enter an image ID to configure")
    local scope = Fusion.innerScope(owner)
    local alive = true
    local root =
        W.Frame(scope, parent, { Name = "TextureSetup", BackgroundTransparency = 0, BackgroundColor3 = C.Panel })
    local record = app.TextureLibrary:Get(id)
    local info = app.TextureInfo:Peek(id)
    initial = initial or (if record then record.Setup else nil) or ({ Flipbook = false } :: TextureSetup)
    local book: TextureFlipbook? = if type(initial.Flipbook) == "table" then initial.Flipbook else nil
    local columns: number = if book then book.Columns else 4
    local rows: number = if book then math.ceil(book.Frames / columns) else 4
    local size: Vector2 = info.Size
        or (
            if book and not initial.NeedsSize
                then Vector2.new(book.FrameSize.X * columns, book.FrameSize.Y * rows)
                else Vector2.new(1024, 1024)
        )
    local offset: Vector2 = initial.ImageRectOffset or Vector2.zero
    local state: TextureSetupState = {
        Width = size.X,
        Height = size.Y,
        Enabled = book ~= nil,
        Columns = columns,
        Rows = rows,
        FrameWidth = if book then book.FrameSize.X else math.max(1, math.floor(size.X / columns)),
        FrameHeight = if book then book.FrameSize.Y else math.max(1, math.floor(size.Y / rows)),
        Frames = if book then book.Frames else columns * rows,
        FPS = if book then book.FPS or 0 else 12,
        Loop = if book then book.Loop == true else true,
        RandomStart = if book then book.RandomStart == true else false,
        OffsetX = offset.X,
        OffsetY = offset.Y,
        Crop = initial.ImageRectSize or Vector2.zero,
        GridMode = if initial.Native or not book then "Divide image" else "Frame pixels",
        Lifetime = 1,
        Manual = info.Status == "Manual" or info.Size == nil
    }
    local life: number | NumberRange? = if initial.Native then initial.Native.Lifetime else app.Model.Config.Lifetime
    if typeof(life) == "NumberRange" then
        state.Lifetime = math.max(0.01, (life.Min + life.Max) / 2)
    elseif S.Finite(life) then
        state.Lifetime = math.max(0.01, life :: number)
    end
    local tab, playing, time, frame, startFrame = "Animation", state.Enabled, 0, 0, 0
    local preferences = app.TexturePreview
    local playback: Playback = {} :: Playback
    state.DimensionsEdited = false
    local awaitingDetection = info.Status == "Pending"
    local detected = info.DetectedSize or (if info.Status == "Ready" then info.Size else nil)
    local refresh: () -> (), draw: () -> (), restart: () -> (), layoutPlayback: () -> ()
    local function rate(): number
        return if state.FPS > 0 then state.FPS else state.Frames / state.Lifetime
    end
    local function duration(): number
        return if state.Enabled then state.Frames / rate() else 0
    end
    local function previewFrame(): number
        -- Transport looping is independent of the exported flipbook Loop flag. At the end
        -- of a pass, hold its final sample instead of wrapping to zero.
        if not state.Enabled then
            return 0
        end
        local phase = math.min(state.Frames - 1, math.floor(time * rate() + 1e-7)) + startFrame
        return if state.Loop then phase % state.Frames else math.min(phase, state.Frames - 1)
    end
    local function seek(seconds: number, index: number?)
        playing = false
        startFrame = 0
        time = math.clamp(seconds, 0, duration())
        frame = if index and state.Enabled then math.clamp(index, 0, state.Frames - 1) else previewFrame()
        draw()
    end
    function playback:Toggle()
        if not alive or not state.Enabled then
            return
        end
        if not playing and time >= duration() then
            restart()
        end
        playing = not playing
        draw()
    end
    function playback:Replay()
        if not alive then
            return
        end
        playing = state.Enabled
        restart()
        draw()
    end
    local function close(): ()
        if not alive then
            return
        end
        app:CloseDropdown()
        app.Hub:End(false, true)
        app:HideTooltip()
        Fusion.doCleanup(scope)
        onClose()
    end
    app.ModalPlayback = playback
    table.insert(scope, function()
        alive = false
        if app.ModalPlayback == playback then
            app.ModalPlayback = nil
        end
    end)
    app:SetModalPage(scope, close, "Texture Setup")
    W.Text(scope, root, id, {
        Name = "TextureSetupId",
        Size = UDim2.new(1, 0, 0, 30),
        Font = Enum.Font.SourceSansSemibold,
        TextTruncate = Enum.TextTruncate.AtEnd
    })
    local controls = W.Scroll(scope, root, {
        Name = "TextureSetupControls",
        Position = UDim2.fromOffset(0, 40),
        Size = UDim2.new(0, 296, 1, -88)
    })
    W.List(scope, controls, 6)
    local order = 0
    local widgets: { () -> () } = {}
    local function row(label: string, height: number?)
        order += 1
        local r = W.Frame(scope, controls, {
            Name = "TextureSetupRow_" .. label,
            LayoutOrder = order,
            Size = UDim2.new(1, 0, 0, height or 32),
            AutomaticSize = if height == 0 then Enum.AutomaticSize.Y else Enum.AutomaticSize.None
        })
        if label ~= "" then
            W.Text(scope, r, label, {
                Size = UDim2.new(0.45, -6, 1, 0),
                TextSize = 11,
                TextTruncate = Enum.TextTruncate.AtEnd
            })
        end
        return r
    end
    local function fitGrid(): ()
        if state.GridMode ~= "Divide image" then
            return
        end
        state.FrameWidth = math.max(1, math.floor((state.Width - state.OffsetX) / state.Columns))
        state.FrameHeight = math.max(1, math.floor((state.Height - state.OffsetY) / state.Rows))
    end
    local draftHistory = History.TrackTexture(scope, app, id, function(restored: TextureSetupState)
        Tool.Build(restored)
        state = restored
        playing = state.Enabled
        restart()
        refresh()
    end)
    local function edit(key: string, value: unknown)
        local before = S.Clone(state)
        local ok, err = pcall(function()
            state[key] = value
            if key == "Width" or key == "Height" then
                state.Manual = true
                state.DimensionsEdited = true
            end
            if key == "FrameWidth" or key == "FrameHeight" then
                state.GridMode = "Frame pixels"
            end
            if key == "Columns" or key == "Rows" then
                state.Frames = math.min(10000, state.Columns * state.Rows)
            end
            if key == "Frames" then
                state.Rows = math.ceil(state.Frames / state.Columns)
            end
            fitGrid()
            Tool.Build(state)
            if draftHistory then
                draftHistory:Record(before, state, "Edit texture " .. key)
            end
        end)
        if not ok then
            state = before
            app:Status(tostring(err), true)
        end
        if key == "Enabled" then
            playing = state.Enabled
        end
        restart()
        refresh()
    end
    local function number(label: string, key: string, min: number, max: number, integer: boolean, help: string)
        local r = row(label)
        local box
        box = W.Box(scope, r, tostring(state[key]), function(text)
            local n = tonumber(text)
            if
                not S.Finite(n)
                or (n :: number) < min
                or (n :: number) > max
                or (integer and (n :: number) % 1 ~= 0)
            then
                app:Status(
                    label .. " must be " .. min .. ".." .. max .. (if integer then " in whole numbers" else ""),
                    true
                )
                box.Text = tostring(state[key])
                return
            end
            edit(key, n)
        end, {
            Name = "TextureSetup" .. key,
            Position = UDim2.fromScale(0.45, 0),
            Size = UDim2.fromScale(0.55, 1)
        })
        widgets[#widgets + 1] = function()
            if not box:IsFocused() then
                box.Text = tostring(state[key])
            end
        end
        app:BindTooltip(scope, r, label, help)
        return box
    end
    local function toggle(label: string, key: string, help: string)
        local r = row(label)
        local button = W.Button(scope, r, "", function()
            edit(key, not state[key])
        end, {
            Name = "TextureSetup" .. key,
            Position = UDim2.fromScale(0.45, 0),
            Size = UDim2.fromScale(0.55, 1)
        })
        widgets[#widgets + 1] = function()
            button.Text = if state[key] then "On" else "Off"
        end
        app:BindTooltip(scope, r, label, help)
    end
    local metadata = W.Text(scope, row("", 48), "", {
        Name = "TextureSetupMetadata",
        Size = UDim2.fromScale(1, 1),
        TextSize = 11,
        TextWrapped = true,
        TextColor3 = C.Muted,
        TextYAlignment = Enum.TextYAlignment.Top
    })
    number(
        "Image width",
        "Width",
        1,
        16384,
        true,
        "Source image width in pixels. A manual size is saved for this image ID across projects; it does not resize the image asset."
    )
    number(
        "Image height",
        "Height",
        1,
        16384,
        true,
        "Source image height in pixels. Check the raw image grid while adjusting an unknown size."
    )
    local detectRow = row("")
    local useDetected = W.Button(scope, detectRow, "Use detected", function()
        if detected then
            local before = S.Clone(state)
            local ok, err = pcall(function()
                state.Width, state.Height = (detected :: Vector2).X, (detected :: Vector2).Y
                state.Manual = false
                state.DimensionsEdited = true
                fitGrid()
                Tool.Build(state)
                if draftHistory then
                    draftHistory:Record(before, state, "Use detected image size")
                end
            end)
            if not ok then
                state = before
                app:Status(tostring(err), true)
            end
            restart()
            refresh()
        end
    end, { Name = "TextureSetupUseDetected", Size = UDim2.new(0.55, -4, 1, 0) })
    local detect = W.Button(scope, detectRow, "Detect size", function()
        awaitingDetection = true
        app.TextureInfo:Detect(id)
    end, { Name = "TextureSetupDetect", Position = UDim2.fromScale(0.55, 0), Size = UDim2.fromScale(0.45, 1) })
    app:BindTooltip(
        scope,
        detect,
        "Detect Image Size",
        "Request dimensions once. Use this for images you can edit; Roblox may print a permission error for unshared assets. For other images, enter dimensions manually and check the grid."
    )
    toggle(
        "Flipbook",
        "Enabled",
        "Enable a spritesheet animation. Off uses the static crop, or the whole texture when the crop size is zero."
    )
    local gridRow = row("Sizing")
    local sizing = W.Dropdown(scope, gridRow, app, function()
        return state.GridMode
    end, function(value)
        edit("GridMode", value)
    end, { "Divide image", "Frame pixels" }, {
        Name = "TextureSetupSizing",
        Position = UDim2.fromScale(0.45, 0),
        Size = UDim2.fromScale(0.55, 1)
    })
    widgets[#widgets + 1] = function()
        sizing.Text = state.GridMode
    end
    number(
        "Columns",
        "Columns",
        1,
        10000,
        true,
        "Read frames left to right. In Divide image mode, columns divide the usable width after the crop offset."
    )
    number(
        "Rows",
        "Rows",
        1,
        10000,
        true,
        "Rows used to divide the image height. Changing the grid sets the frame count; reduce Frames to ignore unused cells."
    )
    number(
        "Frame width",
        "FrameWidth",
        1,
        16384,
        true,
        "Width of one ImageRect crop in source pixels. Typing a value switches sizing to Frame pixels."
    )
    number(
        "Frame height",
        "FrameHeight",
        1,
        16384,
        true,
        "Height of one ImageRect crop in source pixels. Typing a value switches sizing to Frame pixels."
    )
    number("Frames", "Frames", 1, 10000, true, "Total animation frames. The last grid row can be partially used.")
    number("Crop X", "OffsetX", -16384, 16384, true, "Horizontal pixel offset of the first frame in the source image.")
    number("Crop Y", "OffsetY", -16384, 16384, true, "Vertical pixel offset of the first frame in the source image.")
    number(
        "FPS",
        "FPS",
        0,
        10000,
        false,
        "Playback frames per second. Zero spans the particle lifetime; use Preview life below to inspect that timing."
    )
    toggle(
        "Output loop",
        "Loop",
        "Exported flipbook setting: wrap frames while a particle is alive. Off holds its final frame. The separate Loop preview button only controls this editor's playback."
    )
    toggle("Random start", "RandomStart", "Choose a starting frame when replayed or when a particle is emitted.")
    number(
        "Preview life",
        "Lifetime",
        0.01,
        3600,
        false,
        "Preview-only lifetime in seconds for FPS 0. Applying this setup leaves the selected layer's lifetime unchanged."
    )
    if initial.Native or initial.Note then
        local n = initial.Native
        local text = initial.Note or ""
        if n then
            text = "Imported: "
                .. n.Layout
                .. ", "
                .. n.Mode
                .. ", FPS "
                .. n.Framerate.Min
                .. " - "
                .. n.Framerate.Max
                .. ".\n"
                .. text
        end
        W.Text(scope, row("", 0), text, {
            Name = "TextureSetupSource",
            Size = UDim2.new(1, 0, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            TextWrapped = true,
            TextColor3 = C.Muted,
            TextSize = 10,
            TextYAlignment = Enum.TextYAlignment.Top
        })
    end
    local right: Frame =
        W.Frame(scope, root, { Position = UDim2.fromOffset(310, 40), Size = UDim2.new(1, -310, 1, -88) })
    local animation = W.Button(scope, right, "Animation", function()
        tab = "Animation"
        refresh()
    end, { Name = "TextureSetupAnimation", Size = UDim2.fromOffset(120, 30) })
    local raw = W.Button(scope, right, "Texture + Grid", function()
        tab = "Texture + Grid"
        refresh()
    end, { Name = "TextureSetupRaw", Position = UDim2.fromOffset(128, 0), Size = UDim2.fromOffset(150, 30) })
    local viewport: Frame = W.Frame(scope, right, {
        Name = "TextureSetupViewport",
        Position = UDim2.fromOffset(0, 40),
        Size = UDim2.new(1, 0, 1, -128),
        BackgroundTransparency = 0,
        BackgroundColor3 = C.Input,
        ClipsDescendants = true
    })
    W.Corner(scope, viewport)
    W.Stroke(scope, viewport, { Color = C.Border })
    for y = 0, 7 do
        for x = 0, 7 do
            if (x + y) % 2 == 0 then
                W.Frame(scope, viewport, {
                    Position = UDim2.fromScale(x / 8, y / 8),
                    Size = UDim2.fromScale(1 / 8, 1 / 8),
                    BackgroundTransparency = 0.6,
                    BackgroundColor3 = C.Border
                })
            end
        end
    end
    local sprite = scope:New "ImageLabel" {
        Parent = viewport,
        Name = "TextureSetupSprite",
        Size = UDim2.new(1, -32, 1, -32),
        Position = UDim2.fromOffset(16, 16),
        BackgroundTransparency = 1,
        Image = id,
        ScaleType = Enum.ScaleType.Fit,
        ZIndex = viewport.ZIndex + 2
    } :: ImageLabel
    local sheet: TextButton = W.Button(scope, viewport, "", function(event: InputObject?)
        if not state.Enabled then
            return
        end
        local point = if event and event.Position then event.Position else app.Hub.Position
        local image = viewport:FindFirstChild("TextureSetupSheet") :: TextButton
        local p, s = image.AbsolutePosition, image.AbsoluteSize
        local x = (point.X - p.X) / math.max(1, s.X) * state.Width - state.OffsetX
        local y = (point.Y - p.Y) / math.max(1, s.Y) * state.Height - state.OffsetY
        local col, r = math.floor(x / state.FrameWidth), math.floor(y / state.FrameHeight)
        local index = r * state.Columns + col
        if x >= 0 and y >= 0 and col < state.Columns and r < state.Rows and index < state.Frames then
            seek(index / rate(), index)
        end
    end, {
        Name = "TextureSetupSheet",
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
        BackgroundTransparency = 1,
        AutoButtonColor = false,
        ZIndex = viewport.ZIndex + 3
    })
    scope:New "ImageLabel" {
        Parent = sheet,
        Name = "TextureSetupRawImage",
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        Image = id,
        ScaleType = Enum.ScaleType.Stretch,
        ZIndex = sheet.ZIndex + 1
    }
    local grid =
        W.Frame(scope, sheet, { Name = "TextureSetupGrid", ClipsDescendants = true, ZIndex = sheet.ZIndex + 2 })
    local gridLines = {}
    local highlight = W.Frame(scope, grid, {
        Name = "TextureSetupCell",
        BackgroundTransparency = 0.85,
        BackgroundColor3 = C.Accent,
        ZIndex = grid.ZIndex + 2
    })
    W.Stroke(scope, highlight, { Color = C.Accent, Thickness = 2 })
    local footer = W.Frame(scope, right, {
        Name = "TextureSetupPlayback",
        AnchorPoint = Vector2.new(0, 1),
        Position = UDim2.fromScale(0, 1)
    })
    local timeline =
        W.Frame(scope, footer, { Name = "TextureSetupTimeline", Size = UDim2.new(1, 0, 0, 20), Active = true })
    W.Frame(scope, timeline, {
        Position = UDim2.new(0, 0, 0.5, -2),
        Size = UDim2.new(1, 0, 0, 4),
        BackgroundTransparency = 0,
        BackgroundColor3 = C.Border
    })
    local fill = W.Frame(scope, timeline, {
        Name = "TextureSetupProgress",
        Position = UDim2.new(0, 0, 0.5, -2),
        Size = UDim2.new(0, 0, 0, 4),
        BackgroundTransparency = 0,
        BackgroundColor3 = C.Accent
    })
    local head = W.Frame(scope, timeline, {
        Name = "TextureSetupPlayhead",
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0, 0.5),
        Size = UDim2.fromOffset(10, 16),
        BackgroundTransparency = 0,
        BackgroundColor3 = C.Accent
    })
    W.Corner(scope, head, 3)
    W.Drag(
        scope,
        timeline,
        app,
        function(point)
            local fraction =
                math.clamp((point.X - timeline.AbsolutePosition.X) / math.max(1, timeline.AbsoluteSize.X), 0, 1)
            local index =
                W.SnapNumber(fraction * state.Frames, math.max(1, W.DragStep(app, "TimelineSnap")), 0, state.Frames)
            seek(index / rate(), index)
        end,
        nil,
        function()
            return "Texture preview",
                W.ReadoutNumber(time) .. " / " .. W.ReadoutNumber(duration()) .. " s\nFrame: " .. (frame + 1)
        end,
        { EditorOnly = true }
    )
    app:BindTooltip(
        scope,
        timeline,
        "Texture Timeline",
        "Drag to seek and pause. Hold Shift to scrub in larger frame steps. This changes only the texture preview."
    )
    local play = W.IconButton(scope, footer, "Pause", "Pause", function()
        playback:Toggle()
    end, { Name = "TextureSetupPlay" })
    local replay = W.IconButton(scope, footer, "Replay", "Replay", function()
        playback:Replay()
    end, { Name = "TextureSetupReplay" })
    local loop, loopIcon = W.IconButton(scope, footer, "Loop preview", "Loop", function()
        preferences.Loop = not preferences.Loop
        app:MarkSessionDirty()
        draw()
    end, { Name = "TextureSetupPreviewLoop" })
    app:BindTooltip(
        scope,
        play,
        "Play / Pause",
        "Space pauses or resumes this texture preview. At the end, Space starts it again. Typing in a field does not trigger shortcuts."
    )
    app:BindTooltip(scope, replay, "Replay", "R or Shift+Space restarts this texture preview.")
    app:BindTooltip(
        scope,
        loop,
        "Loop Preview",
        "Repeat the preview after one pass. This preference is remembered across textures and story reopenings; it never changes Output loop or your exported settings."
    )
    local timeGroup = W.Frame(scope, footer, { Name = "TextureSetupTimeGroup" })
    local timeLabel = W.Text(scope, timeGroup, "Time", { TextSize = 11 })
    local timeBox = W.Box(scope, timeGroup, "0", function(text)
        local value = tonumber(text)
        if not S.Finite(value) or (value :: number) < 0 or (value :: number) > duration() then
            app:Status("Enter a time from 0 to " .. W.ReadoutNumber(duration()) .. " seconds", true)
            draw()
            return
        end
        seek(value :: number)
    end, { Name = "TextureSetupTime", TextXAlignment = Enum.TextXAlignment.Right, Unit = "s" })
    local durationLabel =
        W.Text(scope, timeGroup, "", { Name = "TextureSetupDuration", TextSize = 11, TextColor3 = C.Muted })
    local speedGroup = W.Frame(scope, footer, { Name = "TextureSetupSpeedGroup" })
    local speedLabel = W.Text(scope, speedGroup, "Speed", { TextSize = 11 })
    local speedBox = W.Box(scope, speedGroup, W.ReadoutNumber(preferences.Speed), function(text)
        local value = tonumber(text)
        if not S.Finite(value) or (value :: number) < 0 or (value :: number) > 4 then
            app:Status("Preview speed must be from 0 to 4", true)
        else
            preferences.Speed = value :: number
            app:MarkSessionDirty()
        end
        draw()
    end, { Name = "TextureSetupSpeed", TextXAlignment = Enum.TextXAlignment.Right, Unit = "x" })
    local frameGroup = W.Frame(scope, footer, { Name = "TextureSetupFrameGroup" })
    local frameLabel = W.Text(scope, frameGroup, "Frame", { TextSize = 11 })
    local frameBox = W.Box(scope, frameGroup, "1", function(text)
        local value = tonumber(text)
        if not value or value % 1 ~= 0 or value < 1 or value > (if state.Enabled then state.Frames else 1) then
            app:Status("Enter a frame from 1 to " .. (if state.Enabled then state.Frames else 1), true)
            draw()
            return
        end
        seek((value - 1) / rate(), value - 1)
    end, { Name = "TextureSetupFrame", TextXAlignment = Enum.TextXAlignment.Right })
    local frameCount =
        W.Text(scope, frameGroup, "", { Name = "TextureSetupFrameCount", TextSize = 11, TextColor3 = C.Muted })
    local note = W.Text(scope, footer, "", {
        Name = "TextureSetupNote",
        Size = UDim2.new(1, 0, 0, 40),
        TextWrapped = true,
        TextSize = 10,
        TextColor3 = C.Muted,
        TextYAlignment = Enum.TextYAlignment.Top
    })
    app:BindTooltip(
        scope,
        timeBox,
        "Preview Time",
        "Type a time in seconds to seek and pause. The slider and raw grid control the same playhead."
    )
    app:BindTooltip(
        scope,
        speedBox,
        "Preview Speed",
        "Playback multiplier, from 0 to 4. Remembered across textures; exported FPS is unchanged."
    )
    app:BindTooltip(scope, frameBox, "Preview Frame", "Type a frame number to select and pause on that frame.")
    layoutPlayback = function(): ()
        local h = math.max(30, W.ControlHeight(app))
        local textService = game:GetService("TextService")
        local function width(gui: TextGui, text: string?): number
            return math.ceil(
                textService:GetTextSize(text or gui.Text, gui.TextSize, gui.Font, Vector2.new(10000, 1000)).X
            )
        end
        local function place(gui: GuiObject, x: number, w: number): number
            gui.Position = UDim2.fromOffset(x, 0)
            gui.Size = UDim2.fromOffset(w, h)
            return x + w
        end
        local lengths: { [GuiObject]: number } = {}
        lengths[play] = math.max(84, width(play, "Pause") + 32)
        lengths[replay] = math.max(88, width(replay) + 32)
        lengths[loop] = width(loop) + 32
        local x = place(timeLabel, 0, width(timeLabel)) + 6
        x = place(timeBox, x, math.max(68, width(timeBox, string.format("%.3f", duration())) + 30)) + 6
        lengths[timeGroup] = place(durationLabel, x, width(durationLabel))
        x = place(speedLabel, 0, width(speedLabel)) + 6
        lengths[speedGroup] = place(speedBox, x, math.max(56, width(speedBox, "0.00") + 30))
        x = place(frameLabel, 0, width(frameLabel)) + 6
        x = place(frameBox, x, math.max(48, width(frameBox, tostring(state.Frames)) + 16)) + 6
        lengths[frameGroup] = place(frameCount, x, width(frameCount))
        local available = math.max(320, right.AbsoluteSize.X / math.max(app:Scale(), 0.001))
        x = 0
        local y = 26
        for _, control in { play, replay, loop, timeGroup, speedGroup, frameGroup } :: { GuiObject } do
            local w = lengths[control]
            if x > 0 and x + w > available then
                x = 0
                y += h + 8
            end
            control.Position = UDim2.fromOffset(x, y)
            control.Size = UDim2.fromOffset(w, h)
            x += w + 12
        end
        y += h + 10
        note.Position = UDim2.fromOffset(0, y)
        local noteHeight = math.max(
            40,
            math.ceil(textService:GetTextSize(note.Text, note.TextSize, note.Font, Vector2.new(available, 1000)).Y) + 2
        )
        note.Size = UDim2.new(1, 0, 0, noteHeight)
        footer.Size = UDim2.new(1, 0, 0, y + noteHeight)
        viewport.Size = UDim2.new(1, 0, 1, -40 - y - noteHeight - 10)
    end
    local function save(use: boolean)
        app:Try(function()
            local setup = Tool.Build(state)
            app.TextureLibrary:Save(id, if state.Manual then Vector2.new(state.Width, state.Height) else nil, setup)
            if use then
                close()
                onUse(setup)
            else
                app:Status("Texture setup stored in this place. Save the place to keep it.")
                refresh()
            end
        end)
    end
    W.IconButton(scope, root, "Save setup", "Save", function()
        save(false)
    end, { Name = "TextureSetupSave", Position = UDim2.new(1, -306, 1, -34), Size = UDim2.fromOffset(140, 34) })
    W.Button(scope, root, "Save and use", function()
        save(true)
    end, {
        Name = "TextureSetupApply",
        Position = UDim2.new(1, -154, 1, -34),
        Size = UDim2.fromOffset(154, 34),
        BackgroundColor3 = C.Accent,
        TextColor3 = C.Background
    })
    W.Text(scope, root, "Shared across projects in this place. Save the place to keep changes.", {
        Position = UDim2.new(0, 0, 1, -34),
        Size = UDim2.new(1, -320, 0, 34),
        TextSize = 10,
        TextColor3 = C.Muted,
        TextTruncate = Enum.TextTruncate.AtEnd
    })
    restart = function(): ()
        time = 0
        startFrame = if state.Enabled and state.RandomStart then math.random(0, state.Frames - 1) else 0
        frame = startFrame
    end
    draw = function(): ()
        local offsetValue = Vector2.new(
            state.OffsetX + (frame % state.Columns) * state.FrameWidth,
            state.OffsetY + math.floor(frame / state.Columns) * state.FrameHeight
        )
        local crop = if state.Enabled then Vector2.new(state.FrameWidth, state.FrameHeight) else state.Crop
        if sprite.ImageRectSize ~= crop then
            sprite.ImageRectSize = crop
        end
        local p = if state.Enabled then offsetValue else Vector2.new(state.OffsetX, state.OffsetY)
        if sprite.ImageRectOffset ~= p then
            sprite.ImageRectOffset = p
        end
        highlight.Visible = state.Enabled
        highlight.Position = UDim2.fromScale(offsetValue.X / state.Width, offsetValue.Y / state.Height)
        highlight.Size = UDim2.fromScale(state.FrameWidth / state.Width, state.FrameHeight / state.Height)
        if not frameBox:IsFocused() then
            frameBox.Text = tostring(frame + 1)
        end
        play.Text = if playing then "Pause" else "Play"
        local icon = play:FindFirstChild("ButtonIcon")
        if icon then
            W.SetIcon(icon, if playing then "Pause" else "Play")
        end
        play.Interactable = state.Enabled
        replay.Interactable = state.Enabled
        frameCount.Text = "/ " .. (if state.Enabled then state.Frames else 1)
        if not timeBox:IsFocused() then
            timeBox.Text = string.format("%.3f", time)
        end
        if not speedBox:IsFocused() then
            speedBox.Text = W.ReadoutNumber(preferences.Speed)
        end
        durationLabel.Text = "/ " .. W.ReadoutNumber(duration()) .. " s"
        local fraction = if duration() > 0 then time / duration() else 0
        head.Position = UDim2.fromScale(fraction, 0.5)
        fill.Size = UDim2.new(fraction, 0, 0, 4)
        W.SetColor(loop, "TextColor3", if preferences.Loop then C.Accent else C.Muted)
        W.SetIcon(loopIcon, "Loop", preferences.Loop)
    end
    refresh = function(): ()
        for _, update in widgets do
            update()
        end
        metadata.Text = (if state.Manual then "Manual / assumed: " else "Detected: ")
            .. state.Width
            .. " x "
            .. state.Height
            .. " px"
            .. (
                if detected
                    then "\nDetected image: " .. detected.X .. " x " .. detected.Y .. " px"
                    else "\nAutomatic size unavailable; check the grid."
            )
        useDetected.Interactable = detected ~= nil
        W.SetColor(animation, "BackgroundColor3", if tab == "Animation" then C.Accent else C.Raised)
        W.SetColor(animation, "TextColor3", if tab == "Animation" then C.Background else C.Text)
        W.SetColor(raw, "BackgroundColor3", if tab ~= "Animation" then C.Accent else C.Raised)
        W.SetColor(raw, "TextColor3", if tab ~= "Animation" then C.Background else C.Text)
        sprite.Visible = tab == "Animation"
        sheet.Visible = tab ~= "Animation"
        local available = viewport.AbsoluteSize / math.max(app:Scale(), 0.001) - Vector2.new(32, 32)
        local scale = math.max(0.001, math.min(available.X / state.Width, available.Y / state.Height))
        sheet.Size = UDim2.fromOffset(state.Width * scale, state.Height * scale)
        local count = 0
        if state.Enabled then
            for axis = 1, 2 do
                local n = if axis == 1 then state.Columns else state.Rows
                local stride = math.max(1, math.ceil(n / 64))
                for i = 0, n, stride do
                    count += 1
                    local line = gridLines[count]
                    if not line then
                        line = W.Frame(scope, grid, { BackgroundTransparency = 0.25, BackgroundColor3 = C.Text })
                        gridLines[count] = line
                    end
                    local value = (
                        if axis == 1
                            then state.OffsetX + i * state.FrameWidth
                            else state.OffsetY + i * state.FrameHeight
                    ) / (if axis == 1 then state.Width else state.Height)
                    line.Visible = value >= 0 and value <= 1
                    line.Position = if axis == 1 then UDim2.fromScale(value, 0) else UDim2.fromScale(0, value)
                    line.Size = if axis == 1 then UDim2.new(0, 1, 1, 0) else UDim2.new(1, 0, 0, 1)
                end
            end
        end
        for i = count + 1, #gridLines do
            gridLines[i].Visible = false
        end
        local out = state.OffsetX < 0
            or state.OffsetY < 0
            or state.OffsetX + math.min(state.Columns, state.Frames) * state.FrameWidth > state.Width
            or state.OffsetY + math.ceil(state.Frames / state.Columns) * state.FrameHeight > state.Height
        note.Text = if state.Enabled and out
            then "Frames extend beyond the entered image size. Adjust the dimensions, grid, or crop offset."
            else if tab ~= "Animation"
                then "Click a grid cell to pause on that frame. Raw image is fitted to the entered dimensions."
                    .. (if state.Columns > 64 or state.Rows > 64 then " Dense grid lines are thinned." else "")
                else "Preview uses the same pixel crops and timing as the UI component. Enter dimensions manually if lookup fails."
        W.SetColor(note, "TextColor3", if state.Enabled and out then C.Error else C.Muted)
        draw()
        layoutPlayback()
    end
    local watch = app.TextureInfo:Watch(scope, function(nextInfo: TextureInfoResult)
        detect.Interactable = nextInfo.Status ~= "Pending"
        detect.Text = if nextInfo.Status == "Pending" then "Detecting..." else "Detect size"
        detected = nextInfo.DetectedSize or (if nextInfo.Status == "Ready" then nextInfo.Size else nil)
        local applyDetected = awaitingDetection
            and nextInfo.Status ~= "Pending"
            and detected
            and not state.DimensionsEdited
            and info.Size == nil
        if nextInfo.Status ~= "Pending" then
            awaitingDetection = false
        end
        if applyDetected then
            local before = S.Clone(state)
            local ok, err = pcall(function()
                state.Width, state.Height = (detected :: Vector2).X, (detected :: Vector2).Y
                state.Manual = false
                fitGrid()
                Tool.Build(state)
                if draftHistory then
                    draftHistory:Record(before, state, "Apply detected image size")
                end
            end)
            if not ok then
                state = before
                app:Status(tostring(err), true)
            end
        end
        refresh()
    end)
    fitGrid()
    restart()
    refresh()
    watch(id)
    table.insert(scope, viewport:GetPropertyChangedSignal("AbsoluteSize"):Connect(refresh))
    table.insert(scope, right:GetPropertyChangedSignal("AbsoluteSize"):Connect(refresh))
    local elapsed = 0
    table.insert(
        scope,
        game:GetService("RunService").Heartbeat:Connect(function(dt)
            if not alive or not playing or not state.Enabled then
                return
            end
            time += math.min(dt, 0.25) * preferences.Speed
            if time >= duration() then
                if preferences.Loop then
                    time %= duration()
                else
                    time = duration()
                    playing = false
                end
            end
            elapsed += dt
            if elapsed >= 1 / 30 or not playing then
                elapsed = 0
                frame = previewFrame()
                draw()
            end
        end)
    )
    return scope
end

function Tool.Import(owner: Scope, parent: GuiObject, app: App, onClose: () -> ())
    local scope = Fusion.innerScope(owner)
    local alive, busy = true, false
    local root =
        W.Frame(scope, parent, { Name = "TextureImport", BackgroundTransparency = 0, BackgroundColor3 = C.Panel })
    table.insert(scope, function()
        alive = false
    end)
    local function close(): ()
        if alive then
            Fusion.doCleanup(scope)
            onClose()
        end
    end
    app:SetModalPage(scope, close, "Import VFX Textures")
    W.IconButton(scope, root, "Back", "Chevron", close, { Name = "TextureImportBack", Size = UDim2.fromOffset(84, 30) })
    W.Text(scope, root, "Import VFX Textures", {
        Position = UDim2.fromOffset(98, 0),
        Size = UDim2.new(1, -98, 0, 30),
        Font = Enum.Font.SourceSansSemibold
    })
    local hint: TextLabel = W.Text(
        scope,
        root,
        "Select your VFX folders or models in Studio Explorer, then scan. ParticleEmitter and Beam textures are added with their flipbook settings. The catalog is kept separately from the editor in this place. Save the place after importing. Existing assets are only read.",
        {
            Name = "TextureImportHint",
            Position = UDim2.fromOffset(0, 46),
            Size = UDim2.new(1, 0, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            TextWrapped = true,
            TextColor3 = C.Muted,
            TextYAlignment = Enum.TextYAlignment.Top
        }
    )
    local scroll: ScrollingFrame =
        W.Scroll(scope, root, { Position = UDim2.fromOffset(0, 122), Size = UDim2.new(1, 0, 1, -220) })
    local function layout(): ()
        local top = math.max(122, 58 + hint.AbsoluteSize.Y / math.max(app:Scale(), 0.001))
        scroll.Position = UDim2.fromOffset(0, top)
        scroll.Size = UDim2.new(1, 0, 1, -top - 126)
    end
    table.insert(scope, hint:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout))
    layout()
    local selected = W.Text(scope, scroll, "", {
        Name = "TextureImportSelection",
        Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        TextWrapped = true,
        TextYAlignment = Enum.TextYAlignment.Top
    })
    local status = W.Text(scope, root, app.TextureLibrary.Warning or "", {
        Name = "TextureImportStatus",
        Position = UDim2.new(0, 0, 1, -112),
        Size = UDim2.new(1, 0, 0, 72),
        TextWrapped = true,
        TextColor3 = C.Muted,
        TextYAlignment = Enum.TextYAlignment.Top
    })
    local selection = game:GetService("Selection")
    local function refresh(): ()
        local names = {}
        for _, instance in selection:Get() do
            names[#names + 1] = instance:GetFullName()
        end
        selected.Text = if #names == 0
            then "No Explorer selection. Select the folder that contains your VFX assets."
            else table.concat(names, "\n")
    end
    local scan: TextButton
    scan = W.IconButton(scope, root, "Scan selection", "Import", function()
        if busy then
            return
        end
        local roots = selection:Get()
        if #roots == 0 then
            app:Status("Select a VFX folder or model in Studio Explorer first", true)
            return
        end
        busy = true
        scan.Interactable = false
        refresh()
        status.Text = "Scanning selected assets..."
        task.defer(function()
            local ok, result = pcall(function()
                return app.TextureLibrary:Import(roots, function()
                    return not alive or not app.Alive
                end, function(count: number, found: number, phase: string, unique: number?)
                    if alive then
                        status.Text = if phase == "Saving"
                            then "Saving catalog: " .. count .. " / " .. found .. " batches..."
                            elseif phase == "Merging" then "Organizing "
                                .. count
                                .. " / "
                                .. found
                                .. " unique images..."
                            else "Scanned "
                                .. count
                                .. " instances / "
                                .. found
                                .. " texture references / "
                                .. (unique or 0)
                                .. " unique images"
                    end
                end)
            end)
            if not alive then
                return
            end
            busy = false
            scan.Interactable = true
            if not ok then
                status.Text = tostring(result)
                W.SetColor(status, "TextColor3", C.Error)
            elseif result then
                status.Text = "Stored "
                    .. result.Added
                    .. " new images. "
                    .. result.Unique
                    .. " unique images from "
                    .. result.Found
                    .. " texture references; "
                    .. result.Variants
                    .. " new source records."
                    .. (if result.Skipped > 0
                        then " " .. result.Skipped .. " sources need manual flipbook setup."
                        else "")
                    .. " Save the place to keep the catalog."
                    .. (
                        if result.Warning
                            then " Repair backup retained; see the notice above."
                            else " Use Setup to check animation."
                    )
                W.SetColor(status, "TextColor3", C.Muted)
                if result.Warning then
                    hint.Text = result.Warning
                    app:Status(result.Warning)
                end
            end
        end)
    end, {
        Name = "TextureImportScan",
        Position = UDim2.new(1, -172, 1, -34),
        Size = UDim2.fromOffset(172, 34),
        BackgroundColor3 = C.Accent,
        TextColor3 = C.Background
    })
    W.Button(scope, root, "Return to textures", close, {
        Name = "TextureImportDone",
        Position = UDim2.new(0, 0, 1, -34),
        Size = UDim2.fromOffset(174, 34)
    })
    local changed: RBXScriptSignal?
    pcall(function()
        changed = selection.SelectionChanged
    end)
    if changed then
        table.insert(
            scope,
            changed:Connect(function()
                if alive and not busy then
                    refresh()
                end
            end)
        )
    end
    refresh()
    return scope
end
return Tool
