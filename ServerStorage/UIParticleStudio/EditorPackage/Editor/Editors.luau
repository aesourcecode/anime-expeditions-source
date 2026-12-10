local Fusion = require(script.Parent.Dependencies).Fusion
local W = require(script.Parent.Widgets)
local S = require(script.Parent.Schema)
local Project = require(script.Parent.ProjectConfigs)
local Serialize = require(script.Parent.Parent.SerializeParticleConfig)
local TextureInfo = require(script.Parent.TextureInfo)
local TextureGrid = require(script.Parent.TextureGrid)
local TextureLibrary = require(script.Parent.TextureLibrary)
local TextureSetup = require(script.Parent.TextureSetup)
local AssetSources = require(script.Parent.AssetSources)
local SourceManager = require(script.Parent.SourceManager)
local GradientGrid = require(script.Parent.GradientGrid)
local GradientBlend = require(script.Parent.Dependencies).GetGradientBlend()
local C = W.Colors
type CurvePresetOptions = {
    [string]: unknown,
    Clamp: boolean,
    Direction: string,
    Keys: number,
    Preset: string
}
type CurvePresetMap = { [string]: CurvePresetOptions }
type CurveRange = {
    Max: number,
    Min: number
}
type CurveRangeMap = { [string]: CurveRange }
type Field = {
    Help: string,
    Kind: string,
    Max: number?,
    Min: number?,
    Path: string,
    Static: boolean?,
    Step: number?
}
type Scope = W.Scope
type Drag = {
    Owner: Instance
}
type Hub = {
    Drag: Drag?,
    End: (self: Hub, deferFinish: boolean?, cancelled: boolean?) -> (),
    Input: { InputBegan: RBXScriptSignal }
}
type GradientSettings = {
    BlendColor: (Color3 | false)?,
    BlendMode: string?,
    BlendOpacity: number?,
    Color: (Color3 | ColorSequence)?,
    OverlayColor: (Color3 | false)?,
    [string]: unknown
}
type Config = {
    Flipbook: (Flipbook | false)?,
    Gradient: GradientSettings?,
    ImageRectOffset: Vector2?,
    ImageRectSize: Vector2?,
    Layers: { Layer }?,
    Lifetime: (number | NumberRange)?,
    Space: string?,
    Texture: string?,
    Textures: { string }?
}
type Layer = {
    Config: Config,
    Enabled: boolean?,
    Id: string?,
    Name: string?
}
type Project = {
    Layers: { Layer }
}
type Model = {
    Config: Config,
    DocumentId: string,
    IsLocked: (self: Model) -> boolean,
    Project: Project,
    SelectedId: string?,
    Set: (self: Model, path: string, value: unknown, reason: string?, label: string?) -> (),
    Transform: (self: Model, transform: (Config) -> Config, reason: string?, label: string?) -> ()
}
type GradientEntry = GradientGrid.Entry
type ImageEntry = {
    Key: string,
    Label: string,
    Locations: { string },
    Search: string,
    Value: string
}
type AssetSourcesApi = {
    Busy: boolean,
    Gradients: { GradientEntry },
    Images: { ImageEntry },
    Records: { SourceManager.Record },
    Refresh: (self: AssetSourcesApi, force: boolean?) -> (),
    Register: (self: AssetSourcesApi, modules: { Instance }, kind: string) -> (),
    Remove: (self: AssetSourcesApi, entry: ObjectValue) -> (),
    Revision: number,
    Watch: (self: AssetSourcesApi, owner: Scope, callback: () -> ()) -> ()
}
type TextureInfoValue = {
    DetectedSize: Vector2?,
    Size: Vector2?,
    Status: string
}
type TextureInfoApi = {
    Peek: (self: TextureInfoApi, value: string) -> TextureInfoValue
}
type Flipbook = {
    Columns: number,
    FPS: number,
    FrameSize: Vector2,
    Frames: number,
    Loop: boolean,
    RandomStart: boolean
}
type TextureNative = {
    Layout: string?,
    Lifetime: NumberRange?,
    [string]: unknown
}
type TextureUse = {
    Kind: string,
    Label: string,
    PreviewLifetime: (number | NumberRange)?,
    Text: string
}
type TextureSetup = {
    Flipbook: (Flipbook | false)?,
    ImageRectOffset: Vector2,
    ImageRectSize: Vector2?,
    Key: string?,
    Native: TextureNative?,
    NeedsReview: boolean?,
    NeedsSize: boolean?,
    Note: string?,
    Uses: { TextureUse }?
}
type TextureSource = {
    Folders: { string }?,
    Kind: string,
    Native: TextureNative?,
    Note: string?,
    Path: string
}
type TextureRecord = {
    Alternates: { TextureSetup }?,
    Favorite: boolean?,
    Setup: TextureSetup?,
    Size: Vector2?,
    Sources: { TextureSource }
}
type TextureSummary = {
    Animated: boolean,
    Favorite: boolean?,
    Folders: { [string]: boolean },
    Id: string,
    Imported: boolean,
    PreviewNative: TextureNative?,
    Saved: boolean,
    Search: string
}
type TextureFolder = {
    Count: number,
    Name: string
}
type TextureBook = TextureSetup & { Key: string, Uses: { TextureUse } }
type TextureProjectSource = { Config: Project | Config, Key: string, Kind: string }
type TextureCatalogItem = { Id: string, Record: TextureRecord }
type TextureEntry = {
    BookCache: { TextureBook }?,
    BookCacheKey: string?,
    Flipbooks: { TextureBook },
    Summary: TextureSummary?,
    Uses: { TextureUse },
    Value: string
}
type TextureGridApi = {
    Enable: (self: TextureGridApi, value: boolean) -> (),
    Jump: (self: TextureGridApi, index: number) -> (),
    Select: (self: TextureGridApi, selected: { [string]: boolean }) -> (),
    Set: (self: TextureGridApi, entries: { TextureEntry }, selected: { [string]: boolean }) -> (),
    Show: (self: TextureGridApi, visible: boolean) -> (),
    Size: (self: TextureGridApi, value: string) -> ()
}
type TextureLibraryApi = {
    Get: (self: TextureLibraryApi, id: string) -> TextureRecord?,
    Index: (self: TextureLibraryApi) -> ({ TextureSummary }, { TextureFolder }),
    IsRemoved: (self: TextureLibraryApi, id: string) -> boolean,
    Refresh: (self: TextureLibraryApi, cancelled: (() -> boolean)?) -> (),
    Remove: (self: TextureLibraryApi, id: string) -> (),
    SetFavorite: (self: TextureLibraryApi, id: string, favorite: boolean) -> (),
    Warning: string?,
    Watch: (self: TextureLibraryApi, owner: Scope, callback: () -> ()) -> ()
}
type App = {
    AssetSources: AssetSourcesApi,
    BindTooltip: (self: App, scope: Scope, gui: Instance, name: string, help: string | (() -> string)) -> (),
    CloseModal: (self: App) -> (),
    CurvePresets: CurvePresetMap?,
    CurveRanges: CurveRangeMap?,
    HideTooltip: (self: App) -> (),
    Hub: Hub,
    MarkSessionDirty: (self: App) -> (),
    Modal: (self: App, name: string, width: number, height: number, field: Field?) -> (Scope, Frame),
    Model: Model,
    Name: string,
    Revision: unknown,
    Scale: (self: App) -> number,
    SetModalPage: (self: App, owner: Scope, close: () -> (), title: string) -> (),
    ShowDropdown: (
        self: App,
        anchor: Instance,
        options: { string },
        current: string,
        choose: (string) -> (),
        width: number?
    ) -> (),
    Status: (self: App, message: string, isError: boolean?) -> (),
    TextureInfo: TextureInfoApi,
    TextureLibrary: TextureLibraryApi,
    TextureLoadCache: { [string]: boolean }?,
    TextureThumbnailSize: string?,
    Touch: (self: App) -> (),
    Try: (self: App, callback: () -> ()) -> boolean
}
local Editors: any = {}
local TweenService = game:GetService("TweenService")
local robloxEasings: { string } =
    { "Linear", "Sine", "Quad", "Cubic", "Quart", "Quint", "Exponential", "Circular", "Back", "Bounce", "Elastic" }
local directions: { string } = { "In", "Out", "InOut" }
local function bezierEase(x1: number, y1: number, x2: number, y2: number): (number) -> number
    local function cubic(t: number, a: number, b: number): number
        local u = 1 - t
        return 3 * u * u * t * a + 3 * u * t * t * b + t * t * t
    end
    return function(x: number): number
        -- Easing uses y at a given x, not the Bezier parameter directly.
        local low, high = 0, 1
        for _ = 1, 24 do
            local mid = (low + high) * 0.5
            if cubic(mid, x1, x2) < x then
                low = mid
            else
                high = mid
            end
        end
        return cubic((low + high) * 0.5, y1, y2)
    end
end
local function springEase(decay: number, frequency: number): (number) -> number
    local function response(t: number): number
        return 1 - math.exp(-decay * t) * (math.cos(frequency * t) + decay / frequency * math.sin(frequency * t))
    end
    local finish = response(1)
    return function(t: number): number
        return response(t) / finish
    end
end
local extraEasings: { [string]: (number) -> number } = {
    Smoothstep = function(t)
        return t * t * (3 - 2 * t)
    end,
    Smootherstep = function(t)
        return t * t * t * (t * (6 * t - 15) + 10)
    end,
    ["CSS Ease"] = bezierEase(0.25, 0.1, 0.25, 1),
    ["CSS Ease In"] = bezierEase(0.42, 0, 1, 1),
    ["CSS Ease Out"] = bezierEase(0, 0, 0.58, 1),
    ["CSS Ease In Out"] = bezierEase(0.42, 0, 0.58, 1),
    ["Gentle spring"] = springEase(8, 12),
    ["Snappy spring"] = springEase(7, 20)
}
local presetNames: { string } = table.clone(robloxEasings)
for _, name in
    {
        "Smoothstep",
        "Smootherstep",
        "CSS Ease",
        "CSS Ease In",
        "CSS Ease Out",
        "CSS Ease In Out",
        "Gentle spring",
        "Snappy spring"
    }
do
    table.insert(presetNames, name)
end
Editors.CurvePresetNames = table.freeze(presetNames)
function Editors.SampleCurvePreset(name: string, direction: string, t: number, clampOvershoot: boolean?): number
    assert(table.find(presetNames, name), "Unknown curve preset")
    assert(table.find(directions, direction), "Unknown easing direction")
    assert(S.Finite(t), "Curve time must be finite")
    if t <= 0 then
        return 0
    elseif t >= 1 then
        return 1
    end
    local extra = extraEasings[name]
    local value = if extra
        then extra(t)
        else TweenService:GetValue(t, (Enum.EasingStyle :: any)[name], (Enum.EasingDirection :: any)[direction])
    return if clampOvershoot then math.clamp(value, 0, 1) else value
end
function Editors.GenerateCurvePreset(
    value: number | NumberSequence,
    name: string,
    direction: string,
    budget: number,
    clampOvershoot: boolean?
): NumberSequence
    assert(table.find(presetNames, name), "Unknown curve preset")
    assert(table.find(directions, direction), "Unknown easing direction")
    assert(
        S.Finite(budget) and budget % 1 == 0 and budget >= 2 and budget <= 20,
        "Curve key budget must be an integer from 2 to 20"
    )
    assert(type(clampOvershoot) == "boolean", "Clamp overshoot must be boolean")
    assert(typeof(value) == "NumberSequence" or S.Finite(value), "Curve presets require a number or NumberSequence")
    local source = if typeof(value) == "NumberSequence" then value.Keypoints else NumberSequence.new(value).Keypoints
    local first, last = source[1], source[#source]
    local result = { NumberSequenceKeypoint.new(0, first.Value, first.Envelope) }
    if first.Value ~= last.Value and budget > 2 then
        -- Greedily split the largest interpolation error. This spends Roblox's limited
        -- key budget on bends and rebounds instead of flat intervals.
        local samples = 512
        local values: { number } = table.create(samples + 1) :: { number }
        for i = 0, samples do
            values[i + 1] = Editors.SampleCurvePreset(name, direction, i / samples, clampOvershoot)
        end
        local indices = { 1, samples + 1 }
        while #indices < budget do
            local error: number, index: number?, slot: number? = 0.00001, nil, nil
            for segment = 1, #indices - 1 do
                local a, b = indices[segment], indices[segment + 1]
                for i = a + 1, b - 1 do
                    local expected = values[a] + (values[b] - values[a]) * (i - a) / (b - a)
                    local difference = math.abs(values[i] - expected)
                    if difference > error then
                        error, index, slot = difference, i, segment + 1
                    end
                end
            end
            if index == nil then
                break
            end
            table.insert(indices, slot :: number, index :: number)
        end
        for n = 2, #indices - 1 do
            local i = indices[n]
            local t = (i - 1) / samples
            local v = first.Value + (last.Value - first.Value) * values[i]
            local envelope = first.Envelope + (last.Envelope - first.Envelope) * t
            assert(S.Finite(v), "Curve value exceeds the supported range")
            table.insert(result, NumberSequenceKeypoint.new(t, v, envelope))
        end
    end
    table.insert(result, NumberSequenceKeypoint.new(1, last.Value, last.Envelope))
    return NumberSequence.new(result)
end
function Editors.RestoreCurvePresets(saved: { [string]: CurvePresetOptions }?): CurvePresetMap
    local result: CurvePresetMap = {}
    if type(saved) ~= "table" then
        return result
    end
    for path, options in saved do
        local field = S.ByPath[path]
        if
            field
            and field.Kind == "curve"
            and type(options) == "table"
            and table.find(presetNames, options.Preset)
            and table.find(directions, options.Direction)
            and S.Finite(options.Keys)
            and options.Keys % 1 == 0
            and options.Keys >= 2
            and options.Keys <= 20
            and type(options.Clamp) == "boolean"
        then
            result[path] = {
                Preset = options.Preset,
                Direction = options.Direction,
                Keys = options.Keys,
                Clamp = field.Static == true or options.Clamp
            }
        end
    end
    return result
end
local function curvePresets(
    scope: Scope,
    parent: GuiObject,
    app: App,
    field: Field,
    current: () -> unknown,
    selected: () -> ()
)
    app.CurvePresets = app.CurvePresets or {}
    local presets: CurvePresetMap = app.CurvePresets :: CurvePresetMap
    local options: CurvePresetOptions = presets[field.Path]
        or {
            Preset = "Quad",
            Direction = "Out",
            Keys = 20,
            Clamp = field.Static == true or (field.Min ~= nil and field.Max ~= nil)
        }
    presets[field.Path] = options
    app:MarkSessionDirty()
    local heading = W.Text(scope, parent, "Curve presets", {
        Size = UDim2.new(1, 0, 0, 26),
        Font = Enum.Font.SourceSansSemibold,
        TextSize = 14
    })
    app:BindTooltip(
        scope,
        heading,
        "Curve presets",
        "Generate NumberSequence keys between the current first and last values. Apply replaces all interior keys in one undoable edit. Endpoint values and envelopes are preserved; interior envelopes interpolate linearly. Preset choices are saved per parameter, and the main graph range stays fixed."
    )
    W.Text(scope, parent, "Keep start and end.\nReplace interior keys.", {
        Position = UDim2.fromOffset(0, 30),
        Size = UDim2.new(1, 0, 0, 42),
        TextWrapped = true,
        TextColor3 = C.Muted,
        TextSize = 11
    })
    local rows = {}
    local function row(name: string, text: string, help: string)
        local frame = W.Frame(scope, parent, { Name = name, Size = UDim2.new(1, 0, 0, 30) })
        local label = W.Text(scope, frame, text, {
            Size = UDim2.new(0.4, -6, 1, 0),
            TextSize = 11,
            TextTruncate = Enum.TextTruncate.AtEnd
        })
        app:BindTooltip(scope, label, text, help)
        table.insert(rows, frame)
        return W.Frame(scope, frame, { Position = UDim2.fromScale(0.4, 0), Size = UDim2.fromScale(0.6, 1) }), frame
    end
    local function set(key: string, value: unknown)
        options[key] = value
        app:Touch()
    end
    local preset = row(
        "CurvePresetRow",
        "Preset",
        "Every Roblox EasingStyle plus Smoothstep, Smootherstep, standard CSS easing curves and two damped springs. Selecting a preset previews it; Apply creates ordinary editable keys."
    )
    W.Dropdown(scope, preset, app, function()
        return options.Preset
    end, function(value: string)
        set("Preset", value)
    end, presetNames, { Name = "CurvePreset" })
    local direction, directionRow = row(
        "CurvePresetDirectionRow",
        "Direction",
        "In accelerates, Out decelerates, and InOut eases both ends. Applies to Roblox styles; the additional presets have their own fixed shape."
    )
    W.Dropdown(scope, direction, app, function()
        return options.Direction
    end, function(value: string)
        set("Direction", value)
    end, directions, { Name = "CurvePresetDirection" })
    local budget = row(
        "CurvePresetKeysRow",
        "Max keys",
        "2 to 20, including both endpoints. More keys approximate curved shapes more closely. Adaptive sampling focuses on bends and rebounds; straight or constant curves may need fewer. Two keys produce a straight line."
    )
    W.Number(scope, budget, app, function()
        return options.Keys
    end, function(value: number)
        set("Keys", value)
    end, { Name = "CurvePresetKeys", Size = UDim2.fromScale(1, 1) }, {
        Min = 2,
        Max = 20,
        Integer = true,
        NoButtons = true
    })
    local clamp = row(
        "CurvePresetClampRow",
        "Overshoot",
        "Allow keeps spring/Back/Elastic overshoot beyond the two endpoint values. Clamp confines generated values between the endpoints. Clamp defaults on for bounded parameters and is required for spatial gradient transparency. Existing endpoint values are never changed."
    )
    local clampButton = W.Button(scope, clamp, "", function()
        if not field.Static then
            set("Clamp", not options.Clamp)
        end
    end, { Name = "CurvePresetClamp", Size = UDim2.fromScale(1, 1) })
    local preview = W.Frame(scope, parent, {
        Name = "CurvePresetPreview",
        BackgroundTransparency = 0,
        BackgroundColor3 = C.Background,
        ClipsDescendants = true
    })
    W.Corner(scope, preview, W.Metrics.PanelRadius)
    W.Stroke(scope, preview, { Color = C.Border, Thickness = 1 })
    local plot: Frame =
        W.Frame(scope, preview, { Position = UDim2.fromOffset(10, 10), Size = UDim2.new(1, -20, 1, -20) })
    local previewLabel = W.Text(scope, parent, "", {
        Name = "CurvePresetSummary",
        TextSize = 11,
        TextWrapped = true,
        TextColor3 = C.Muted,
        TextYAlignment = Enum.TextYAlignment.Top
    })
    local lines, dots = {}, {}
    for i = 1, 19 do
        lines[i] = W.Line(scope, plot, C.Accent, 2)
    end
    for i = 1, 20 do
        dots[i] = W.Frame(scope, plot, {
            Name = "PresetKey" .. i,
            Size = UDim2.fromOffset(4, 4),
            AnchorPoint = Vector2.new(0.5, 0.5),
            BackgroundTransparency = 0,
            BackgroundColor3 = C.Blue
        })
    end
    local cached: string?, generated: NumberSequence? = nil, nil
    local function generate(): NumberSequence
        local value = current()
        local keys = if typeof(value) == "NumberSequence"
            then value.Keypoints
            else NumberSequence.new(value :: number).Keypoints
        local a, b = keys[1], keys[#keys]
        local signature = options.Preset
            .. options.Direction
            .. options.Keys
            .. tostring(options.Clamp)
            .. string.format("/%.17g/%.17g/%.17g/%.17g", a.Value, b.Value, a.Envelope, b.Envelope)
        if cached ~= signature then
            generated =
                Editors.GenerateCurvePreset(value, options.Preset, options.Direction, options.Keys, options.Clamp)
            cached = signature
        end
        return generated :: NumberSequence
    end
    local apply = W.Button(scope, parent, "Apply preset", function()
        app:Try(function()
            local value = generate()
            selected()
            app.Model:Set(field.Path, value, nil, "Apply " .. options.Preset .. " to " .. field.Path)
            app:Touch()
            app:Status(
                "Applied "
                    .. options.Preset
                    .. " / "
                    .. #value.Keypoints
                    .. " keys to "
                    .. field.Path
                    .. ". Endpoints and graph range kept."
            )
        end)
    end, { Name = "ApplyCurvePreset", BackgroundColor3 = C.Accent, TextColor3 = C.Background })
    app:BindTooltip(
        scope,
        apply,
        "Apply curve preset",
        "Replace interior keys between the existing start and end values. Works with two-key curves, curves with many keys, and constants. Equal endpoints stay flat. Supports Studio undo. The saved output is a NumberSequence, with no easing work during particle animation."
    )
    local function refresh()
        local height = W.ControlHeight(app)
        local y = 80
        directionRow.Visible = extraEasings[options.Preset] == nil
        for _, row in rows do
            if row.Visible then
                row.Position = UDim2.fromOffset(0, y)
                row.Size = UDim2.new(1, 0, 0, height)
                y += height + 8
            end
        end
        clampButton.Text = if field.Static then "Clamp (required)" else if options.Clamp then "Clamp" else "Allow"
        preview.Position = UDim2.fromOffset(0, y)
        preview.Size = UDim2.new(1, 0, 1, -y - height - 70)
        previewLabel.Position = UDim2.new(0, 0, 1, -height - 62)
        previewLabel.Size = UDim2.new(1, 0, 0, 50)
        apply.Position = UDim2.new(0, 0, 1, -height)
        apply.Size = UDim2.new(1, 0, 0, height)
        local keys = generate().Keypoints
        local low, high = math.huge, -math.huge
        for _, key in keys do
            low = math.min(low, key.Value)
            high = math.max(high, key.Value)
        end
        if low == high then
            local pad = math.max(0.5, math.abs(low) * 0.2)
            low -= pad
            high += pad
        end
        local function point(key: NumberSequenceKeypoint)
            return Vector2.new(key.Time, 1 - (key.Value - low) / (high - low))
        end
        for i, line in lines do
            line.Visible = i < #keys
            if i < #keys then
                W.SetNormalLine(line, point(keys[i]), point(keys[i + 1]), plot, 2)
            end
        end
        for i, dot in dots do
            dot.Visible = i <= #keys
            if i <= #keys then
                local p = point(keys[i])
                dot.Position = UDim2.fromScale(p.X, p.Y)
            end
        end
        previewLabel.Text = #keys
            .. " keys / Start "
            .. W.ReadoutNumber(keys[1].Value)
            .. " / End "
            .. W.ReadoutNumber(keys[#keys].Value)
            .. (
                if keys[1].Value == keys[#keys].Value
                    then "\nEqual endpoints stay flat."
                    else "\nPreview of generated keys."
            )
    end
    W.Watch(scope, app.Revision, refresh)
    table.insert(scope, plot:GetPropertyChangedSignal("AbsoluteSize"):Connect(refresh))
end
local colorSequenceKey: (ColorSequence) -> string = AssetSources.GradientKey
-- Compare full keypoint data, not rounded hex previews or userdata identity.
function Editors.UsedColorSequences(project: Project): { GradientEntry }
    local entries: { GradientEntry }, byKey: { [string]: GradientEntry } = {}, {}
    for _, layer in project.Layers do
        for _, field in S.Fields do
            if field.Kind ~= "color" then
                continue
            end
            local value = S.Get(layer.Config, field.Path, false)
            if typeof(value) ~= "ColorSequence" then
                continue
            end
            local key = colorSequenceKey(value)
            local entry = byKey[key]
            if not entry then
                const created: GradientEntry = { Key = key, Value = value :: ColorSequence, Locations = {} }
                entry = created
                byKey[key] = created
                entries[#entries + 1] = created
            end
            entry.Locations[#entry.Locations + 1] = ((layer.Name or layer.Id) :: string) .. " / " .. field.Path
        end
    end
    return entries
end
local function projectGradients(
    scope: Scope,
    parent: GuiObject,
    app: App,
    field: Field,
    selected: () -> (),
    modalBody: Instance
)
    local heading = W.Text(scope, parent, "Gradients", {
        Name = "UsedGradientCount",
        Font = Enum.Font.SourceSansSemibold,
        TextSize = 14,
        Size = UDim2.new(1, -114, 0, 30),
        TextTruncate = Enum.TextTruncate.AtEnd
    })
    app:BindTooltip(
        scope,
        heading,
        "Gradients",
        "Unique ColorSequences from this project's layers and marked ModuleScripts. Click a swatch to copy all keys to this field. Hover for its name; search by module, dictionary key, layer or property."
    )
    W.Button(scope, parent, "Sources", function()
        SourceManager(scope, modalBody, app, "Gradients", nil)
    end, { Name = "GradientModuleSources", Position = UDim2.new(1, -108, 0, 0), Size = UDim2.fromOffset(72, 30) })
    local refreshButton = W.Button(scope, parent, "", function()
        app:Try(function()
            app.AssetSources:Refresh(true)
        end)
    end, { Name = "RefreshGradientSources", Position = UDim2.new(1, -30, 0, 0), Size = UDim2.fromOffset(30, 30) })
    W.Icon(scope, refreshButton, "Replay", C.Text)
    app:BindTooltip(
        scope,
        refreshButton,
        "Refresh Sources",
        "Reload the current returned values of marked ModuleScripts."
    )
    local mode: string = "All"
    local search: TextBox = W.SearchBox(scope, parent, "", {
        Name = "FilterProjectGradients",
        PlaceholderText = "Search gradients",
        Position = UDim2.fromOffset(0, 74),
        Size = UDim2.new(1, 0, 0, 30)
    })
    local scroll = W.Scroll(scope, parent, {
        Name = "UsedColorSequences",
        Position = UDim2.fromOffset(0, 112),
        Size = UDim2.new(1, 0, 1, -122 - W.ControlHeight(app)),
        AutomaticCanvasSize = Enum.AutomaticSize.None
    })
    local footer = W.Text(scope, parent, "Click to apply / Studio undo supported", {
        Name = "ProjectGradientFooter",
        Position = UDim2.new(0, 0, 1, -W.ControlHeight(app)),
        Size = UDim2.new(1, 0, 0, W.ControlHeight(app)),
        TextSize = 11,
        TextColor3 = C.Muted,
        TextTruncate = Enum.TextTruncate.AtEnd
    })
    local empty = W.Text(scope, scroll, "No gradients yet. Add a sequence or mark a source.", {
        Name = "NoUsedGradients",
        Size = UDim2.new(1, 0, 0, 88),
        TextWrapped = true,
        TextYAlignment = Enum.TextYAlignment.Top,
        TextColor3 = C.Muted,
        TextSize = 12
    })
    local grid = GradientGrid.new(scope, scroll, app, function(entry: GradientEntry)
        app:Try(function()
            app.Model:Set(field.Path, entry.Value)
            selected()
            app:Touch()
        end)
    end)
    local alive, generation = true, 0
    local requested: string? = nil
    local sourceVersion = 0
    local shownSources: { GradientEntry }, sourceKeys: { [string]: boolean } = {}, {}
    local project: Project?, entries: { GradientEntry } = nil, {}
    local lastProject: Project?, lastQuery: string?, lastMode: string?, lastVersion: number? = nil, nil, nil, nil
    local refresh: () -> ()
    local function repaint()
        if not alive then
            return
        end
        local query = search.Text:lower():match("^%s*(.-)%s*$") :: string
        if project ~= app.Model.Project then
            project = app.Model.Project
            entries = Editors.UsedColorSequences(project)
        end
        local current = S.Get(app.Model.Config, field.Path, false)
        local key = if typeof(current) == "ColorSequence" then colorSequenceKey(current) else nil
        if lastProject ~= project or lastQuery ~= query or lastMode ~= mode or lastVersion ~= sourceVersion then
            lastProject, lastQuery, lastMode, lastVersion = project, query, mode, sourceVersion
            local visible: { GradientEntry } = {}
            if mode ~= "Sources" then
                for _, entry in entries do
                    if
                        not sourceKeys[entry.Key]
                        and (query == "" or table.concat(entry.Locations, " "):lower():find(query, 1, true))
                    then
                        visible[#visible + 1] = entry
                    end
                end
            end
            grid:Set(visible, shownSources, key)
            local count = #visible + #shownSources
            heading.Text = "Gradients (" .. count .. ")"
            empty.Visible = count == 0
            empty.Text = if query ~= ""
                then "No gradients match this search."
                else "No gradients here yet. Add a sequence or mark a source."
        else
            grid:Select(key)
        end
    end
    refresh = function()
        if not alive then
            return
        end
        refreshButton.Interactable = not app.AssetSources.Busy
        local query = search.Text:lower():match("^%s*(.-)%s*$") :: string
        local requestKey = app.AssetSources.Revision .. "\0" .. mode .. "\0" .. query
        if requested ~= requestKey then
            requested = requestKey
            generation += 1
            local request = generation
            local snapshot: { GradientEntry } = if mode == "Project" then {} else app.AssetSources.Gradients
            local function run()
                local result: { GradientEntry }, keys: { [string]: boolean } = {}, {}
                local slice = os.clock()
                for i, entry in snapshot do
                    if not alive or request ~= generation then
                        return
                    end
                    if query == "" or (entry.Search :: string):find(query, 1, true) then
                        result[#result + 1] = entry
                        keys[entry.Key] = true
                    end
                    if i % 256 == 0 and task.wait and os.clock() - slice >= 0.008 then
                        task.wait()
                        slice = os.clock()
                    end
                end
                if not alive or request ~= generation then
                    return
                end
                shownSources, sourceKeys = result, keys
                sourceVersion += 1
                footer.Text = "Click to apply / Studio undo supported"
                repaint()
            end
            if #snapshot > 1000 then
                footer.Text = "Filtering gradients..."
                task.defer(run)
            else
                run()
            end
        end
        repaint()
    end
    local modeButton: TextButton
    modeButton = W.Dropdown(scope, parent, app, function()
        return mode
    end, function(value)
        mode = value
        modeButton.Text = value
        scroll.CanvasPosition = Vector2.zero
        refresh()
    end, { "All", "Project", "Sources" }, {
        Name = "GradientSourceFilter",
        Position = UDim2.fromOffset(0, 38),
        Size = UDim2.new(1, 0, 0, 28)
    })
    table.insert(scope, function()
        alive = false
        generation += 1
    end)
    table.insert(
        scope,
        search:GetPropertyChangedSignal("Text"):Connect(function()
            scroll.CanvasPosition = Vector2.zero
            refresh()
        end)
    )
    W.Watch(scope, app.Revision, refresh)
    app.AssetSources:Watch(scope, refresh)
    task.defer(function()
        if alive then
            app.AssetSources:Refresh(false)
        end
    end)
end
function Editors.RestoreCurveRanges(saved)
    local ranges = {}
    if type(saved) ~= "table" then
        return ranges
    end
    for path, range in saved do
        local field = S.ByPath[path]
        if
            field
            and field.Kind == "curve"
            and type(range) == "table"
            and S.Finite(range.Min)
            and S.Finite(range.Max)
            and range.Min < range.Max
            and S.Finite(range.Max - range.Min)
        then
            ranges[path] = { Min = range.Min, Max = range.Max }
        end
    end
    return ranges
end
-- Shared HSV / RGB / hex controls. Preview colors bypass particle model history.
local function colorPicker(
    scope: Scope,
    graph: GuiObject,
    side: GuiObject,
    app: App,
    title: string,
    getColor: () -> Color3,
    setColor: (Color3) -> (),
    top: number,
    editorOnly: boolean
)
    local function label(parent, text, help, props)
        local gui = W.Text(scope, parent, text, props)
        app:BindTooltip(scope, gui, text, help)
        return gui
    end
    local beforeDrag = nil
    local function beginDrag()
        if editorOnly then
            beforeDrag = getColor()
        end
    end
    local dragOptions = if editorOnly
        then {
            EditorOnly = true,
            Finish = function(cancelled)
                if cancelled and beforeDrag then
                    setColor(beforeDrag)
                end
                beforeDrag = nil
            end
        }
        else nil
    local hue = 0
    local sv = W.Frame(scope, graph, {
        Position = UDim2.fromOffset(12, 12),
        Size = UDim2.new(1, -60, 1, -24),
        BackgroundTransparency = 0,
        Active = true
    })
    local white = W.Frame(scope, sv, { BackgroundTransparency = 0, BackgroundColor3 = Color3.new(1, 1, 1) })
    scope:New "UIGradient" { Parent = white, Transparency = NumberSequence.new(0, 1) }
    local black = W.Frame(scope, sv, {
        Name = "ColorSaturationValue",
        BackgroundTransparency = 0,
        BackgroundColor3 = Color3.new(0, 0, 0),
        Active = true
    })
    scope:New "UIGradient" { Parent = black, Rotation = 90, Transparency = NumberSequence.new(1, 0) }
    local marker = W.Frame(scope, black, {
        AnchorPoint = Vector2.new(0.5, 0.5),
        Size = UDim2.fromOffset(10, 10),
        BackgroundTransparency = 0,
        BackgroundColor3 = C.Text
    })
    W.Corner(scope, marker, 10)
    W.Stroke(scope, marker, { Color = C.Background, Thickness = 2 })
    local hueBar = W.Frame(scope, graph, {
        Name = "ColorHue",
        Position = UDim2.new(1, -34, 0, 12),
        Size = UDim2.new(0, 22, 1, -24),
        BackgroundTransparency = 0,
        BackgroundColor3 = Color3.new(1, 1, 1),
        Active = true
    })
    local hueKeys = {}
    for i = 0, 6 do
        hueKeys[#hueKeys + 1] = ColorSequenceKeypoint.new(i / 6, Color3.fromHSV(i / 6, 1, 1))
    end
    scope:New "UIGradient" { Parent = hueBar, Color = ColorSequence.new(hueKeys), Rotation = 90 }
    local hueMarker = W.Frame(scope, hueBar, {
        AnchorPoint = Vector2.new(0, 0.5),
        Size = UDim2.new(1, 0, 0, 3),
        BackgroundTransparency = 0,
        BackgroundColor3 = C.Text
    })
    W.Drag(
        scope,
        black,
        app,
        function(p)
            local x =
                W.SnapNumber((p.X - sv.AbsolutePosition.X) / sv.AbsoluteSize.X, W.DragStep(app, "ScaleSnap"), 0, 1)
            local v =
                W.SnapNumber(1 - (p.Y - sv.AbsolutePosition.Y) / sv.AbsoluteSize.Y, W.DragStep(app, "ScaleSnap"), 0, 1)
            setColor(Color3.fromHSV(hue, x, v))
        end,
        beginDrag,
        function()
            return title .. " / saturation & value", W.ColorReadout(getColor())
        end,
        dragOptions
    )
    W.Drag(
        scope,
        hueBar,
        app,
        function(p)
            hue = W.SnapNumber(
                (p.Y - hueBar.AbsolutePosition.Y) / hueBar.AbsoluteSize.Y,
                W.DragStep(app, "ScaleSnap"),
                0,
                1
            )
            local _, s, v = getColor():ToHSV()
            setColor(Color3.fromHSV(hue, s, v))
            app:Touch()
        end,
        beginDrag,
        function()
            return title .. " / hue", W.ColorReadout(getColor())
        end,
        dragOptions
    )
    for i, channel in { "R", "G", "B" } do
        label(side, channel, ({ "Red", "Green", "Blue" })[i] .. " channel for the current color, from 0 to 255.", {
            Position = UDim2.fromOffset(0, top + (i - 1) * 48),
            Size = UDim2.fromOffset(22, 28),
            TextColor3 = C.Muted
        })
        W.Number(scope, side, app, function()
            local c = getColor()
            return math.round((if channel == "R" then c.R else if channel == "G" then c.G else c.B) * 255)
        end, function(n)
            local c = getColor()
            local v = { math.round(c.R * 255), math.round(c.G * 255), math.round(c.B * 255) }
            v[i] = n
            setColor(Color3.fromRGB(v[1], v[2], v[3]))
        end, {
            Position = UDim2.fromOffset(26, top + (i - 1) * 48),
            Name = "ColorChannel" .. channel,
            Size = UDim2.new(1, -26, 0, 28)
        }, { Min = 0, Max = 255, Integer = true })
    end
    label(
        side,
        "Hex color",
        "Six-digit RGB color, such as #FFD280. Edits apply to the selected color key or the constant color.",
        {
            Position = UDim2.fromOffset(0, top + 130),
            Size = UDim2.new(1, 0, 0, 24),
            TextSize = 11,
            TextColor3 = C.Muted
        }
    )
    local hex = W.Box(scope, side, "", function(text)
        app:Try(function()
            setColor(W.ParseHex(text))
        end)
    end, { Name = "ColorHex", Position = UDim2.fromOffset(0, top + 158), Size = UDim2.new(1, 0, 0, 30) })
    W.Watch(scope, app.Revision, function()
        local c = getColor()
        local h, s, v = c:ToHSV()
        if s > 0.00001 then
            hue = h
        end
        sv.BackgroundColor3 = Color3.fromHSV(hue, 1, 1)
        marker.Position = UDim2.fromScale(s, 1 - v)
        hueMarker.Position = UDim2.fromScale(0, hue)
        if not hex:IsFocused() then
            hex.Text = W.Hex(c)
        end
    end)
    if editorOnly then
        table.insert(
            scope,
            app.Hub.Input.InputBegan:Connect(function(event)
                if
                    event.UserInputType == Enum.UserInputType.Keyboard
                    and event.KeyCode == Enum.KeyCode.Escape
                    and app.Hub.Drag
                    and (app.Hub.Drag.Owner == black or app.Hub.Drag.Owner == hueBar)
                then
                    app.Hub:End(false, true)
                end
            end)
        )
    end
end
function Editors.Color(
    app: App,
    title: string,
    getColor: () -> Color3,
    setColor: (Color3) -> (),
    back: () -> (),
    projectSetting: boolean?
)
    local scope, body = app:Modal(title, 660, 420)
    W.Text(
        scope,
        body,
        if projectSetting then "Project canvas / HSV, RGB or hex" else "Preview preference / HSV, RGB or hex",
        { TextColor3 = C.Muted, TextSize = 11 }
    )
    local graph: Frame = W.Frame(scope, body, {
        Position = UDim2.fromOffset(0, 34),
        Size = UDim2.new(1, -216, 0, 236),
        BackgroundTransparency = 0,
        BackgroundColor3 = C.Background
    })
    W.Corner(scope, graph, W.Metrics.PanelRadius)
    local side = W.Frame(scope, body, { Position = UDim2.new(1, -196, 0, 34), Size = UDim2.fromOffset(196, 236) })
    colorPicker(scope, graph, side, app, title, getColor, setColor, 0, not projectSetting)
    local swatch = W.Frame(scope, side, {
        Name = "CanvasColorSwatch",
        Position = UDim2.fromOffset(0, 196),
        Size = UDim2.new(1, 0, 0, 40),
        BackgroundTransparency = 0,
        BackgroundColor3 = getColor()
    })
    W.Corner(scope, swatch, W.Metrics.ControlRadius)
    W.Watch(scope, app.Revision, function()
        swatch.BackgroundColor3 = getColor()
    end)
    W.Button(scope, body, "Back to options", back, {
        Name = "BackToOptions",
        Position = UDim2.new(0, 0, 1, -30),
        Size = UDim2.fromOffset(136, 28)
    })
    W.Text(
        scope,
        body,
        if projectSetting
            then "Saved with this project. Studio undo / redo supported."
            else "Changes apply live and are saved with your editor preferences.",
        {
            Position = UDim2.new(0, 148, 1, -30),
            Size = UDim2.new(1, -148, 0, 28),
            TextSize = 10,
            TextColor3 = C.Muted,
            TextWrapped = true
        }
    )
end
local function blendSwatch(
    scope: Scope,
    parent: GuiObject,
    app: App,
    name: string,
    position: UDim2,
    size: UDim2,
    blended: boolean
)
    local swatch = W.Frame(scope, parent, {
        Name = name,
        Position = position,
        Size = size,
        BackgroundTransparency = 0,
        BackgroundColor3 = Color3.new(1, 1, 1)
    })
    W.Corner(scope, swatch, W.Metrics.ControlRadius)
    W.Stroke(scope, swatch, { Color = C.InputBorder, Thickness = 1 })
    local gradient = scope:New "UIGradient" { Parent = swatch } :: UIGradient
    local cache: {
        _blendMode: string?,
        _blendOpacity: number?,
        _blendResult: ColorSequence?,
        _blendSource: (Color3 | ColorSequence)?,
        _blendTint: (Color3 | false)?
    } =
        {}
    W.Watch(scope, app.Revision, function()
        local settings: GradientSettings = app.Model.Config.Gradient or {}
        local value = GradientBlend.Resolve(settings, if blended then nil else { BlendColor = false }, cache)
        if gradient.Color ~= value then
            gradient.Color = value
        end
    end)
    app:BindTooltip(
        scope,
        swatch,
        if blended then "Blended Result" else "Base Gradient",
        if blended
            then "The gradient Color after Blend Color, Blend Mode and Blend Opacity. Uses exactly the same calculation as the runtime. Displays colors only, before spatial transparency, offsets and particle tint."
            else "The saved base gradient before blending. Its keypoints are retained when blend settings change."
    )
    return swatch
end
function Editors.BlendColor(app: App, field: Field)
    local scope, body = app:Modal("Image Gradient / Blend Color", 920, 640, field)
    local document, layer = app.Model.DocumentId, app.Model.SelectedId
    local function getColor()
        local value = S.Get(app.Model.Config, field.Path, false)
        return if typeof(value) == "Color3" then value else Color3.new(0.5, 0.5, 0.5)
    end
    local function set(path, value)
        assert(document == app.Model.DocumentId and layer == app.Model.SelectedId, "The selected layer changed")
        local reason = S.UnusedReason(app.Model.Config, path)
        assert(not reason, reason)
        app.Model:Set(path, value)
    end
    local function setColor(value)
        set(field.Path, value)
    end
    W.Text(scope, body, "Blend over the base gradient. Component Gradient overrides are recolored the same way.", {
        Size = UDim2.new(1, 0, 0, 46),
        TextColor3 = C.Muted,
        TextWrapped = true,
        TextYAlignment = Enum.TextYAlignment.Top
    })
    local controls = W.Frame(scope, body, { Position = UDim2.fromOffset(0, 58), Size = UDim2.new(1, -300, 1, -110) })
    local graph: Frame = W.Frame(scope, controls, {
        Size = UDim2.new(1, -216, 0, 236),
        BackgroundTransparency = 0,
        BackgroundColor3 = C.Background
    })
    W.Corner(scope, graph, W.Metrics.PanelRadius)
    local side = W.Frame(scope, controls, { Position = UDim2.new(1, -196, 0, 0), Size = UDim2.fromOffset(196, 236) })
    colorPicker(scope, graph, side, app, "Blend Color", getColor, setColor, 0, false)
    local status = W.Text(scope, side, "", {
        Name = "BlendColorStatus",
        Position = UDim2.fromOffset(0, 198),
        Size = UDim2.new(1, 0, 0, 32),
        TextColor3 = C.Muted,
        TextTruncate = Enum.TextTruncate.AtEnd
    })
    W.Text(scope, controls, "Blend Mode", { Position = UDim2.fromOffset(0, 258), Size = UDim2.fromOffset(114, 32) })
    local modePicker = W.Dropdown(
        scope,
        controls,
        app,
        function()
            return S.Get(app.Model.Config, "Gradient.BlendMode")
        end,
        function(value)
            set("Gradient.BlendMode", value)
        end,
        GradientBlend.Modes,
        { Name = "BlendModePicker", Position = UDim2.fromOffset(122, 258), Size = UDim2.new(1, -122, 0, 32) },
        function()
            return typeof(S.Get(app.Model.Config, field.Path)) == "Color3" and not app.Model:IsLocked()
        end
    )
    W.Text(scope, controls, "Opacity", { Position = UDim2.fromOffset(0, 302), Size = UDim2.fromOffset(114, 32) })
    local opacityPicker = W.Number(scope, controls, app, function()
        return S.Get(app.Model.Config, "Gradient.BlendOpacity")
    end, function(value)
        set("Gradient.BlendOpacity", value)
    end, { Name = "BlendOpacityPicker", Position = UDim2.fromOffset(122, 302), Size = UDim2.new(1, -122, 0, 32) }, {
        Min = 0,
        Max = 1,
        Step = 0.05
    })
    W.Text(
        scope,
        controls,
        "Opacity 0 keeps the base; 1 applies the full blend. Choose a color to enable blending, or None to remove it.",
        {
            Position = UDim2.fromOffset(0, 350),
            Size = UDim2.new(1, 0, 0, 78),
            TextColor3 = C.Muted,
            TextWrapped = true,
            TextYAlignment = Enum.TextYAlignment.Top
        }
    )
    local preview = W.Frame(scope, body, {
        Name = "BlendPreview",
        Position = UDim2.new(1, -280, 0, 58),
        Size = UDim2.new(0, 280, 1, -110)
    })
    W.Text(scope, preview, "Base Gradient", { Size = UDim2.new(1, 0, 0, 26), Font = Enum.Font.SourceSansSemibold })
    blendSwatch(scope, preview, app, "BlendPreviewBase", UDim2.fromOffset(0, 34), UDim2.new(1, 0, 0, 100), false)
    W.Text(scope, preview, "Blended Result", {
        Position = UDim2.fromOffset(0, 154),
        Size = UDim2.new(1, 0, 0, 26),
        Font = Enum.Font.SourceSansSemibold
    })
    blendSwatch(scope, preview, app, "BlendPreviewResult", UDim2.fromOffset(0, 188), UDim2.new(1, 0, 0, 100), true)
    W.Text(scope, preview, "Color preview before transparency, gradient position and particle tint.", {
        Position = UDim2.fromOffset(0, 308),
        Size = UDim2.new(1, 0, 0, 82),
        TextColor3 = C.Muted,
        TextWrapped = true,
        TextYAlignment = Enum.TextYAlignment.Top
    })
    W.Button(scope, body, "None", function()
        app:Try(function()
            setColor(nil)
        end)
    end, { Name = "RemoveBlendColor", Position = UDim2.new(0, 0, 1, -32), Size = UDim2.fromOffset(100, 32) })
    W.Button(scope, body, "Done", function()
        app:CloseModal()
    end, {
        Name = "FinishBlendColor",
        Position = UDim2.new(1, -100, 1, -32),
        Size = UDim2.fromOffset(100, 32),
        BackgroundColor3 = C.Accent,
        TextColor3 = C.Background
    })
    W.Watch(scope, app.Revision, function()
        if document ~= app.Model.DocumentId or layer ~= app.Model.SelectedId then
            app:CloseModal()
            return
        end
        local enabled = typeof(S.Get(app.Model.Config, field.Path, false)) == "Color3" and not app.Model:IsLocked()
        status.Text = if typeof(S.Get(app.Model.Config, field.Path, false)) == "Color3"
            then "Blend enabled"
            else "None / no blend"
        modePicker.Interactable = enabled
        modePicker.TextTransparency = if enabled then 0 else 0.5
        for _, node in opacityPicker:GetDescendants() do
            if node:IsA("GuiButton") or node:IsA("TextBox") then
                node.Interactable = enabled
            end
            if node:IsA("TextBox") then
                node.TextEditable = enabled
                if not enabled and node:IsFocused() then
                    node:ReleaseFocus()
                end
            end
            if node:IsA("TextButton") or node:IsA("TextLabel") or node:IsA("TextBox") then
                node.TextTransparency = if enabled then 0 else 0.5
            end
        end
    end)
end
function Editors.Curve(app: App, field: Field)
    local color = field.Kind == "color"
    local function valueStep()
        return if field.Path == "RotationOverLife"
            then W.DragStep(app, "RotationSnap")
            else W.DragStep(app, "ScaleSnap")
    end
    local scope, body = app:Modal(
        field.Path
            .. (
                if field.Static
                    then "  /  Spatial gradient"
                    else if color then "  /  Color over life" else "  /  Lifetime curve"
            ),
        if color then 1080 else 1120,
        if field.Path == "Gradient.Color" then 640 else if color then 540 else 584,
        field
    )
    local modalBody = body
    local panelWidth = if color then 260 else 300
    local panel = W.Frame(scope, body, {
        Name = if color then "ProjectGradients" else "CurvePresets",
        Position = UDim2.new(1, -panelWidth, 0, 0),
        Size = UDim2.new(0, panelWidth, 1, 0)
    })
    W.Frame(scope, body, {
        Position = UDim2.new(1, -panelWidth - 10, 0, 0),
        Size = UDim2.new(0, 1, 1, 0),
        BackgroundTransparency = 0,
        BackgroundColor3 = C.Border
    })
    body = W.Frame(scope, body, {
        Name = if color then "ColorSequenceControls" else "NumberSequenceControls",
        Size = UDim2.new(1, -panelWidth - 20, 1, 0)
    })
    local function label(parent, text, help, props)
        local gui = W.Text(scope, parent, text, props)
        app:BindTooltip(scope, gui, text, help)
        return gui
    end
    local selected = 1
    local function current()
        return S.Get(app.Model.Config, field.Path)
    end
    local function isSequence()
        local t = typeof(current())
        return t == "NumberSequence" or t == "ColorSequence"
    end
    local function keys()
        local v = current()
        local list = {}
        if isSequence() then
            for _, k in v.Keypoints do
                list[#list + 1] = { Time = k.Time, Value = k.Value, Envelope = if color then 0 else k.Envelope }
            end
        else
            list = { { Time = 0, Value = v, Envelope = 0 }, { Time = 1, Value = v, Envelope = 0 } }
        end
        selected = math.clamp(selected, 1, #list)
        return list
    end
    local function write(list, force)
        local value
        if isSequence() or force then
            local keypoints = {}
            for _, k in list do
                keypoints[#keypoints + 1] = if color
                    then ColorSequenceKeypoint.new(k.Time, k.Value)
                    else NumberSequenceKeypoint.new(k.Time, k.Value, k.Envelope)
            end
            value = if color
                then ColorSequence.new(keypoints :: { ColorSequenceKeypoint })
                else NumberSequence.new(keypoints :: { NumberSequenceKeypoint })
        else
            value = list[selected].Value
        end
        app.Model:Set(field.Path, value)
    end
    local graph: Frame = W.Frame(scope, body, {
        Position = UDim2.fromOffset(0, 30),
        Size = UDim2.new(1, -235, 0, 270),
        BackgroundTransparency = 0,
        BackgroundColor3 = C.Background,
        ClipsDescendants = true
    })
    W.Corner(scope, graph, W.Metrics.PanelRadius)
    local side = W.Frame(scope, body, { Position = UDim2.new(1, -215, 0, 30), Size = UDim2.new(0, 215, 1, -30) })
    local help = W.Text(scope, body, field.Help, {
        TextSize = 11,
        TextColor3 = C.Muted,
        Size = UDim2.new(1, 0, 0, 24),
        TextTruncate = Enum.TextTruncate.AtEnd
    })
    app:BindTooltip(scope, help, field.Path, field.Help)
    local keyLabel = W.Text(scope, side, "", { Font = Enum.Font.SourceSansSemibold, TextSize = 14 })
    local previousKey = W.Button(scope, side, "", function()
        selected = math.max(1, selected - 1)
        app:Touch()
    end, { Name = "PreviousKey", Position = UDim2.fromOffset(0, 30), Size = UDim2.fromOffset(40, 28) })
    W.Icon(scope, previousKey, "Chevron", C.Text, { Rotation = 180 })
    local nextKey = W.Button(scope, side, "", function()
        selected = math.min(#keys(), selected + 1)
        app:Touch()
    end, { Name = "NextKey", Position = UDim2.fromOffset(46, 30), Size = UDim2.fromOffset(40, 28) })
    W.Icon(scope, nextKey, "Chevron", C.Text)
    W.Button(scope, side, "+ Key", function()
        app:Try(function()
            local list = keys()
            assert(#list < 20, "Roblox sequences allow at most 20 keypoints")
            local gap, index = 0, 1
            for i = 1, #list - 1 do
                local d = list[i + 1].Time - list[i].Time
                if d > gap then
                    gap, index = d, i
                end
            end
            local a, b = list[index], list[index + 1]
            table.insert(list, index + 1, {
                Time = (a.Time + b.Time) / 2,
                Value = if color then a.Value:Lerp(b.Value, 0.5) else (a.Value + b.Value) / 2,
                Envelope = (a.Envelope + b.Envelope) / 2
            })
            selected = index + 1
            write(list, true)
        end)
    end, { Position = UDim2.fromOffset(92, 30), Size = UDim2.fromOffset(58, 28) })
    W.Button(scope, side, "Delete", function()
        app:Try(function()
            local list = keys()
            assert(selected > 1 and selected < #list, "The 0 and 1 endpoints cannot be removed")
            table.remove(list, selected)
            selected = math.min(selected, #list)
            write(list, true)
        end)
    end, { Position = UDim2.fromOffset(156, 30), Size = UDim2.fromOffset(59, 28) })
    label(
        side,
        if field.Static then "Position along gradient" else "Time / normalized age",
        if field.Static
            then "Spatial position across the image, from 0 to 1. This does not change with particle age. Rotation and Offset control the gradient direction and placement."
            else "Position in the particle's lifetime: 0 is birth, 1 is death. Dragging uses Options > Scale snap step. Type here for finer precision. Interior keys stay between their neighbors, and endpoint times are fixed.",
        { Position = UDim2.fromOffset(0, 70), TextColor3 = C.Muted, TextSize = 11 }
    )
    W.Number(scope, side, app, function()
        local list = keys()
        return list[math.min(selected, #list)].Time
    end, function(n)
        local list = keys()
        assert(selected > 1 and selected < #list, "Endpoints stay at 0 and 1")
        assert(n > list[selected - 1].Time and n < list[selected + 1].Time, "Keep keyframe times in ascending order")
        list[selected].Time = n
        write(list, true)
    end, { Position = UDim2.fromOffset(0, 94), Size = UDim2.new(1, 0, 0, 28) }, { Min = 0, Max = 1, Step = 0.01 })
    local mode = W.Button(scope, side, "", function()
        app:Try(function()
            if isSequence() then
                local v = keys()[selected].Value
                selected = 1
                app.Model:Set(field.Path, v)
            else
                write(keys(), true)
            end
        end)
    end, {
        Name = "CurveValueMode",
        Position = UDim2.new(0, 0, 1, -W.ControlHeight(app)),
        Size = UDim2.new(1, 0, 0, W.ControlHeight(app))
    })
    local gestureHelp = W.Text(
        scope,
        body,
        if field.Static
            then "Key positions run from 0 to 1 across the image. Dragging uses Scale snap step."
            else if color
                then "Dragging uses Scale snap step for time and color controls. Endpoints stay at 0 and 1."
                else "Click empty space to add a key. Drag after selecting; Shift uses coarser steps. Time uses Scale snap; value uses "
                    .. (if field.Path == "RotationOverLife" then "Rotation" else "Scale")
                    .. " snap. Type for finer precision.",
        {
            Position = UDim2.fromOffset(0, 310),
            Size = UDim2.new(1, -235, 0, 60),
            TextWrapped = true,
            TextColor3 = C.Muted,
            TextSize = 11
        }
    )
    local handleScope: Scope? = nil
    local handles = {}
    local segments = {}
    local lastCount = 0
    local yLow, yHigh = 0, 1
    if not color then
        app.CurveRanges = app.CurveRanges or {}
        local ranges: CurveRangeMap = app.CurveRanges :: CurveRangeMap
        local function fittedRange()
            local low, high = math.huge, -math.huge
            for _, k in keys() do
                low = math.min(low, k.Value - k.Envelope)
                high = math.max(high, k.Value + k.Envelope)
            end
            if low == high then
                local pad = math.max(0.5, math.abs(low) * 0.2)
                low -= pad
                high += pad
            end
            return low, high
        end
        local saved = ranges[field.Path]
        if saved then
            yLow, yHigh = saved.Min, saved.Max
        elseif field.Min ~= nil and field.Max ~= nil then
            yLow, yHigh = field.Min, field.Max
        else
            yLow, yHigh = fittedRange()
        end
        ranges[field.Path] = { Min = yLow, Max = yHigh }
        app:MarkSessionDirty()
        local function setRange(low: number, high: number)
            assert(
                S.Finite(low) and S.Finite(high) and low < high and S.Finite(high - low),
                "Graph minimum must be below maximum, with a finite range"
            )
            yLow, yHigh = low, high
            ranges[field.Path] = { Min = low, Max = high }
            app:Touch()
        end
        local function updateValue(n)
            local list = keys()
            list[selected].Value = n
            write(list, false)
        end
        label(side, "Value", "Value at the selected keyframe. " .. field.Help, {
            Position = UDim2.fromOffset(0, 140),
            TextColor3 = C.Muted,
            TextSize = 11
        })
        W.Number(
            scope,
            side,
            app,
            function()
                return keys()[selected].Value
            end,
            updateValue,
            { Name = "CurveKeyValue", Position = UDim2.fromOffset(0, 164), Size = UDim2.new(1, 0, 0, 28) },
            { Step = field.Step or 0.1, Min = if field.Static then 0 else nil, Max = if field.Static then 1 else nil }
        )
        if not field.Static then
            label(
                side,
                "Envelope +/-",
                "Random variation above and below this key's value. Each particle gets stable randomness, so the curve varies between particles without flickering every frame.",
                { Position = UDim2.fromOffset(0, 207), TextColor3 = C.Muted, TextSize = 11 }
            )
            W.Number(scope, side, app, function()
                return keys()[selected].Envelope
            end, function(n)
                local list = keys()
                list[selected].Envelope = n
                write(list, true)
            end, { Position = UDim2.fromOffset(0, 231), Size = UDim2.new(1, 0, 0, 28) }, {
                Min = 0,
                Step = 0.05
            })
        end
        label(
            body,
            "Graph range / saved per parameter",
            "Visible minimum and maximum of this parameter's value axis. The range stays fixed across edits, presets and story reopenings. It changes only when you edit these bounds or click Fit keys; keyframe values are never clamped by the view.",
            { Position = UDim2.new(0, 0, 1, -W.ControlHeight(app) - 30), TextColor3 = C.Muted, TextSize = 11 }
        )
        W.Number(scope, body, app, function()
            return yLow
        end, function(n)
            setRange(n, yHigh)
        end, {
            Name = "GraphRangeMin",
            Position = UDim2.new(0, 0, 1, -W.ControlHeight(app)),
            Size = UDim2.fromOffset(170, W.ControlHeight(app))
        }, { Step = 0.1 })
        W.Number(scope, body, app, function()
            return yHigh
        end, function(n)
            setRange(yLow, n)
        end, {
            Name = "GraphRangeMax",
            Position = UDim2.new(0, 184, 1, -W.ControlHeight(app)),
            Size = UDim2.fromOffset(170, W.ControlHeight(app))
        }, { Step = 0.1 })
        local fit = W.Button(scope, body, "Fit keys", function()
            app:Try(function()
                setRange(fittedRange())
            end)
        end, {
            Name = "FitCurveRange",
            Position = UDim2.new(0, 368, 1, -W.ControlHeight(app)),
            Size = UDim2.fromOffset(130, W.ControlHeight(app))
        })
        app:BindTooltip(
            scope,
            fit,
            "Fit keys",
            "Set this parameter's saved graph range to include the current key values and envelopes. It stays at those bounds until you change it again."
        )
        if field.Path == "Transparency" then
            label(side, "Overall transparency", S.ByPath.BaseTransparency.Help, {
                Position = UDim2.fromOffset(0, 282),
                TextColor3 = C.Muted,
                TextSize = 11
            })
            W.Number(scope, side, app, function()
                return S.Get(app.Model.Config, "BaseTransparency")
            end, function(value)
                app.Model:Set("BaseTransparency", value)
            end, {
                Name = "CurveOverallTransparency",
                Position = UDim2.fromOffset(0, 308),
                Size = UDim2.new(1, 0, 0, W.ControlHeight(app))
            }, { Min = 0, Max = 1, Step = 0.05 })
            W.Text(scope, side, "Fades the entire curve.\nKeypoints stay unchanged.", {
                Position = UDim2.fromOffset(0, 346),
                Size = UDim2.new(1, 0, 0, 48),
                TextWrapped = true,
                TextSize = 11,
                TextColor3 = C.Muted
            })
        end
        for i = 1, 4 do
            W.Frame(scope, graph, {
                Position = UDim2.fromScale(i / 5, 0),
                Size = UDim2.new(0, 1, 1, 0),
                BackgroundTransparency = 0,
                BackgroundColor3 = C.Border
            })
            W.Frame(scope, graph, {
                Position = UDim2.fromScale(0, i / 5),
                Size = UDim2.new(1, 0, 0, 1),
                BackgroundTransparency = 0,
                BackgroundColor3 = C.Border
            })
        end
    else
        gestureHelp.Visible = false
        graph.Size = UDim2.new(1, -235, 0, 250)
        local function getColor()
            return keys()[math.min(selected, #keys())].Value
        end
        local function setColor(c)
            local list = keys()
            list[selected].Value = c
            write(list, false)
        end
        colorPicker(scope, graph, side, app, field.Path, getColor, setColor, 142, false)
        -- Color keys live on a separate gradient strip.
        graph = W.Frame(scope, body, {
            Position = UDim2.fromOffset(0, 294),
            Size = UDim2.new(1, -235, 0, 68),
            BackgroundTransparency = 0,
            BackgroundColor3 = Color3.new(1, 1, 1)
        })
        local gradient = scope:New "UIGradient" { Parent = graph } :: UIGradient
        W.Watch(scope, app.Revision, function()
            gradient.Color = if isSequence() then current() else ColorSequence.new(current() :: Color3)
        end)
        W.Text(
            scope,
            body,
            "Click the strip to add a color key. Click a key to select; drag to move it. Shift uses coarser steps.",
            {
                Position = UDim2.fromOffset(0, if field.Path == "Gradient.Color" then 487 else 374),
                Size = UDim2.new(1, -235, 0, 60),
                TextWrapped = true,
                TextColor3 = C.Muted,
                TextSize = 11
            }
        )
        if field.Path == "Gradient.Color" then
            W.Text(scope, body, "Blended Result", {
                Position = UDim2.fromOffset(0, 375),
                Size = UDim2.new(1, -235, 0, 26),
                TextSize = 11,
                TextColor3 = C.Muted
            })
            blendSwatch(
                scope,
                body,
                app,
                "GradientColorBlendedPreview",
                UDim2.fromOffset(0, 409),
                UDim2.new(1, -235, 0, 64),
                true
            )
        end
    end
    -- The background is a separate hit target behind the handles, so selecting a key
    -- cannot bubble into insertion. A drag across empty space adds nothing.
    local clickStart, moved = nil, false
    local surface = W.Button(scope, graph, "", function(event)
        local start = clickStart
        clickStart = nil
        if not start or moved then
            return
        end
        local position = if event then Vector2.new(event.Position.X, event.Position.Y) else start
        if (position - start).Magnitude > 5 * app:Scale() or not W.Contains(graph, position) then
            return
        end
        app:Try(function()
            local list = keys()
            for i, handle in handles do
                local center = handle.AbsolutePosition + handle.AbsoluteSize * 0.5
                if (position - center).Magnitude <= 18 * app:Scale() then
                    selected = i
                    app:Touch()
                    return
                end
            end
            local raw = (position.X - graph.AbsolutePosition.X) / math.max(graph.AbsoluteSize.X, 1)
            local time = W.SnapNumber(raw, W.DragStep(app, "ScaleSnap"), 0, 1)
            for i, key in list do
                if math.abs(key.Time - time) < 0.00001 then
                    selected = i
                    app:Touch()
                    return
                end
            end
            assert(#list < 20, "Roblox sequences allow at most 20 keypoints")
            local index = 1
            while index < #list - 1 and list[index + 1].Time < time do
                index += 1
            end
            local a, b = list[index], list[index + 1]
            local alpha = (time - a.Time) / (b.Time - a.Time)
            local value
            if color then
                value = a.Value:Lerp(b.Value, alpha)
            else
                local y = math.clamp((position.Y - graph.AbsolutePosition.Y) / math.max(graph.AbsoluteSize.Y, 1), 0, 1)
                value = W.SnapNumber(yHigh - y * (yHigh - yLow), valueStep(), field.Min, field.Max)
            end
            table.insert(list, index + 1, {
                Time = time,
                Value = value,
                Envelope = if field.Static then 0 else a.Envelope + (b.Envelope - a.Envelope) * alpha
            })
            selected = index + 1
            write(list, true)
        end)
    end, {
        Name = "CurveAddSurface",
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        AutoButtonColor = false,
        ZIndex = graph.ZIndex + 1
    })
    W.Drag(
        scope,
        surface,
        app,
        function(p)
            if clickStart and (p - clickStart).Magnitude > 5 * app:Scale() then
                moved = true
            end
        end,
        function(p)
            clickStart = p
            moved = false
        end,
        nil,
        {
            EditorOnly = true,
            Finish = function(cancelled)
                if cancelled then
                    clickStart = nil
                end
            end
        }
    )
    local function refresh()
        local list = keys()
        selected = math.clamp(selected, 1, #list)
        keyLabel.Text = "Keyframe " .. selected .. " / " .. #list
        mode.Text = if isSequence() then "Use Constant" else "Use Sequence"
        if #list ~= lastCount then
            if handleScope then
                Fusion.doCleanup(handleScope)
            end
            handleScope = Fusion.innerScope(scope)
            handles = {}
            segments = {}
            lastCount = #list
            for i = 1, #list - 1 do
                if not color then
                    segments[i] = {
                        W.Line(handleScope, graph, C.Accent, 2),
                        W.Line(handleScope, graph, C.Blue, 1),
                        W.Line(handleScope, graph, C.Blue, 1)
                    }
                end
            end
            for i = 1, #list do
                local handle = W.Button(handleScope, graph, tostring(i), function()
                    selected = i
                    app:Touch()
                end, {
                    AnchorPoint = Vector2.new(0.5, 0.5),
                    Name = "CurveKey" .. i,
                    Size = UDim2.fromOffset(28, 28),
                    TextSize = 10,
                    ZIndex = graph.ZIndex + 6
                })
                handles[i] = handle
                local dragStart: Vector2, original: { Time: number, Value: number | Color3 }
                W.Drag(handleScope, handle, app, function(p: Vector2)
                    selected = i
                    local points = keys()
                    local point = points[i]
                    local t = math.clamp(original.Time + (p.X - dragStart.X) / math.max(graph.AbsoluteSize.X, 1), 0, 1)
                    if i > 1 and i < #points then
                        point.Time = W.SnapKeyTime(
                            t,
                            points[i - 1].Time,
                            points[i + 1].Time,
                            point.Time,
                            W.DragStep(app, "ScaleSnap")
                        )
                    end
                    if not color then
                        local value = (original.Value :: number)
                            - (p.Y - dragStart.Y) / math.max(graph.AbsoluteSize.Y, 1) * (yHigh - yLow)
                        point.Value = W.SnapNumber(value, valueStep(), field.Min, field.Max)
                    end
                    write(points, not color or isSequence())
                    app:Touch()
                end, function(p)
                    assert(not app.Model:IsLocked(), "Unlock this layer to edit its keys")
                    selected = i
                    dragStart = p
                    original = keys()[i]
                    app:Touch()
                end, function()
                    local key = keys()[i]
                    local text = (if field.Static then "Position: " else "Time: ")
                        .. W.ReadoutNumber(key.Time, W.DragStep(app, "ScaleSnap"))
                    if color then
                        text ..= "\n" .. W.ColorReadout(key.Value)
                    else
                        text ..= "   Value: " .. W.ReadoutNumber(key.Value, valueStep()) .. (if field.Static
                            then ""
                            else "\nEnvelope: " .. W.ReadoutNumber(key.Envelope))
                    end
                    return field.Path .. " / Key " .. i, text
                end, { Threshold = 5 })
            end
        end
        local function point(k: { Time: number, Value: number }, offset: number)
            return Vector2.new(k.Time, if color then 0.5 else 1 - (k.Value + offset - yLow) / (yHigh - yLow))
        end
        for i, k in list do
            local insetX = math.min(0.49, 15 * app:Scale() / math.max(graph.AbsoluteSize.X, 1))
            local insetY = math.min(0.49, 15 * app:Scale() / math.max(graph.AbsoluteSize.Y, 1))
            handles[i].Position = UDim2.fromScale(
                math.clamp(k.Time, insetX, 1 - insetX),
                if color then 0.5 else math.clamp(point(k, 0).Y, insetY, 1 - insetY)
            )
            W.SetColor(handles[i], "BackgroundColor3", if i == selected then C.Accent else C.Raised)
            W.SetColor(handles[i], "TextColor3", if i == selected then C.Background else C.Text)
            if i < #list and not color then
                local b = list[i + 1]
                W.SetNormalLine(segments[i][1], point(k, 0), point(b, 0), graph, 2)
                W.SetNormalLine(segments[i][2], point(k, k.Envelope), point(b, b.Envelope), graph, 1)
                W.SetNormalLine(segments[i][3], point(k, -k.Envelope), point(b, -b.Envelope), graph, 1)
            end
        end
    end
    W.Watch(scope, app.Revision, refresh)
    table.insert(scope, graph:GetPropertyChangedSignal("AbsoluteSize"):Connect(refresh) :: RBXScriptConnection)
    if color then
        projectGradients(scope, panel, app, field, function()
            selected = 1
        end, modalBody)
    else
        curvePresets(scope, panel, app, field, current, function()
            selected = 1
        end)
    end
end

-- Canonicalize equivalent image IDs without rounding large numeric IDs. Preserve other
-- content strings (including versioned URLs and built-in Roblox textures).
Editors.TextureId = TextureInfo.Normalize

local function textureLines(text: string): { string }
    local list = {}
    for line in (text .. "\n"):gmatch("(.-)\n") do
        local id = Editors.TextureId(line)
        if id ~= "" then
            list[#list + 1] = id
        end
    end
    return list
end
local function flipbookSummary(setup: TextureSetup): string
    local book = setup.Flipbook
    if not book then
        return "Whole image / static crop"
    end
    if setup.NeedsSize then
        return tostring(book.Columns) .. " columns / " .. tostring(book.Frames) .. " frames / size needed"
    end
    return string.format(
        "%d x %d / %d columns / %d frames / %s",
        book.FrameSize.X,
        book.FrameSize.Y,
        book.Columns,
        book.Frames,
        if book.FPS == 0 then "Lifetime" else tostring(book.FPS) .. " FPS"
    )
end
local textureSetupKey = TextureLibrary.SetupKey
local function flipbookSetup(config: Config): TextureBook?
    local book = config.Flipbook
    if not book then
        return nil
    end
    local value = {
        Flipbook = {
            FrameSize = book.FrameSize,
            Columns = book.Columns,
            Frames = book.Frames,
            FPS = book.FPS or 0,
            Loop = book.Loop == true,
            RandomStart = book.RandomStart == true
        },
        ImageRectOffset = config.ImageRectOffset or Vector2.zero
    } :: TextureBook
    value.Key = textureSetupKey(value)
    value.Uses = {}
    return value
end
local function currentTextureSetup(config: Config): TextureSetup
    local value: TextureSetup = flipbookSetup(config)
        or { Flipbook = false, ImageRectOffset = config.ImageRectOffset or Vector2.zero }
    value.ImageRectSize = config.ImageRectSize or Vector2.zero
    return value
end
local function shortTextureText(value: string, limit: number): string
    value = value:gsub("[%c]", " ")
    local stop = utf8.offset(value, limit + 1)
    return if stop then value:sub(1, stop - 1) .. "..." else value
end
local function shortTextureSource(path: string): string
    local parent, leaf = path:match("([^%.]+)%.([^%.]+)$")
    return shortTextureText(if parent then parent .. " / " .. (leaf :: string) else path, 48)
end
function Editors.UsedTextures(
    project: Project,
    sources: { TextureProjectSource }?,
    name: string?,
    catalog: { TextureCatalogItem }?
): { TextureEntry }
    local entries: { TextureEntry }, byId: { [string]: TextureEntry } = {}, {}
    local catalogMaps: { [string]: { Uses: { [string]: TextureUse }, Books: { [string]: TextureBook }, [string]: unknown } } =
        {}
    local function visit(config: Project | Config, kind: string, key: string)
        local layers = config.Layers or { { Config = config :: Config, Name = "Particles" } }
        for _, layer in layers do
            local setup = flipbookSetup(layer.Config)
            local function add(value: string?, field: string)
                local id: string = Editors.TextureId(value)
                if id == "" then
                    return
                end
                local entry = byId[id]
                if not entry then
                    const created: TextureEntry = { Value = id, Uses = {}, Flipbooks = {} }
                    entry = created
                    byId[id] = created
                    entries[#entries + 1] = created
                end
                local layerName = layer.Name or layer.Id or "Particles"
                local location = key
                    .. " / "
                    .. layerName
                    .. (if layer.Enabled == false then " (Disabled)" else "")
                    .. " / "
                    .. field
                for _, use in entry.Uses do
                    if use.Kind == kind and use.Text == location then
                        return
                    end
                end
                local use = {
                    Kind = kind,
                    Text = location,
                    Label = layerName .. " / " .. key,
                    PreviewLifetime = layer.Config.Lifetime
                }
                entry.Uses[#entry.Uses + 1] = use
                if setup then
                    local found: TextureBook?
                    for _, book in entry.Flipbooks do
                        if book.Key == setup.Key then
                            found = book
                            break
                        end
                    end
                    if not found then
                        found = S.Clone(setup)
                        entry.Flipbooks[#entry.Flipbooks + 1] = found
                    end
                    found.Uses[#found.Uses + 1] = use
                end
            end
            add(layer.Config.Texture, "Texture")
            for _, value in layer.Config.Textures or {} do
                add(value, "Textures")
            end
        end
    end
    visit(project, "Current", "Current draft: " .. (name or "Untitled"))
    for _, source in sources or {} do
        visit(source.Config, source.Kind, source.Key)
    end
    for _, item in catalog or {} do
        local id: string, record: TextureRecord = Editors.TextureId(item.Id), item.Record
        if id == "" then
            continue
        end
        local entry = byId[id]
        if not entry then
            const created: TextureEntry = { Value = id, Uses = {}, Flipbooks = {} }
            entry = created
            byId[id] = created
            entries[#entries + 1] = created
        end
        local maps = catalogMaps[id]
        if not maps then
            maps = { Uses = {}, Books = {} }
            catalogMaps[id] = maps
            for _, use in entry.Uses do
                maps.Uses[use.Kind .. "\0" .. use.Text] = use
            end
            for _, book in entry.Flipbooks do
                maps.Books[book.Key] = book
            end
        end
        local function add(setup: TextureSetup, kind: string, label: string, displayLabel: string?)
            local useKey = kind .. "\0" .. label
            local use = maps.Uses[useKey]
            if not use then
                const created: TextureUse = { Kind = kind, Label = displayLabel or label, Text = label }
                use = created
                entry.Uses[#entry.Uses + 1] = created
                maps.Uses[useKey] = created
            end
            setup = S.Clone(setup)
            -- Native grids are resolved again when image dimensions arrive. Keep them
            -- until then; availableBooks merges identical resolved setups.
            local native = if setup.Native then table.clone(setup.Native) else nil
            if native then
                native.Lifetime = nil
            end
            setup.Key = if native then Serialize({ textureSetupKey(setup), native }) else textureSetupKey(setup)
            setup.Uses = { use }
            local existing = maps.Books[setup.Key]
            if existing then
                local seen = maps[setup.Key] :: { [TextureUse]: boolean }?
                if not seen then
                    seen = {}
                    for _, item in existing.Uses do
                        seen[item] = true
                    end
                    maps[setup.Key] = seen
                end
                const uses = seen :: { [TextureUse]: boolean }
                if not uses[use] then
                    existing.Uses[#existing.Uses + 1] = use
                    uses[use] = true
                end
                return
            end
            entry.Flipbooks[#entry.Flipbooks + 1] = setup :: TextureBook
            maps.Books[setup.Key] = setup :: TextureBook
            maps[setup.Key] = { [use] = true }
        end
        if record.Setup then
            add(record.Setup, "Library", "Saved texture setup")
        end
        for i, setup in record.Alternates or {} do
            add(setup, "Library", "Saved alternate texture setup " .. i)
        end
        for _, source in record.Sources do
            local setup = TextureLibrary.NativeSetup(source.Native, record.Size)
            if source.Note then
                setup.Note = source.Note
                setup.NeedsReview = true
            end
            add(setup, "Imported", source.Kind .. " / " .. source.Path, shortTextureSource(source.Path))
        end
        if #entry.Uses == 0 then
            entry.Uses[1] = { Kind = "Library", Label = "Favorite image", Text = "Favorite image" }
        end
    end
    table.sort(entries, function(a: TextureEntry, b: TextureEntry)
        return a.Value < b.Value
    end)
    return entries
end

function Editors.Textures(app: App, field: Field, showSetup: boolean?)
    local pool = field.Kind == "textures"
    local scope, modalBody = app:Modal(if pool then "Textures / Image Pool" else "Choose Texture", 1240, 736, field)
    local window = modalBody.Parent :: Frame
    window.Name = "TextureBrowserWindow"
    window.Size = UDim2.new(1, -24, 1, -24)
    local body: Frame = W.Frame(scope, modalBody, { Name = "TextureBrowserBody" })
    local document, layerId = app.Model.DocumentId, app.Model.SelectedId
    local function canEdit()
        assert(
            document == app.Model.DocumentId and layerId == app.Model.SelectedId,
            "The selected layer changed. Reopen the texture picker."
        )
        assert(not app.Model:IsLocked(), "Unlock this layer to edit its textures")
        local reason = S.UnusedReason(app.Model.Config, field.Path)
        assert(not reason, reason)
    end
    local sources: { TextureProjectSource }, issues: { string }, entries: { TextureEntry }, filtered: { TextureEntry } =
        {}, {}, {}, {}
    local kind, folder, imageType = "All Sources", "", "All Images"
    local alive, generation = true, 0
    local folderButton: TextButton, typeDropdown: TextButton, jumpBox: TextBox, grid: TextureGridApi
    local filtering = false
    table.insert(scope, function()
        alive = false
        generation += 1
    end)
    local lastProject: Project?, lastName: string? = nil, nil
    local poolBox: TextBox, poolCount: TextLabel, idBox: TextBox, poolFlipbookNote: TextLabel
    local pendingBook: TextureSetup?, pendingImage: string? = nil, nil
    local currentImages: { [string]: boolean } = {}
    local render: () -> (), filter: (boolean?) -> (), rebuild: () -> (), choose: (TextureEntry, GuiObject) -> (), availableBooks: (TextureEntry) -> { TextureBook }, openSetup: (string, TextureSetup?) -> ()
    local panel = W.Frame(scope, body, {
        Name = "UsedTextureBrowser",
        Position = UDim2.fromOffset(if pool then 266 else 0, 0),
        Size = UDim2.new(1, if pool then -266 else 0, 1, if pool then 0 else -42)
    })
    local heading = W.Text(scope, panel, "", {
        Name = "UsedTextureCount",
        Position = UDim2.new(0, 0, 1, -28),
        Size = UDim2.new(1, -336, 0, 28),
        TextColor3 = C.Muted,
        TextTruncate = Enum.TextTruncate.AtEnd
    })
    W.Button(scope, panel, "Sources", function()
        SourceManager(scope, modalBody, app, "Images", nil)
    end, { Name = "TextureModuleSources", Position = UDim2.new(1, -230, 0, 0), Size = UDim2.fromOffset(84, 30) })
    W.IconButton(scope, panel, "Import VFX", "Import", function()
        body.Visible = false
        app:HideTooltip()
        TextureSetup.Import(scope, modalBody, app, function()
            body.Visible = true
            rebuild()
        end)
    end, { Name = "ImportVFXTextures", Position = UDim2.new(1, -138, 0, 0), Size = UDim2.fromOffset(100, 30) })
    app:BindTooltip(scope, heading, "Used Images", function()
        local detail = {}
        for i, issue in issues do
            if i > 3 then
                detail[#detail + 1] = "And " .. (#issues - 3) .. " more skipped sources"
                break
            end
            detail[#detail + 1] = issue:sub(1, 160)
        end
        return "Images from your projects, imported VFX and marked ModuleScripts. Configured flipbooks replay in visible thumbnails. Browsing never requests editable-image access.\nImported textures and saved setups are kept in ServerStorage.UIParticleStudio.UIParticleTextureLibrary. Keep that folder when updating the editor, and save the place to retain changes."
            .. (if #detail > 0 then "\n" .. table.concat(detail, "\n") else "")
    end)
    local sourceDropdown
    sourceDropdown = W.Dropdown(scope, panel, app, function()
        return kind
    end, function(value)
        kind = value
        sourceDropdown.Text = value
        filter(true)
    end, {
        "All Sources",
        "Current Project",
        "Saved Projects",
        "In Game",
        "Texture Library",
        "Imported VFX",
        "Module Sources",
        "Favorites"
    }, { Name = "TextureSourceFilter", Position = UDim2.fromOffset(0, 0), Size = UDim2.fromOffset(156, 30) })
    local search: TextBox = W.SearchBox(scope, panel, "", {
        Name = "TextureSearch",
        PlaceholderText = "Search textures",
        Position = UDim2.fromOffset(164, 0),
        Size = UDim2.new(1, -402, 0, 30)
    })
    local scroll = W.Scroll(scope, panel, {
        Name = "UsedTextureGrid",
        Position = UDim2.fromOffset(0, 76),
        Size = UDim2.new(1, 0, 1, -110),
        AutomaticCanvasSize = Enum.AutomaticSize.None,
        ScrollBarThickness = 8
    })
    local empty = W.Text(scope, scroll, "", {
        Name = "NoUsedTextures",
        Position = UDim2.fromOffset(8, 8),
        Size = UDim2.new(1, -24, 0, 100),
        TextWrapped = true,
        TextYAlignment = Enum.TextYAlignment.Top,
        TextColor3 = C.Muted
    })
    W.Text(scope, panel, "Jump to", {
        Position = UDim2.new(1, -280, 1, -28),
        Size = UDim2.fromOffset(54, 28),
        TextColor3 = C.Muted,
        TextSize = 11
    })
    jumpBox = W.Box(scope, panel, "1", function(text)
        local value = tonumber(text)
        if S.Finite(value) and grid then
            grid:Jump(value)
        end
    end, {
        Name = "TextureJumpInput",
        Position = UDim2.new(1, -220, 1, -28),
        Size = UDim2.fromOffset(80, 28),
        TextXAlignment = Enum.TextXAlignment.Center
    })
    app:BindTooltip(
        scope,
        jumpBox,
        "Jump to Image",
        "Enter an image number in the filtered results, or scroll freely through the collection."
    )
    W.Button(scope, panel, "Top", function()
        grid:Jump(1)
    end, { Name = "TextureScrollTop", Position = UDim2.new(1, -132, 1, -28), Size = UDim2.fromOffset(60, 28) })
    W.Button(scope, panel, "Bottom", function()
        grid:Jump(#filtered)
    end, { Name = "TextureScrollBottom", Position = UDim2.new(1, -64, 1, -28), Size = UDim2.fromOffset(64, 28) })
    local function openFolders()
        local inner = Fusion.innerScope(scope)
        local root = W.Frame(inner, modalBody, {
            Name = "TextureFolders",
            BackgroundTransparency = 0,
            BackgroundColor3 = C.Panel
        })
        body.Visible = false
        app:HideTooltip()
        local function close()
            Fusion.doCleanup(inner)
            if alive then
                body.Visible = true
            end
        end
        app:SetModalPage(inner, close, "Source Folders")
        W.IconButton(inner, root, "Back", "Chevron", close, {
            Name = "TextureFoldersBack",
            Size = UDim2.fromOffset(84, 30)
        })
        W.Text(inner, root, "Source Folders", {
            Position = UDim2.fromOffset(98, 0),
            Size = UDim2.new(1, -98, 0, 30),
            Font = Enum.Font.SourceSansSemibold
        })
        local input: TextBox = W.SearchBox(inner, root, "", {
            Name = "TextureFolderSearch",
            PlaceholderText = "Find a source folder or model",
            Position = UDim2.fromOffset(0, 40),
            Size = UDim2.new(1, 0, 0, 32)
        })
        local function select(name)
            folder = name
            folderButton.Text = if name == "" then "All folders" else name
            close()
            filter(true)
        end
        W.Button(inner, root, "All folders", function()
            select("")
        end, {
            Name = "TextureAllFolders",
            Position = UDim2.fromOffset(0, 80),
            Size = UDim2.fromOffset(120, 30)
        })
        W.Text(
            inner,
            root,
            "Counts show unique images, including child folders. An image may belong to several folders.",
            {
                Position = UDim2.fromOffset(132, 80),
                Size = UDim2.new(1, -132, 0, 30),
                TextColor3 = C.Muted,
                TextTruncate = Enum.TextTruncate.AtEnd
            }
        )
        local list = W.Scroll(inner, root, {
            Name = "TextureFolderList",
            Position = UDim2.fromOffset(0, 120),
            Size = UDim2.new(1, 0, 1, -160),
            AutomaticCanvasSize = Enum.AutomaticSize.None
        })
        local label = W.Text(inner, root, "", {
            Name = "TextureFolderPage",
            Position = UDim2.new(0, 100, 1, -30),
            Size = UDim2.new(1, -200, 0, 30),
            TextXAlignment = Enum.TextXAlignment.Center,
            TextColor3 = C.Muted
        })
        local _, all = app.TextureLibrary:Index()
        local matching: { TextureFolder } = {}
        local current = 1
        local controls: { { Button: TextButton, Item: TextureFolder } } = {}
        local draw: () -> ()
        draw = function()
            local pages = math.max(1, math.ceil(#matching / 20))
            current = math.clamp(current, 1, pages)
            label.Text = #matching .. " folders / Page " .. current .. " / " .. pages
            local count = math.min(20, math.max(0, #matching - (current - 1) * 20))
            for i = 1, count do
                local row = controls[i]
                if not row then
                    const created = {} :: { Button: TextButton, Item: TextureFolder }
                    row = created
                    controls[i] = created
                    created.Button = W.Button(inner, list, "", function()
                        select(created.Item.Name)
                    end, {
                        Name = "TextureFolder" .. i,
                        Position = UDim2.fromOffset(0, (i - 1) * 40),
                        Size = UDim2.new(1, -8, 0, 32),
                        TextXAlignment = Enum.TextXAlignment.Left,
                        TextTruncate = Enum.TextTruncate.AtEnd
                    })
                    app:BindTooltip(inner, created.Button, "Source Folder", function()
                        return created.Item.Name .. "\n" .. created.Item.Count .. " unique images"
                    end)
                end
                row.Item = matching[(current - 1) * 20 + i]
                row.Button.Visible = true
                row.Button.Text = row.Item.Count .. " images  /  " .. row.Item.Name
            end
            for i = count + 1, #controls do
                controls[i].Button.Visible = false
            end
            list.CanvasSize = UDim2.fromOffset(0, count * 40 + W.Metrics.ScrollTop + W.Metrics.ScrollBottom)
        end
        W.Button(inner, root, "Previous", function()
            current -= 1
            draw()
        end, {
            Name = "TextureFolderPrevious",
            Position = UDim2.new(0, 0, 1, -30),
            Size = UDim2.fromOffset(88, 30)
        })
        W.Button(inner, root, "Next", function()
            current += 1
            draw()
        end, {
            Name = "TextureFolderNext",
            Position = UDim2.new(1, -88, 1, -30),
            Size = UDim2.fromOffset(88, 30)
        })
        local function update()
            local query = input.Text:lower()
            matching = {}
            for _, item in all do
                if query == "" or item.Name:lower():find(query, 1, true) then
                    matching[#matching + 1] = item
                end
            end
            current = 1
            list.CanvasPosition = Vector2.zero
            draw()
        end
        table.insert(inner, input:GetPropertyChangedSignal("Text"):Connect(update))
        update()
    end
    folderButton = W.IconButton(scope, panel, "All folders", "Search", openFolders, {
        Name = "TextureFolderFilter",
        Position = UDim2.fromOffset(0, 38),
        Size = UDim2.fromOffset(220, 30),
        TextTruncate = Enum.TextTruncate.AtEnd
    })
    app:BindTooltip(scope, folderButton, "Source Folders", function()
        return (if folder == "" then "Browse imported source folders and models." else folder)
            .. "\nFolder counts include descendants. Texture IDs remain deduplicated across folders."
    end)
    typeDropdown = W.Dropdown(scope, panel, app, function()
        return imageType
    end, function(value)
        imageType = value
        typeDropdown.Text = value
        filter(true)
    end, { "All Images", "Has Flipbook", "No Flipbook" }, {
        Name = "TextureTypeFilter",
        Position = UDim2.fromOffset(228, 38),
        Size = UDim2.fromOffset(132, 30)
    })
    local density
    W.Text(scope, panel, "Size", {
        Position = UDim2.new(1, -250, 0, 38),
        Size = UDim2.fromOffset(38, 30),
        TextColor3 = C.Muted,
        TextSize = 11
    })
    density = W.Dropdown(scope, panel, app, function()
        return app.TextureThumbnailSize or "Small"
    end, function(value)
        density.Text = value
        grid:Size(value)
    end, { "Small", "Medium", "Large" }, {
        Name = "TextureThumbnailSize",
        Position = UDim2.new(1, -204, 0, 38),
        Size = UDim2.fromOffset(132, 30)
    })
    app:BindTooltip(
        scope,
        density,
        "Thumbnail Size",
        "Small shows more images. Medium and Large make individual textures easier to inspect."
    )
    W.Button(scope, panel, "Reset", function()
        folder = ""
        imageType = "All Images"
        kind = "All Sources"
        folderButton.Text = "All folders"
        typeDropdown.Text = imageType
        sourceDropdown.Text = kind
        search.Text = ""
        filter(true)
    end, { Name = "TextureResetFilters", Position = UDim2.new(1, -64, 0, 38), Size = UDim2.fromOffset(64, 30) })
    local function applySetup(config: Config, setup: TextureSetup?): Config
        if setup then
            config.Flipbook = if setup.Flipbook == false then nil else S.Clone(setup.Flipbook)
            config.ImageRectOffset = setup.ImageRectOffset
            if setup.ImageRectSize ~= nil then
                config.ImageRectSize = setup.ImageRectSize
            end
        end
        return config
    end
    local function applyTexture(value: string, setup: TextureSetup?)
        canEdit()
        app.Model:Transform(function(config)
            return applySetup(S.Set(config, field.Path, value), setup)
        end, nil, "Use texture")
        app:CloseModal()
    end
    local function selectedIds()
        local selected = {}
        for _, value in
            if pool then textureLines(poolBox.Text) else { Editors.TextureId(S.Get(app.Model.Config, field.Path)) }
        do
            selected[value] = true
        end
        return selected
    end
    local function finishChoice(value: string, setup: TextureSetup?)
        canEdit()
        if not pool then
            applyTexture(value, setup)
            return
        end
        local list = textureLines(poolBox.Text)
        if not table.find(list, value) then
            list[#list + 1] = value
        end
        if setup then
            pendingBook, pendingImage = S.Clone(setup), value
        end
        poolBox.Text = table.concat(list, "\n")
        rebuild()
    end
    openSetup = function(value: string, setup: TextureSetup?)
        canEdit()
        value = Editors.TextureId(value)
        assert(value ~= "", "Enter an image ID to configure")
        body.Visible = false
        app:HideTooltip()
        TextureSetup.Open(scope, modalBody, app, value, setup, function()
            body.Visible = true
            rebuild()
        end, function(result)
            finishChoice(value, result)
        end)
    end
    local function useChoice(value: string, setup: TextureSetup?)
        if setup and (setup.NeedsSize or setup.NeedsReview or (setup.Note and setup.Note ~= "")) then
            openSetup(value, setup)
        else
            finishChoice(value, setup)
        end
    end
    choose = function(entry: TextureEntry, anchor: GuiObject)
        app:Try(function()
            canEdit()
            local value = entry.Value
            if pool and selectedIds()[value] then
                local result = {}
                for _, id in textureLines(poolBox.Text) do
                    if id ~= value then
                        result[#result + 1] = id
                    end
                end
                if pendingImage == value then
                    pendingBook, pendingImage = nil, nil
                end
                poolBox.Text = table.concat(result, "\n")
                rebuild()
                return
            end
            local books = availableBooks(entry)
            if #books <= 1 then
                useChoice(value, books[1])
                return
            end
            local options = { "Keep current flipbook" }
            for i, book in books do
                options[#options + 1] = i .. ". " .. flipbookSummary(book) .. " / " .. book.Uses[1].Label
            end
            app:ShowDropdown(anchor, options, options[1], function(selected)
                local index = table.find(options, selected)
                assert(index, "Unknown flipbook setup")
                useChoice(value, if index == 1 then nil else books[index - 1])
            end, 540)
        end)
    end
    if pool then
        W.Frame(scope, body, {
            Position = UDim2.fromOffset(258, 0),
            Size = UDim2.new(0, 1, 1, 0),
            BackgroundTransparency = 0,
            BackgroundColor3 = C.Border
        })
        poolCount = W.Text(scope, body, "Image pool", {
            Name = "TexturePoolCount",
            Size = UDim2.fromOffset(250, 28),
            Font = Enum.Font.SourceSansSemibold
        })
        local hint: TextLabel =
            W.Text(scope, body, "Click thumbnails to add or remove. You can also enter one ID per line.", {
                Name = "TexturePoolHint",
                Position = UDim2.fromOffset(0, 36),
                Size = UDim2.fromOffset(250, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                TextWrapped = true,
                TextYAlignment = Enum.TextYAlignment.Top,
                TextColor3 = C.Muted
            })
        local textScroll = W.Scroll(scope, body, {
            Name = "TexturePoolInputScroll",
            Position = UDim2.fromOffset(0, 128),
            Size = UDim2.new(0, 250, 1, -224)
        })
        poolBox = W.Box(scope, textScroll, table.concat(S.Get(app.Model.Config, field.Path, false) or {}, "\n"), nil, {
            Name = "TexturePoolInput",
            Size = UDim2.new(1, 0, 0, 392),
            AutomaticSize = Enum.AutomaticSize.Y,
            MultiLine = true,
            TextYAlignment = Enum.TextYAlignment.Top,
            TextWrapped = true,
            Font = Enum.Font.Code
        })
        local function layoutPool()
            local scale = math.max(app:Scale(), 0.001)
            local top = math.max(128, 48 + hint.AbsoluteSize.Y / scale)
            textScroll.Position = UDim2.fromOffset(0, top)
            textScroll.Size = UDim2.new(0, 250, 1, -top - 96)
            poolBox.Size = UDim2.new(
                1,
                0,
                0,
                math.max(80, textScroll.AbsoluteSize.Y / scale - W.Metrics.ScrollTop - W.Metrics.ScrollBottom)
            )
        end
        table.insert(scope, hint:GetPropertyChangedSignal("AbsoluteSize"):Connect(layoutPool))
        layoutPool()
        poolFlipbookNote = W.Text(scope, body, "", {
            Name = "PendingPoolFlipbook",
            Position = UDim2.new(0, 0, 1, -88),
            Size = UDim2.fromOffset(250, 44),
            TextSize = 10,
            TextColor3 = C.Muted,
            TextWrapped = true,
            TextYAlignment = Enum.TextYAlignment.Top
        })
        app:BindTooltip(scope, poolFlipbookNote, "Pool Flipbook", function()
            return "Every image in a layer's pool shares one Flipbook. Selecting an image with a saved setup stages that setup for the whole pool. The last chosen setup wins. Apply commits image IDs and settings together; Cancel keeps both unchanged.\n\n"
                .. (
                    if pendingBook
                        then flipbookSummary(pendingBook)
                        else "Keeping the current layer's flipbook settings."
                )
        end)
        W.Button(scope, body, "Apply texture pool", function()
            app:Try(function()
                canEdit()
                local list = textureLines(poolBox.Text)
                local config = S.Set(app.Model.Config, field.Path, if #list == 0 then nil else list)
                app.Model:Transform(function(current)
                    return applySetup(
                        S.Set(current, field.Path, config.Textures),
                        if pendingImage and table.find(list, pendingImage) then pendingBook else nil
                    )
                end, nil, "Use texture pool")
                app:CloseModal()
            end)
        end, {
            Name = "ApplyTexturePool",
            Position = UDim2.new(0, 86, 1, -34),
            Size = UDim2.fromOffset(164, 34),
            BackgroundColor3 = C.Accent,
            TextColor3 = C.Background
        })
        W.Button(scope, body, "Cancel", function()
            app:CloseModal()
        end, { Name = "CancelTexturePool", Position = UDim2.new(0, 0, 1, -34), Size = UDim2.fromOffset(78, 34) })
    else
        idBox = W.ClippedBox(scope, body, S.Get(app.Model.Config, field.Path), nil, {
            Name = "TextureManualId",
            PlaceholderText = "Image ID or content URL",
            Position = UDim2.new(0, 0, 1, -34),
            Size = UDim2.new(1, -228, 0, 34)
        })
        W.Button(scope, body, "Setup", function()
            app:Try(function()
                const id: string = Editors.TextureId(idBox.Text)
                const setup: TextureSetup? = if id == Editors.TextureId(app.Model.Config.Texture)
                    then currentTextureSetup(app.Model.Config)
                    else nil
                openSetup(id, setup)
            end)
        end, {
            Name = "SetupManualTexture",
            Position = UDim2.new(1, -216, 1, -34),
            Size = UDim2.fromOffset(84, 34)
        })
        W.Button(scope, body, "Use image", function()
            app:Try(function()
                applyTexture(Editors.TextureId(idBox.Text))
            end)
        end, {
            Name = "ApplyTextureId",
            Position = UDim2.new(1, -120, 1, -34),
            Size = UDim2.fromOffset(120, 34),
            BackgroundColor3 = C.Accent,
            TextColor3 = C.Background
        })
    end
    local function matches(use: TextureUse, query: string, value: string): boolean
        local included = kind == "All Sources"
            or kind == "Favorites"
            or (kind == "Current Project" and use.Kind == "Current")
            or (kind == "Saved Projects" and use.Kind == "Master")
            or (kind == "In Game" and use.Kind == "Runtime")
            or (kind == "Texture Library" and (use.Kind == "Library" or use.Kind == "Imported"))
            or (kind == "Imported VFX" and use.Kind == "Imported")
            or (kind == "Module Sources" and use.Kind == "Module")
        return included
            and (
                query == ""
                or value:lower():find(query, 1, true) ~= nil
                or use.Text:lower():find(query, 1, true) ~= nil
            )
    end
    local function fullEntry(entry: TextureEntry): TextureEntry
        if not entry.Summary then
            return entry
        end
        local record = app.TextureLibrary:Get(entry.Value)
        local result = if record
            then Editors.UsedTextures({ Layers = {} }, nil, nil, { { Id = entry.Value, Record = record } })[1]
            else { Value = entry.Value, Uses = {}, Flipbooks = {} }
        for _, use in entry.Uses do
            result.Uses[#result.Uses + 1] = use
        end
        for _, book in entry.Flipbooks do
            result.Flipbooks[#result.Flipbooks + 1] = book
        end
        result.Summary = entry.Summary
        return result
    end
    local function moduleMatches(entry: TextureEntry, query: string): boolean
        for _, use in entry.Uses do
            if use.Kind == "Module" and matches(use, query, entry.Value) then
                return true
            end
        end
        return false
    end
    availableBooks = function(entry: TextureEntry): { TextureBook }
        local result: { TextureBook }, seen: { [string]: TextureBook } = {}, {}
        local query = search.Text:lower():match("^%s*(.-)%s*$") :: string
        local size = app.TextureInfo:Peek(entry.Value).Size
        local cacheKey = kind .. "\0" .. query .. "\0" .. (if size then size.X .. "," .. size.Y else "unknown")
        if entry.BookCacheKey == cacheKey and entry.BookCache then
            return entry.BookCache
        end
        local fromModule = moduleMatches(entry, query)
        for _, book in entry.Flipbooks do
            for _, use in book.Uses do
                if fromModule or matches(use, query, entry.Value) then
                    local prepared = if book.Native
                        then TextureLibrary.NativeSetup(book.Native, size)
                        else S.Clone(book)
                    prepared.Key = textureSetupKey(prepared)
                    prepared.Uses = table.clone(book.Uses)
                    if book.NeedsReview then
                        prepared.NeedsReview = true
                        prepared.Note = book.Note
                    end
                    local existing = seen[prepared.Key]
                    if existing then
                        for _, origin in prepared.Uses do
                            if not table.find(existing.Uses, origin) then
                                existing.Uses[#existing.Uses + 1] = origin
                            end
                        end
                        existing.NeedsReview = existing.NeedsReview or prepared.NeedsReview
                        if
                            prepared.Note
                            and prepared.Note ~= ""
                            and not (existing.Note or ""):find(prepared.Note, 1, true)
                        then
                            existing.Note = (
                                if existing.Note and existing.Note ~= "" then existing.Note .. "\n" else ""
                            ) .. prepared.Note
                        end
                    else
                        seen[prepared.Key] = prepared
                        result[#result + 1] = prepared
                    end
                    break
                end
            end
        end
        entry.BookCacheKey, entry.BookCache = cacheKey, result
        return result
    end
    local function textureTooltip(entry: TextureEntry): string
        local info = app.TextureInfo:Peek(entry.Value)
        local record = app.TextureLibrary:Get(entry.Value)
        local lines = { shortTextureText(entry.Value, 64) }
        local detail = {}
        if info.Size then
            detail[#detail + 1] = TextureInfo.Label(info)
        end
        if #entry.Flipbooks > 0 or (entry.Summary and entry.Summary.Animated) then
            detail[#detail + 1] = "Flipbook"
        end
        if #detail > 0 then
            lines[#lines + 1] = table.concat(detail, " / ")
        end
        local source = if record and record.Sources[1]
            then shortTextureSource(record.Sources[1].Path)
            else if entry.Uses[1] then shortTextureText(entry.Uses[1].Label, 48) else nil
        local uses = (if record then #record.Sources else 0) + #entry.Uses
        if source then
            lines[#lines + 1] = source .. (if uses > 1 then " (+" .. (uses - 1) .. " uses)" else "")
        end
        lines[#lines + 1] = if pool then "Click to add or remove." else "Click to use."
        return table.concat(lines, "\n")
    end
    local function thumbnailSetup(entry: TextureEntry): (TextureSetup | Config | nil, number | NumberRange | nil)
        -- Resolve only mounted, visible tiles. Do not expand every source/use or call
        -- availableBooks here: one imported image may have thousands of uses.
        local function ready(setup: TextureSetup?): boolean?
            return setup
                and type(setup.Flipbook) == "table"
                and not setup.NeedsReview
                and (not setup.NeedsSize or (setup.Native and setup.Native.Layout ~= "None"))
        end
        local config = app.Model.Config
        local currentAllowed = kind == "All Sources" or kind == "Current Project" or kind == "Favorites"
        if currentAllowed then
            if pendingImage == entry.Value and ready(pendingBook) then
                return pendingBook, config.Lifetime
            end
            if config.Flipbook and currentImages[entry.Value] then
                return config, config.Lifetime
            end
        end
        local catalogAllowed = kind == "All Sources"
            or kind == "Texture Library"
            or kind == "Imported VFX"
            or kind == "Favorites"
            or kind == "Module Sources"
        local record = if catalogAllowed then app.TextureLibrary:Get(entry.Value) else nil
        if record and ready(record.Setup) then
            return record.Setup, config.Lifetime
        end
        local query = search.Text:lower():match("^%s*(.-)%s*$") :: string
        for _, book in entry.Flipbooks do
            if ready(book) then
                for _, use in book.Uses do
                    if moduleMatches(entry, query) or matches(use, query, entry.Value) then
                        return book, use.PreviewLifetime or config.Lifetime
                    end
                end
            end
        end
        if record then
            for _, book in record.Alternates or {} do
                if ready(book) then
                    return book, config.Lifetime
                end
            end
            local native = entry.Summary and entry.Summary.PreviewNative
            if native then
                local size = app.TextureInfo:Peek(entry.Value).Size
                return TextureLibrary.NativeSetup(native, size), native.Lifetime or config.Lifetime
            end
        end
        return nil, nil
    end
    local function removeTexture(entry: TextureEntry)
        local id = entry.Value
        local inner = Fusion.innerScope(scope)
        local open = true
        local busy = false
        body.Visible = false
        app:HideTooltip()
        local veil = W.Frame(inner, modalBody, {
            Name = "RemoveTextureConfirmation",
            Active = true,
            BackgroundTransparency = 0,
            BackgroundColor3 = C.Panel
        })
        local card = W.Frame(inner, veil, {
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromScale(0.5, 0.5),
            Size = UDim2.new(1, -40, 0, 260)
        })
        inner:New "UISizeConstraint" { Parent = card, MaxSize = Vector2.new(620, 260) }
        local function close()
            if not open or busy then
                return
            end
            Fusion.doCleanup(inner)
            if alive then
                body.Visible = true
            end
        end
        table.insert(inner, function()
            open = false
        end)
        app:SetModalPage(inner, close, "Remove Texture")
        W.Text(inner, card, "Remove this texture?", {
            Name = "RemoveTextureHeading",
            Size = UDim2.new(1, 0, 0, 32),
            TextSize = 16,
            Font = Enum.Font.SourceSansSemibold
        })
        W.Text(inner, card, id, {
            Name = "RemoveTextureId",
            Position = UDim2.fromOffset(0, 42),
            Size = UDim2.new(1, 0, 0, 30),
            TextColor3 = C.Muted,
            TextTruncate = Enum.TextTruncate.AtEnd
        })
        W.Text(
            inner,
            card,
            "Remove it from the texture browser and delete its saved dimensions, flipbook setups, favorites, and imported sources. Existing effects and the Roblox asset stay unchanged. Import it again or save a new setup to restore it.",
            {
                Name = "RemoveTextureMessage",
                Position = UDim2.fromOffset(0, 84),
                Size = UDim2.new(1, 0, 0, 118),
                TextWrapped = true,
                TextYAlignment = Enum.TextYAlignment.Top
            }
        )
        local cancel = W.Button(inner, card, "Cancel", close, {
            Name = "CancelRemoveTexture",
            Position = UDim2.new(1, -260, 1, -36),
            Size = UDim2.fromOffset(112, 36)
        })
        local remove
        remove = W.IconButton(inner, card, "Remove", "Delete", function()
            if busy then
                return
            end
            busy = true
            remove.Interactable = false
            cancel.Interactable = false
            local ok, err = pcall(function()
                app.TextureLibrary:Remove(id)
            end)
            if not open or not alive then
                return
            end
            busy = false
            if ok then
                close()
                app:Status("Texture removed. Save the place to keep this change.")
            else
                remove.Interactable = true
                cancel.Interactable = true
                app:Status(tostring(err), true)
            end
        end, {
            Name = "ConfirmRemoveTexture",
            Position = UDim2.new(1, -136, 1, -36),
            Size = UDim2.fromOffset(136, 36),
            BackgroundColor3 = C.Error,
            TextColor3 = C.Background
        })
    end
    grid = TextureGrid.new(scope, scroll, app, {
        Preview = thumbnailSetup,
        Choose = function(entry, anchor)
            choose(fullEntry(entry), anchor)
        end,
        Setup = function(entry)
            app:Try(function()
                canEdit()
                local value = entry.Value
                local saved = app.TextureLibrary:Get(value)
                local books = availableBooks(fullEntry(entry))
                local current = if value == Editors.TextureId(app.Model.Config.Texture)
                        or table.find(app.Model.Config.Textures or {}, value)
                    then flipbookSetup(app.Model.Config)
                    else nil
                openSetup(value, current or (if saved then saved.Setup else nil) or books[1])
            end)
        end,
        Favorite = function(entry)
            app:Try(function()
                local record = app.TextureLibrary:Get(entry.Value)
                app.TextureLibrary:SetFavorite(entry.Value, not (record and record.Favorite == true))
            end)
        end,
        Delete = removeTexture,
        IsFavorite = function(entry)
            local record = app.TextureLibrary:Get(entry.Value)
            return record ~= nil and record.Favorite == true
        end,
        Tooltip = textureTooltip,
        Range = function(first: number, last: number, total: number)
            if filtering then
                return
            end
            heading.Text = first
                .. " - "
                .. last
                .. " of "
                .. total
                .. " images"
                .. (if #issues > 0 then " / " .. #issues .. " sources skipped" else "")
            if not jumpBox:IsFocused() then
                jumpBox.Text = tostring(math.max(1, first))
            end
        end
    })
    table.insert(
        scope,
        body:GetPropertyChangedSignal("Visible"):Connect(function()
            grid:Show(body.Visible)
        end)
    )
    render = function()
        if not alive or filtering then
            return
        end
        local selected = selectedIds()
        grid:Select(selected)
        if pool then
            poolCount.Text = "Image pool (" .. #textureLines(poolBox.Text) .. ")"
            if pendingImage and not selected[pendingImage] then
                pendingBook, pendingImage = nil, nil
            end
            poolFlipbookNote.Text = if pendingBook
                then "Shared flipbook: " .. flipbookSummary(pendingBook)
                else "Flipbook: keep current layer settings"
        end
        empty.Visible = #filtered == 0
        empty.Text = if #entries == 0
            then "No textures yet. Enter an image ID or import a VFX folder."
            else "No matching textures. Try another search or reset the filters."
    end
    filter = function(reset)
        if not alive then
            return
        end
        generation += 1
        local request = generation
        if reset then
            scroll.CanvasPosition = Vector2.zero
            app:HideTooltip()
        end
        local query = search.Text:lower():match("^%s*(.-)%s*$") :: string
        local snapshot = entries
        local function run()
            local result = {}
            local last = os.clock()
            for i, entry in snapshot do
                if not alive or generation ~= request then
                    return
                end
                local summary = entry.Summary
                local animated = #entry.Flipbooks > 0 or (summary and summary.Animated)
                local allowed = (folder == "" or (summary and summary.Folders[folder]))
                    and (kind ~= "Favorites" or (summary and summary.Favorite))
                    and (
                        imageType == "All Images"
                        or (imageType == "Has Flipbook" and animated)
                        or (imageType == "No Flipbook" and not animated)
                    )
                if allowed then
                    local found = false
                    for _, use in entry.Uses do
                        if matches(use, query, entry.Value) then
                            found = true
                            break
                        end
                    end
                    local catalog = summary
                        and (
                            kind == "All Sources"
                            or kind == "Texture Library"
                            or kind == "Favorites"
                            or (kind == "Imported VFX" and summary.Imported)
                        )
                    if not found and catalog and summary then
                        found = query == "" or summary.Search:find(query, 1, true) ~= nil
                    end
                    if found then
                        result[#result + 1] = entry
                    end
                end
                if #snapshot > 1000 and i % 256 == 0 and task.wait and os.clock() - last >= 0.008 then
                    task.wait()
                    last = os.clock()
                end
            end
            if not alive or request ~= generation then
                return
            end
            filtered = result
            filtering = false
            grid:Enable(true)
            grid:Set(filtered, selectedIds())
            render()
        end
        filtering = true
        if #snapshot > 1000 then
            heading.Text = "Searching..."
            grid:Enable(false)
            task.defer(run)
        else
            run()
        end
    end
    rebuild = function()
        if not alive then
            return
        end
        currentImages = { [Editors.TextureId(app.Model.Config.Texture)] = true }
        for _, value in app.Model.Config.Textures or {} do
            currentImages[Editors.TextureId(value)] = true
        end
        local all = table.clone(sources)
        if pool then
            all[#all + 1] = {
                Kind = "Current",
                Key = "Pending image pool",
                Config = { Textures = textureLines(poolBox.Text) } :: Config
            }
        end
        entries = Editors.UsedTextures(app.Model.Project, all, app.Name)
        local byId = {}
        local visibleEntries = {}
        for _, entry in entries do
            if not app.TextureLibrary:IsRemoved(entry.Value) then
                byId[entry.Value] = entry
                visibleEntries[#visibleEntries + 1] = entry
            end
        end
        entries = visibleEntries
        for _, source in app.AssetSources.Images do
            if app.TextureLibrary:IsRemoved(source.Value) then
                continue
            end
            local entry = byId[source.Value]
            if not entry then
                entry = { Value = source.Value, Uses = {}, Flipbooks = {} }
                byId[source.Value] = entry
                entries[#entries + 1] = entry
            end
            entry.Uses[#entry.Uses + 1] = { Kind = "Module", Text = source.Search, Label = source.Label }
        end
        local catalog = app.TextureLibrary:Index()
        for _, summary in catalog do
            local entry = byId[summary.Id]
            if not entry then
                entry = { Value = summary.Id, Uses = {}, Flipbooks = {} }
                entries[#entries + 1] = entry
                byId[summary.Id] = entry
            end
            entry.Summary = summary
        end
        table.sort(entries, function(a: TextureEntry, b: TextureEntry)
            return a.Value < b.Value
        end)
        filter()
    end
    local function refresh()
        sources = {}
        issues = {}
        local refreshed, err = pcall(function()
            app.TextureLibrary:Refresh(function()
                return not alive
            end)
        end)
        if not alive then
            return
        end
        if not refreshed then
            issues[#issues + 1] = "Texture library: " .. tostring(err)
        end
        for _, sourceKind in { "Master", "Runtime" } do
            local ok, list, skipped = pcall(Project.List, sourceKind, true)
            if ok then
                for _, entry in list do
                    sources[#sources + 1] = entry
                end
                for _, issue in skipped do
                    issues[#issues + 1] = sourceKind .. " / " .. issue.Key .. ": " .. issue.Message
                end
            else
                issues[#issues + 1] = sourceKind .. ": " .. tostring(list)
            end
        end
        scroll.CanvasPosition = Vector2.zero
        rebuild()
        if app.TextureLibrary.Warning then
            app:Status(app.TextureLibrary.Warning)
        end
    end
    local refreshButton = W.Button(scope, panel, "", function()
        app:Try(function()
            refresh()
            app.AssetSources:Refresh(true)
        end)
    end, { Name = "RefreshUsedTextures", Position = UDim2.new(1, -30, 0, 0), Size = UDim2.fromOffset(30, 30) })
    W.Icon(scope, refreshButton, "Replay", C.Text)
    app:BindTooltip(
        scope,
        refreshButton,
        "Refresh Textures",
        "Reload projects, the texture catalog, and marked ModuleScript sources. This does not request image dimensions."
    )
    table.insert(
        scope,
        search:GetPropertyChangedSignal("Text"):Connect(function()
            filter(true)
        end)
    )
    if pool then
        -- Update selection immediately, but request newly typed image IDs only after
        -- leaving the input, not on every partial numeric keystroke.
        const textChanged: RBXScriptConnection = poolBox:GetPropertyChangedSignal("Text"):Connect(render)
        const focusLost: RBXScriptConnection = poolBox.FocusLost:Connect(rebuild)
        table.insert(scope, textChanged)
        table.insert(scope, focusLost)
    end
    W.Watch(scope, app.Revision, function()
        if document ~= app.Model.DocumentId or layerId ~= app.Model.SelectedId then
            app:CloseModal()
            return
        end
        if lastProject ~= app.Model.Project or lastName ~= app.Name then
            lastProject = app.Model.Project
            lastName = app.Name
            rebuild()
        end
    end)
    app:Try(refresh)
    app.TextureLibrary:Watch(scope, rebuild)
    local sourceRevision = app.AssetSources.Revision
    app.AssetSources:Watch(scope, function()
        if alive and sourceRevision ~= app.AssetSources.Revision then
            sourceRevision = app.AssetSources.Revision
            rebuild()
        end
    end)
    task.defer(function()
        if alive then
            app.AssetSources:Refresh(false)
        end
    end)
    if showSetup then
        app:Try(function()
            local value = if pool then (app.Model.Config.Textures or {})[1] else app.Model.Config.Texture
            if value and value ~= "" then
                openSetup(value, currentTextureSetup(app.Model.Config))
            else
                app:Status("Enter or choose an image before opening Setup", true)
            end
        end)
    end
end

function Editors.List(app: App, field: Field)
    if field.Kind == "textures" then
        Editors.Textures(app, field)
        return
    end
    local scope, body = app:Modal(field.Path .. "  /  Edit list", 690, 560, field)
    W.Text(scope, body, "Points are offsets from Origin. Drag the same numbered handles in the preview.", {
        TextColor3 = C.Muted,
        TextSize = 11
    })
    local scroll = W.Scroll(scope, body, { Position = UDim2.fromOffset(0, 40), Size = UDim2.new(1, 0, 1, -110) })
    local listScope: Scope? = nil
    local lastCount = 0
    local function points()
        return S.Get(app.Model.Config, field.Path)
    end
    local function change(i, axis, n)
        local list = S.Clone(points())
        local v = list[i]
        list[i] = if axis == 1 then Vector2.new(n, v.Y) else Vector2.new(v.X, n)
        app.Model:Set(field.Path, list)
    end
    local function refresh()
        if #points() == lastCount then
            return
        end
        lastCount = #points()
        if listScope then
            Fusion.doCleanup(listScope)
        end
        listScope = Fusion.innerScope(scope)
        W.List(listScope, scroll, 6)
        for i = 1, lastCount do
            local row = W.Frame(listScope, scroll, { Size = UDim2.new(1, -6, 0, 32), LayoutOrder = i })
            W.Text(listScope, row, tostring(i), { Size = UDim2.fromOffset(32, 28), TextColor3 = C.Accent })
            for axis = 1, 2 do
                W.Number(listScope, row, app, function()
                    local v = points()[i]
                    return if axis == 1 then v.X else v.Y
                end, function(n)
                    change(i, axis, n)
                end, {
                    Position = UDim2.new((axis - 1) * 0.4, 36, 0, 0),
                    Size = UDim2.new(0.4, -8, 0, 28)
                }, { Step = if (app.Model.Config.Space or "Offset") == "Scale" then 0.01 else 1 })
            end
            local moveUp = W.Button(listScope, row, "", function()
                app:Try(function()
                    if i == 1 then
                        return
                    end
                    local list = S.Clone(points())
                    list[i], list[i - 1] = list[i - 1], list[i]
                    app.Model:Set(field.Path, list)
                end)
            end, {
                Name = "MovePointUp",
                Position = UDim2.new(1, -48, 0, 0),
                Size = UDim2.fromOffset(22, 28)
            })
            W.Icon(listScope, moveUp, "Chevron", C.Text, { Rotation = -90, Size = UDim2.fromOffset(12, 12) })
            local moveDown = W.Button(listScope, row, "", function()
                app:Try(function()
                    if i == #points() then
                        return
                    end
                    local list = S.Clone(points())
                    list[i], list[i + 1] = list[i + 1], list[i]
                    app.Model:Set(field.Path, list)
                end)
            end, {
                Name = "MovePointDown",
                Position = UDim2.new(1, -22, 0, 0),
                Size = UDim2.fromOffset(22, 28)
            })
            W.Icon(listScope, moveDown, "Chevron", C.Text, { Rotation = 90, Size = UDim2.fromOffset(12, 12) })
        end
    end
    W.Watch(scope, app.Revision, refresh)
    W.IconButton(scope, body, "Add point / segment", "New", function()
        app:Try(function()
            local list = S.Clone(points())
            local n = #list
            local extra = if S.Get(app.Model.Config, "Path.Kind") == "Bezier" and n >= 4 then 3 else 1
            local step = if (app.Model.Config.Space or "Offset") == "Scale"
                then Vector2.new(0.1, 0)
                else Vector2.new(50, 0)
            for _ = 1, extra do
                table.insert(list, list[#list] + step)
            end
            app.Model:Set(field.Path, list)
        end)
    end, { Position = UDim2.new(0, 0, 1, -36), Size = UDim2.fromOffset(164, 30) })
    W.IconButton(scope, body, "Remove last segment", "Delete", function()
        app:Try(function()
            local list = S.Clone(points())
            assert(#list > 2, "A path needs at least two points")
            local remove = if S.Get(app.Model.Config, "Path.Kind") == "Bezier" and #list >= 7 then 3 else 1
            for _ = 1, remove do
                table.remove(list)
            end
            app.Model:Set(field.Path, list)
        end)
    end, { Position = UDim2.new(0, 178, 1, -36), Size = UDim2.fromOffset(175, 30) })
end
return Editors
