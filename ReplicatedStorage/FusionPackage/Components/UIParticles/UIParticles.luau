-- Fusion 0.3 component. Location-independent; Fusion lives in ReplicatedStorage. Returns
-- (Frame, Controller); both returns are safe in a Fusion [Children] list. See
-- UIParticles-README.md for coordinate/API details.
local Fusion = require("@packages/Fusion")
local RunService = game:GetService("RunService")
local AllocationPolicy = require(script.Parent:WaitForChild("AllocationPolicy"))
local GradientBlend = require(script.Parent:WaitForChild("GradientBlend"))
type Scope =
    Fusion.Scope<{ Computed: typeof(Fusion.Computed), New: typeof(Fusion.New), Observer: typeof(Fusion.Observer) }>
export type Range = number | NumberRange
export type Curve = number | NumberSequence
export type Path = {
    Kind: ("Bezier" | "Polyline")?,
    Points: { Vector2 }, -- Offsets from Origin, in Space units.
    Progress: Curve?, -- Normalized lifetime -> path progress, clamped to [0, 1].
    ConstantSpeed: boolean?, -- Arc-length remapping; Progress still controls timing.
    Samples: number?
}
export type GradientConfig = {
    BlendColor: (Color3 | false)?, -- false explicitly suppresses a saved blend.
    BlendOpacity: number?, -- 0 = original gradient, 1 = full blend.
    BlendMode: string?, -- GradientBlend.Modes; defaults to Overlay.
    OverlayColor: (Color3 | false)?, -- Legacy alias for BlendColor.
    Color: (Color3 | ColorSequence)?,
    Transparency: Curve?,
    Rotation: number?,
    Offset: Vector2?,
    Enabled: boolean?,
    OffsetXOverLife: Curve?,
    OffsetYOverLife: Curve? -- Lifetime displacements added to Offset, in image fractions.
}
export type ScrollConfig = {
    Velocity: Vector2?, -- Texture repeats/second; positive X/Y flows right/down in particle space.
    TileSize: Vector2?, -- One repeat's width/height as fractions of the particle bounds; default (1, 1).
    Rotation: number?, -- Texture orientation: 0, 90, 180 or 270 degrees clockwise; keeps bounds and flow axes.
    Offset: Vector2?, -- Initial phase in repeats, wrapped to [0, 1).
    RandomStart: boolean? -- Randomize phase on moving axes once per particle; uses Seed.
}
export type Config = {
    CanvasSize: Vector2?, -- Fit this layer to a centered design canvas; nil follows the full parent.
    Gradient: GradientConfig?, -- Spatial gradient on each sprite, with optional lifetime offset animation.
    Scroll: ScrollConfig?, -- Optional clipped, repeating image inside an otherwise ordinary particle.
    Texture: string?,
    Textures: { string }?, -- Uniform random choice. Overrides Texture when provided.
    Seed: number?,
    Rate: number?,
    EmissionMode: ("Continuous" | "Burst" | "Duration")?,
    BurstCount: number?, -- Initial simultaneous births in Burst / Duration modes.
    EmissionDuration: number?, -- Seconds of automatic emission in Duration mode.
    StartTime: number?, -- Start/replay this many simulated seconds into the effect; default 0.
    AllocationMode: ("Auto" | "Manual")?, -- Auto by default; ignores stale copied allocation values.
    MaxParticles: number?, -- Manual hard cap; legacy ceiling for endless Hold emitters.
    MaxSpawnPerStep: number?, -- Manual automatic-birth budget.
    Preallocate: number?, -- Manual upfront allocation; Auto uses a small startup pool.
    HoldLimit: number?, -- Safety ceiling for Continuous + Hold, which has no finite steady state.
    Lifetime: Range?,
    LifetimeMode: ("Expire" | "Hold")?, -- Hold keeps particles; lifetime curves stop at their final key.
    Space: ("Offset" | "Scale")?,
    Origin: UDim2?,
    SpawnShape: ("Point" | "Box" | "BoxEdge" | "Ellipse" | "Ring")?,
    Spread: Vector2?, -- FULL width/height of spawn shape, centered on Origin.
    DirectionMode: ("Fixed" | "Outward" | "Inward")?, -- Radial modes aim from/to the spawn shape's center.
    Direction: Range?, -- Degrees: Fixed uses 0 = right, 90 = down; radial modes use an angular offset.
    Speed: Range?, -- Space units / second.
    Acceleration: Vector2?, -- Space units / second^2.
    Drag: number?, -- Linear drag coefficient, per second; exact analytic integration.
    Path: Path?,
    Target: { Position: Vector2?, Progress: Curve? }?, -- Converge to Position relative to Origin, in Space units; default zero. Progress defaults 0 -> 1 over lifetime.
    Orbit: { Radius: Vector2, Speed: Range?, Phase: Range? }?, -- Degrees/sec, degrees.
    Wobble: { Amplitude: Vector2, Frequency: Vector2? }?, -- Cycles/sec on each axis.
    Size: UDim2?,
    AspectRatio: number?, -- Optional width / height lock, fitted within animated Size bounds.
    SizeVariation: Range?, -- One random multiplier for the whole particle.
    Scale: Curve?,
    Width: Curve?,
    Height: Curve?,
    Transparency: Curve?,
    BaseTransparency: number?, -- Overall fade, composed with the lifetime curve.
    BackgroundTransparency: number?, -- 0 = opaque particle background, 1 = transparent (default).
    Color: (Color3 | ColorSequence)?,
    Rotation: Range?, -- Initial angle / alignment offset, degrees.
    Spin: Range?, -- Degrees/second.
    RotationOverLife: Curve?, -- Additional degrees over normalized lifetime.
    OrientToMotion: boolean?,
    Flutter: { Frequency: Range?, MinWidth: number? }?, -- Periodic width squeeze.
    ZIndexOffset: number?,
    ImageRectOffset: Vector2?,
    ImageRectSize: Vector2?,
    Flipbook: {
        FrameSize: Vector2,
        Columns: number,
        Frames: number,
        FPS: number?, -- 0 / omitted: play once across Lifetime.
        Loop: boolean?,
        RandomStart: boolean?
    }?,
    CurveSamples: number? -- Default 64 intervals. Curves are baked at config changes.
}
export type Layer = { Id: string, Name: string?, Enabled: boolean?, Config: Config }
export type Project = {
    Version: number?,
    CanvasSize: Vector2?,
    Clip: boolean?,
    Editor: {
        CanvasSize: Vector2?,
        PreviewDuration: number?,
        BackgroundColor: Color3?,
        BackgroundTransparency: number?,
        Guides: boolean?,
        Grid: boolean?
    }?,
    Layers: { Layer }
} -- Project CanvasSize is legacy fallback only; prefer each layer.Config.CanvasSize. Clip applies to all containers.
export type Properties = {
    Gradient: Fusion.UsedAs<ColorSequence | GradientConfig>?, -- Recolor every layer without changing its saved config.
    Config: Fusion.UsedAs<Config | Project>?, -- Raw config data; mutually exclusive with Preset.
    Preset: Fusion.UsedAs<string>?, -- Key beneath the sibling Configs registry.
    Parent: Fusion.UsedAs<Instance?>?,
    Name: string?,
    Position: Fusion.UsedAs<UDim2>?,
    Size: Fusion.UsedAs<UDim2>?,
    AnchorPoint: Fusion.UsedAs<Vector2>?,
    ZIndex: Fusion.UsedAs<number>?,
    Visible: Fusion.UsedAs<boolean>?,
    ClipsDescendants: Fusion.UsedAs<boolean>?, -- Overrides the project's saved Clip setting when supplied.
    Enabled: Fusion.UsedAs<boolean>?, -- Automatic emission only; existing particles finish.
    Paused: Fusion.UsedAs<boolean>?, -- Freeze automatic simulation.
    TimeScale: Fusion.UsedAs<number>?,
    AutoPlay: boolean?, -- false: only advance with Controller:Step().
    SuspendWhenHidden: boolean?, -- Default true for Continuous, false for one-shots so hidden effects can drain.
    RestartOnChange: boolean?, -- Default false; true clears/reseeds on Config changes.
    DestroyOnComplete: boolean?, -- Named Burst/Duration presets default true; raw Config defaults false.
    OnComplete: ((controller: Controller) -> ())? -- Deferred once per completed run; not called for cancellation.
}
export type Controller = {
    Emit: (self: Controller, count: number?, layerId: string?) -> number,
    Play: (self: Controller) -> (), -- Restart the configured emission, unpausing simulation.
    Stop: (self: Controller, layerId: string?) -> (), -- End emission; let all live particles finish.
    Destroy: (self: Controller) -> (), -- Immediate cancellation and full Fusion cleanup.
    IsComplete: (self: Controller) -> boolean,
    Clear: (self: Controller) -> (),
    Reset: (self: Controller, seed: number?) -> (),
    SetConfig: (self: Controller, config: Config | Project, restart: (boolean | { [string]: boolean })?) -> (), -- true resets all; a map resets chosen layer IDs.
    SetGradient: (self: Controller, gradient: (ColorSequence | GradientConfig)?) -> (),
    GetLayer: (self: Controller, id: string) -> any?,
    SetEnabled: (self: Controller, enabled: boolean) -> (),
    SetPaused: (self: Controller, paused: boolean) -> (),
    SetTimeScale: (self: Controller, scale: number) -> (),
    Step: (self: Controller, seconds: number) -> (),
    Prewarm: (self: Controller, count: number?) -> (),
    GetStats: (
        self: Controller
    ) -> {
        Alive: number,
        Pooled: number,
        Capacity: number,
        Dropped: number,
        Elapsed: number,
        Completed: boolean,
        Destroyed: boolean
    }
}

local TAU = 2 * math.pi
local ZERO = Vector2.zero
local DEFAULT_ORIGIN = UDim2.fromScale(0.5, 0.5)
local DEFAULT_SIZE = UDim2.fromOffset(16, 16)
local ONE = Vector2.new(1, 1)
local WHITE = Color3.new(1, 1, 1)
local PROGRESS = NumberSequence.new(0, 1)
local peek = Fusion.peek

-- Runtime records are internal mutable objects. Public inputs are typed above.
type Record = { [string]: any }

local function finite(value: number, name: string): number
    assert(type(value) == "number" and value == value and math.abs(value) < math.huge, name .. " must be finite")
    return value
end

local function bounded(value: number?, default: number, low: number, high: number, name: string): number
    local n = finite(if value == nil then default else value, name)
    assert(n >= low and n <= high, name .. " is outside its allowed range")
    return n
end

local function integer(value: number?, default: number, low: number, high: number, name: string): number
    local n = bounded(value, default, low, high, name)
    assert(n % 1 == 0, name .. " must be an integer")
    return n
end

local function range(value: Range?, default: number, name: string, minimum: number?): (number, number)
    local low, high = default, default
    if typeof(value) == "NumberRange" then
        low, high = (value :: NumberRange).Min, (value :: NumberRange).Max
    elseif value ~= nil then
        low, high = value :: number, value :: number
    end
    finite(low, name)
    finite(high, name)
    assert(low <= high and (minimum == nil or low >= minimum), name .. " has an invalid range")
    return low, high
end

local function vector(value: Vector2?, default: Vector2, name: string): Vector2
    local result = if value == nil then default else value
    assert(typeof(result) == "Vector2", name .. " must be Vector2")
    finite(result.X, name)
    finite(result.Y, name)
    return result
end

local function dimension(value: UDim2?, default: UDim2, name: string): UDim2
    local result = if value == nil then default else value
    assert(typeof(result) == "UDim2", name .. " must be UDim2")
    finite(result.X.Scale, name)
    finite(result.Y.Scale, name)
    finite(result.X.Offset, name)
    finite(result.Y.Offset, name)
    return result
end

-- Envelopes use a stable random [-1, 1] value per particle/track, shared across that
-- track's keypoints. No new random values are generated while animating.
local function bakeCurve(value: Curve?, default: number, samples: number): Record
    value = if value == nil then default else value
    local values, envelopes = table.create(samples + 1), table.create(samples + 1)
    local dynamic = false
    if type(value) == "number" then
        finite(value, "Curve")
        for i = 1, samples + 1 do
            values[i], envelopes[i] = value, 0
        end
    else
        assert(typeof(value) == "NumberSequence", "Curve must be a number or NumberSequence")
        local keys = (value :: NumberSequence).Keypoints
        for _, key in keys do
            finite(key.Value, "Curve value")
            finite(key.Envelope, "Curve envelope")
            if key.Value ~= keys[1].Value or key.Envelope ~= keys[1].Envelope then
                dynamic = true
            end
        end
        local j = 1
        for i = 1, samples + 1 do
            local t = (i - 1) / samples
            while j < #keys - 1 and t > keys[j + 1].Time do
                j += 1
            end
            local a, b = keys[j], keys[j + 1]
            local f = math.clamp((t - a.Time) / (b.Time - a.Time), 0, 1)
            values[i] = a.Value + (b.Value - a.Value) * f
            envelopes[i] = a.Envelope + (b.Envelope - a.Envelope) * f
        end
    end
    return { values = values, envelopes = envelopes, dynamic = dynamic }
end

local function curveAt(curve: Record, index: number, f: number, random: number): number
    local values, envelopes = curve.values, curve.envelopes
    return values[index]
        + (values[index + 1] - values[index]) * f
        + (envelopes[index] + (envelopes[index + 1] - envelopes[index]) * f) * random
end

local function curveIndex(t: number, samples: number): (number, number)
    local scaled = math.clamp(t, 0, 1) * samples
    local index = math.min(math.floor(scaled) + 1, samples)
    return index, scaled - (index - 1)
end

local function bakeColor(value: (Color3 | ColorSequence)?, samples: number): { Color3 }?
    if value == nil or typeof(value) == "Color3" then
        return nil
    end
    assert(typeof(value) == "ColorSequence", "Color must be Color3 or ColorSequence")
    local keys = (value :: ColorSequence).Keypoints
    local colors = table.create(samples + 1) :: { Color3 }
    local j = 1
    for i = 1, samples + 1 do
        local t = (i - 1) / samples
        while j < #keys - 1 and t > keys[j + 1].Time do
            j += 1
        end
        local a, b = keys[j], keys[j + 1]
        colors[i] = a.Value:Lerp(b.Value, math.clamp((t - a.Time) / (b.Time - a.Time), 0, 1))
    end
    return colors
end

local function bakePath(input: Path?, samples: number): Record?
    if input == nil then
        return nil
    end
    local kind = input.Kind or "Bezier"
    assert(kind == "Bezier" or kind == "Polyline", "Unknown Path.Kind")
    local points = input.Points
    local count = #points
    assert(count >= 2 and count <= 1024, "Path requires 2..1024 points")
    assert(
        kind == "Polyline" or count == 2 or count == 3 or (count - 1) % 3 == 0,
        "Bezier needs 2, 3, 4, 7, 10, ... points (connected cubic segments after 4)"
    )
    for _, point in points do
        vector(point, ZERO, "Path point")
    end
    local n = integer(input.Samples, 128, 8, 1024, "Path.Samples")
    local xs, ys = table.create(n + 1), table.create(n + 1)
    for i = 1, n + 1 do
        local t = (i - 1) / n
        local x, y
        if kind == "Polyline" or count == 2 then
            local segment = math.min(math.floor(t * (count - 1)) + 1, count - 1)
            local f = t * (count - 1) - (segment - 1)
            local a, b = points[segment], points[segment + 1]
            x, y = a.X + (b.X - a.X) * f, a.Y + (b.Y - a.Y) * f
        elseif count == 3 then
            local a, b, c = points[1], points[2], points[3]
            local u = 1 - t
            x = u * u * a.X + 2 * u * t * b.X + t * t * c.X
            y = u * u * a.Y + 2 * u * t * b.Y + t * t * c.Y
        else
            local segments = (count - 1) / 3
            local segment = math.min(math.floor(t * segments), segments - 1)
            local f = t * segments - segment
            local u, k = 1 - f, segment * 3 + 1
            local a, b, c, d = points[k], points[k + 1], points[k + 2], points[k + 3]
            x = u ^ 3 * a.X + 3 * u * u * f * b.X + 3 * u * f * f * c.X + f ^ 3 * d.X
            y = u ^ 3 * a.Y + 3 * u * u * f * b.Y + 3 * u * f * f * c.Y + f ^ 3 * d.Y
        end
        xs[i], ys[i] = x, y
    end
    return {
        x = xs,
        y = ys,
        samples = n,
        progress = bakeCurve(input.Progress or PROGRESS, 0, samples),
        constantSpeed = input.ConstantSpeed == true,
        arcX = table.create(n + 1),
        arcY = table.create(n + 1),
        lengths = table.create(n + 1),
        metricX = -1,
        metricY = -1
    }
end

-- Runs once per compiled path/layout size, never once per particle.
local function updateArcLength(path: Record, width: number, height: number)
    if not path.constantSpeed or (path.metricX == width and path.metricY == height) then
        return
    end
    path.metricX, path.metricY = width, height
    local xs, ys, lengths = path.x, path.y, path.lengths
    local n, total = path.samples, 0
    lengths[1] = 0
    for i = 2, n + 1 do
        local dx, dy = (xs[i] - xs[i - 1]) * width, (ys[i] - ys[i - 1]) * height
        total += math.sqrt(dx * dx + dy * dy)
        lengths[i] = total
    end
    local j = 1
    for i = 1, n + 1 do
        local distance = (i - 1) / n * total
        while j < n and lengths[j + 1] < distance do
            j += 1
        end
        local span = lengths[j + 1] - lengths[j]
        local f = if span > 0 then math.clamp((distance - lengths[j]) / span, 0, 1) else 0
        path.arcX[i] = xs[j] + (xs[j + 1] - xs[j]) * f
        path.arcY[i] = ys[j] + (ys[j + 1] - ys[j]) * f
    end
    path.arcX[n + 1], path.arcY[n + 1] = xs[n + 1], ys[n + 1]
end

-- Spatial properties and optional offset curves are compiled once per edit.
local function compileGradient(value: any, samples: number?): Record?
    if value == nil then
        return nil
    end
    if typeof(value) == "ColorSequence" then
        return { Color = value }
    end
    assert(
        type(value) == "table" and getmetatable(value) == nil,
        "Gradient must be a ColorSequence or plain property table"
    )
    local g: Record = GradientBlend.Compile(value)
    local allowed = {
        Color = true,
        BlendColor = true,
        BlendOpacity = true,
        BlendMode = true,
        OverlayColor = true,
        Transparency = true,
        Rotation = true,
        Offset = true,
        Enabled = true,
        OffsetXOverLife = true,
        OffsetYOverLife = true
    }
    for key in value do
        assert(allowed[key], "Unknown Gradient property: " .. tostring(key))
    end
    if value.Color ~= nil then
        assert(
            typeof(value.Color) == "ColorSequence" or typeof(value.Color) == "Color3",
            "Gradient.Color must be ColorSequence or Color3"
        )
        g.Color = if typeof(value.Color) == "Color3" then ColorSequence.new(value.Color) else value.Color
    end
    if value.Transparency ~= nil then
        local alpha = value.Transparency
        if type(alpha) == "number" then
            alpha = NumberSequence.new(bounded(alpha, 0, 0, 1, "Gradient.Transparency"))
        end
        assert(typeof(alpha) == "NumberSequence", "Gradient.Transparency must be a number or NumberSequence")
        for _, key in alpha.Keypoints do
            assert(
                key.Value >= 0 and key.Value <= 1 and key.Envelope == 0,
                "Gradient transparency keys require values 0..1 and zero envelope"
            )
        end
        g.Transparency = alpha
    end
    if value.Rotation ~= nil then
        g.Rotation = finite(value.Rotation, "Gradient.Rotation")
    end
    if value.Offset ~= nil then
        g.Offset = vector(value.Offset, ZERO, "Gradient.Offset")
    end
    for _, key in { "OffsetXOverLife", "OffsetYOverLife" } do
        if value[key] ~= nil then
            assert(
                type(value[key]) == "number" or typeof(value[key]) == "NumberSequence",
                "Gradient." .. key .. " must be a number or NumberSequence"
            )
            local curve = bakeCurve(value[key], 0, samples or 64)
            curve.samples = samples or 64 -- Base and override curves may use different resolutions.
            g[key] = curve
        end
    end
    if value.Enabled ~= nil then
        assert(type(value.Enabled) == "boolean", "Gradient.Enabled must be boolean")
        g.Enabled = value.Enabled
    end
    return g
end
local GRADIENT_CLEAR = NumberSequence.new(0)
local function updateGradientOffset(p: Record, t: number)
    local offset, cx, cy = p.gradientOffset, p.gradientOffsetX, p.gradientOffsetY
    local x, y = offset.X, offset.Y
    if cx then
        local index, f = curveIndex(t, cx.samples)
        x += curveAt(cx, index, f, p.gradientRandomX or 0)
    end
    if cy then
        local index, f = curveIndex(t, cy.samples)
        y += curveAt(cy, index, f, p.gradientRandomY or 0)
    end
    if x ~= p.lastGradientX or y ~= p.lastGradientY then
        p.gradient.Offset = Vector2.new(x, y)
        p.lastGradientX, p.lastGradientY = x, y
    end
end
local function applyGradient(e: Record, p: Record)
    local base, override = p.config.gradient, e.gradientOverride
    if p.gradientBase == base and p.gradientOverride == override then
        return
    end
    p.gradientBase, p.gradientOverride = base, override
    if base == nil and override == nil then
        if p.gradient then
            p.gradient.Enabled = false
        end
        p.gradientOffset, p.gradientOffsetX, p.gradientOffsetY, p.gradientOffsetAnimated = ZERO, nil, nil, false
        return
    end
    local gradient = p.gradient
    if gradient == nil then
        gradient = Instance.new("UIGradient")
        gradient.Name = "ParticleGradient"
        gradient.Parent = p.label
        p.gradient = gradient
        p.lastGradientX, p.lastGradientY = nil, nil
    end
    local function get(key, fallback)
        if override and override[key] ~= nil then
            return override[key]
        end
        if base and base[key] ~= nil then
            return base[key]
        end
        return fallback
    end
    gradient.Color = GradientBlend.Resolve(base, override, base or override)
    gradient.Transparency = get("Transparency", GRADIENT_CLEAR)
    gradient.Rotation = get("Rotation", 0)
    gradient.Enabled = get("Enabled", true)
    p.gradientOffset = get("Offset", ZERO)
    p.gradientOffsetX, p.gradientOffsetY = get("OffsetXOverLife", nil), get("OffsetYOverLife", nil)
    p.gradientOffsetAnimated = (p.gradientOffsetX ~= nil and p.gradientOffsetX.dynamic)
        or (p.gradientOffsetY ~= nil and p.gradientOffsetY.dynamic)
    -- Overrides also work on paused/held particles, evaluated at their current age.
    updateGradientOffset(p, if p.age then p.age / p.life else 0)
end

local function compileScroll(value: ScrollConfig?, cropped: boolean): Record?
    if value == nil then
        return nil
    end
    assert(type(value) == "table" and getmetatable(value) == nil, "Scroll must be a plain table")
    local allowed = { Velocity = true, TileSize = true, Rotation = true, Offset = true, RandomStart = true }
    for key in value do
        assert(allowed[key], "Unknown Scroll property: " .. tostring(key))
    end
    local size = vector(value.TileSize, ONE, "Scroll.TileSize")
    assert(
        size.X >= 1 / 32 and size.Y >= 1 / 32 and size.X <= 32 and size.Y <= 32,
        "Scroll.TileSize components must be between 1/32 and 32"
    )
    local velocity = vector(value.Velocity, Vector2.new(0.1, 0), "Scroll.Velocity")
    local offset = vector(value.Offset, ZERO, "Scroll.Offset")
    local rotation = finite(if value.Rotation == nil then 0 else value.Rotation, "Scroll.Rotation")
    assert(
        rotation == 0 or rotation == 90 or rotation == 180 or rotation == 270,
        "Scroll.Rotation must be 0, 90, 180 or 270 degrees"
    )
    if value.RandomStart ~= nil then
        assert(type(value.RandomStart) == "boolean", "Scroll.RandomStart must be boolean")
    end
    local shiftX, shiftY = velocity.X ~= 0 or offset.X % 1 ~= 0, velocity.Y ~= 0 or offset.Y % 1 ~= 0
    local columns = math.ceil(1 / size.X) + (if shiftX then 1 else 0)
    local rows = math.ceil(1 / size.Y) + (if shiftY then 1 else 0)
    -- Roblox's native tiling repeats the whole texture, not an ImageRect crop.
    -- Crops/flipbooks use bounded copies, all moved by one parent Frame.
    assert(
        not cropped or columns * rows <= 64,
        "Scroll with an image crop or Flipbook requires at most 64 copies; increase Scroll.TileSize"
    )
    return {
        size = size,
        velocity = velocity,
        offset = offset,
        randomStart = value.RandomStart == true,
        shiftX = shiftX,
        shiftY = shiftY,
        columns = columns,
        rows = rows,
        copies = cropped,
        count = if cropped then columns * rows else 1,
        moving = velocity.X ~= 0 or velocity.Y ~= 0,
        rotation = rotation,
        swapAxes = rotation == 90 or rotation == 270,
        -- Whole tiles keep the rotated tiling origin aligned with the same grid.
        surfaceWidth = if rotation == 0 then 1 + (if shiftX then size.X else 0) else columns * size.X,
        surfaceHeight = if rotation == 0 then 1 + (if shiftY then size.Y else 0) else rows * size.Y
    }
end

local function compile(input: Config): Record
    assert(type(input) == "table" and input.Layers == nil, "Layer Config must be a particle config table")
    local c: Record = {}
    c.samples = integer(input.CurveSamples, 64, 8, 512, "CurveSamples")
    c.gradient = compileGradient(input.Gradient, c.samples)
    c.seed = integer(input.Seed, 1337, -2147483648, 2147483647, "Seed")
    c.rate = bounded(input.Rate, 8, 0, 1000000, "Rate")
    c.mode = input.EmissionMode or "Continuous"
    assert(c.mode == "Continuous" or c.mode == "Burst" or c.mode == "Duration", "Unknown EmissionMode")
    c.startTime = bounded(input.StartTime, 0, 0, 3600, "StartTime")
    c.burst = integer(input.BurstCount, 8, 0, 1000000, "BurstCount")
    c.duration = bounded(input.EmissionDuration, 1, 0, 3600, "EmissionDuration")
    local allocation = AllocationPolicy.Resolve(input)
    c.capacity = allocation.MaxParticles
    c.maxSpawn = allocation.MaxSpawnPerStep
    c.preallocate = allocation.Preallocate
    c.automaticAllocation = allocation.Automatic
    c.hardLimit = allocation.HardLimit
    c.lifeMin, c.lifeMax = range(input.Lifetime, 1, "Lifetime", 0.001)
    local lifetimeMode = input.LifetimeMode or "Expire"
    assert(lifetimeMode == "Expire" or lifetimeMode == "Hold", "Unknown LifetimeMode")
    c.hold = lifetimeMode == "Hold"
    c.space = input.Space or "Offset"
    assert(c.space == "Offset" or c.space == "Scale", "Space must be Offset or Scale")
    c.origin = dimension(input.Origin, DEFAULT_ORIGIN, "Origin")
    c.shape = input.SpawnShape or "Point"
    assert(
        c.shape == "Point" or c.shape == "Box" or c.shape == "BoxEdge" or c.shape == "Ellipse" or c.shape == "Ring",
        "Unknown SpawnShape"
    )
    c.spread = vector(input.Spread, ZERO, "Spread")
    assert(c.spread.X >= 0 and c.spread.Y >= 0, "Spread must be nonnegative")
    c.directionMin, c.directionMax = range(input.Direction, 0, "Direction")
    c.directionMode = input.DirectionMode or "Fixed"
    assert(
        c.directionMode == "Fixed" or c.directionMode == "Outward" or c.directionMode == "Inward",
        "Unknown DirectionMode"
    )
    c.speedMin, c.speedMax = range(input.Speed, 0, "Speed", 0)
    c.acceleration = vector(input.Acceleration, ZERO, "Acceleration")
    c.drag = bounded(input.Drag, 0, 0, 10000, "Drag")
    c.path = bakePath(input.Path, c.samples)
    if input.Target ~= nil then
        assert(type(input.Target) == "table", "Target must be a table")
        c.target = vector(input.Target.Position, ZERO, "Target.Position")
        c.targetProgress =
            bakeCurve(if input.Target.Progress == nil then PROGRESS else input.Target.Progress, 0, c.samples)
    end
    c.orbitRadius = if input.Orbit then vector(input.Orbit.Radius, ZERO, "Orbit.Radius") else ZERO
    c.orbitMin, c.orbitMax = range(if input.Orbit then input.Orbit.Speed else nil, 90, "Orbit.Speed")
    c.phaseMin, c.phaseMax = range(if input.Orbit then input.Orbit.Phase else nil, 0, "Orbit.Phase")
    c.wobble = if input.Wobble then vector(input.Wobble.Amplitude, ZERO, "Wobble.Amplitude") else ZERO
    c.wobbleFrequency = if input.Wobble
        then vector(input.Wobble.Frequency, Vector2.new(1, 1), "Wobble.Frequency")
        else ZERO
    c.size = dimension(input.Size, DEFAULT_SIZE, "Size")
    c.aspectRatio = if input.AspectRatio == nil
        then nil
        else bounded(input.AspectRatio, 1, 0.000001, 1000000, "AspectRatio")
    assert(
        c.size.X.Scale >= 0 and c.size.X.Offset >= 0 and c.size.Y.Scale >= 0 and c.size.Y.Offset >= 0,
        "Size must be nonnegative"
    )
    c.sizeMin, c.sizeMax = range(input.SizeVariation, 1, "SizeVariation", 0)
    c.scale = bakeCurve(input.Scale, 1, c.samples)
    c.width = bakeCurve(input.Width, 1, c.samples)
    c.height = bakeCurve(input.Height, 1, c.samples)
    c.alpha = bakeCurve(input.Transparency, 0, c.samples)
    c.baseTransparency = bounded(input.BaseTransparency, 0, 0, 1, "BaseTransparency")
    c.backgroundTransparency = bounded(input.BackgroundTransparency, 1, 0, 1, "BackgroundTransparency")
    c.rotationCurve = bakeCurve(input.RotationOverLife, 0, c.samples)
    c.rotationMin, c.rotationMax = range(input.Rotation, 0, "Rotation")
    c.spinMin, c.spinMax = range(input.Spin, 0, "Spin")
    c.align = input.OrientToMotion == true
    c.flutterMin, c.flutterMax =
        range(if input.Flutter then input.Flutter.Frequency else nil, 0, "Flutter.Frequency", 0)
    c.flutterWidth = if input.Flutter then bounded(input.Flutter.MinWidth, 0.15, 0, 1, "Flutter.MinWidth") else 1
    c.colors = bakeColor(input.Color, c.samples)
    c.color = if typeof(input.Color) == "Color3" then input.Color else WHITE
    c.zOffset = integer(input.ZIndexOffset, 0, -10000, 10000, "ZIndexOffset")
    c.rectOffset = vector(input.ImageRectOffset, ZERO, "ImageRectOffset")
    c.rectSize = vector(input.ImageRectSize, ZERO, "ImageRectSize")
    c.textures = if input.Textures then table.clone(input.Textures) else { input.Texture or "" }
    assert(#c.textures > 0, "Textures must not be empty")
    for _, texture in c.textures do
        assert(type(texture) == "string", "Textures must contain strings")
    end
    if input.Flipbook then
        local book = input.Flipbook
        local frameSize = vector(book.FrameSize, ZERO, "Flipbook.FrameSize")
        assert(
            frameSize.X > 0 and frameSize.Y > 0 and frameSize.X % 1 == 0 and frameSize.Y % 1 == 0,
            "Flipbook.FrameSize must contain positive integer pixels"
        )
        local columns = integer(book.Columns, 1, 1, 10000, "Flipbook.Columns")
        local frames = integer(book.Frames, 1, 1, 10000, "Flipbook.Frames")
        local offsets = table.create(frames)
        for i = 0, frames - 1 do
            offsets[i + 1] = c.rectOffset
                + Vector2.new((i % columns) * frameSize.X, math.floor(i / columns) * frameSize.Y)
        end
        c.flipbook = {
            size = frameSize,
            offsets = offsets,
            frames = frames,
            fps = bounded(book.FPS, 0, 0, 10000, "Flipbook.FPS"),
            looped = book.Loop == true,
            randomStart = book.RandomStart == true
        }
    end
    c.scroll = compileScroll(input.Scroll, c.flipbook ~= nil or (c.rectSize.X ~= 0 and c.rectSize.Y ~= 0))
    c.moving = c.path ~= nil
        or c.speedMax > 0
        or c.acceleration ~= ZERO
        or (c.target ~= nil and c.targetProgress.dynamic)
        or (c.orbitRadius ~= ZERO and (c.orbitMin ~= 0 or c.orbitMax ~= 0))
        or (c.wobble ~= ZERO and c.wobbleFrequency ~= ZERO)
    c.sizeAnimated = c.scale.dynamic or c.width.dynamic or c.height.dynamic or c.flutterMax > 0
    c.rotationAnimated = c.rotationCurve.dynamic or c.spinMin ~= 0 or c.spinMax ~= 0 or c.align
    return c
end

local function motionAt(p: Record, seconds: number, index: number, f: number): (number, number)
    local c = p.config
    local arrival = if c.target then math.clamp(curveAt(c.targetProgress, index, f, p.targetRandom), 0, 1) else 0
    -- Apply arrival to the complete trajectory, including the random spawn position. Once
    -- arrived, bypass motion and hold the exact destination.
    if arrival >= 1 then
        return c.target.X, c.target.Y
    end
    local x, y = p.spawnX, p.spawnY
    local path = c.path
    if path then
        local progress = math.clamp(curveAt(path.progress, index, f, p.pathRandom), 0, 1)
        local k, blend = curveIndex(progress, path.samples)
        local xs = if path.constantSpeed then path.arcX else path.x
        local ys = if path.constantSpeed then path.arcY else path.y
        x += xs[k] + (xs[k + 1] - xs[k]) * blend
        y += ys[k] + (ys[k + 1] - ys[k]) * blend
    end
    local ax, ay = c.acceleration.X, c.acceleration.Y
    if c.drag >= 0.0001 then
        local decayIntegral = (1 - math.exp(-c.drag * seconds)) / c.drag
        x += p.vx * decayIntegral + ax * (seconds - decayIntegral) / c.drag
        y += p.vy * decayIntegral + ay * (seconds - decayIntegral) / c.drag
    else
        x += p.vx * seconds + 0.5 * ax * seconds * seconds
        y += p.vy * seconds + 0.5 * ay * seconds * seconds
    end
    if c.orbitRadius ~= ZERO then
        local angle = p.orbitPhase + p.orbitSpeed * seconds
        x += math.cos(angle) * c.orbitRadius.X
        y += math.sin(angle) * c.orbitRadius.Y
    end
    if c.wobble ~= ZERO then
        x += (math.sin(p.wobbleX + seconds * c.wobbleFrequency.X * TAU) - p.wobbleStartX) * c.wobble.X
        y += (math.sin(p.wobbleY + seconds * c.wobbleFrequency.Y * TAU) - p.wobbleStartY) * c.wobble.Y
    end
    if arrival > 0 then
        local remaining = 1 - arrival
        x, y = x * remaining + c.target.X * arrival, y * remaining + c.target.Y * arrival
    end
    return x, y
end

local function render(e: Record, p: Record, initial: boolean)
    local c, label, seconds = p.config, p.label, p.age
    local t = math.clamp(seconds / p.life, 0, 1)
    local index, f = curveIndex(t, c.samples)
    local metricX, metricY = 1, 1
    if c.space == "Scale" then
        metricX, metricY = e.width, e.height
    end
    if c.path then
        updateArcLength(c.path, metricX, metricY)
    end
    local x, y = 0, 0
    if initial or c.moving then
        x, y = motionAt(p, seconds, index, f)
        local origin = c.origin
        if c.space == "Scale" then
            label.Position = UDim2.new(origin.X.Scale + x, origin.X.Offset, origin.Y.Scale + y, origin.Y.Offset)
        else
            label.Position = UDim2.new(origin.X.Scale, origin.X.Offset + x, origin.Y.Scale, origin.Y.Offset + y)
        end
    end
    if initial or (c.sizeAnimated and (not p.atEnd or p.flutter > 0)) then
        local scale = math.max(0, curveAt(c.scale, index, f, p.scaleRandom)) * p.sizeVariation
        local sx = math.max(0, curveAt(c.width, index, f, p.widthRandom)) * scale
        local sy = math.max(0, curveAt(c.height, index, f, p.heightRandom)) * scale
        if p.flutter > 0 then
            sx *= c.flutterWidth + (1 - c.flutterWidth) * math.abs(math.cos(p.flutterPhase + seconds * p.flutter * TAU))
        end
        local size = c.size
        label.Size = UDim2.new(size.X.Scale * sx, size.X.Offset * sx, size.Y.Scale * sy, size.Y.Offset * sy)
    end
    if initial or (c.alpha.dynamic and not p.atEnd) then
        local alpha = c.baseTransparency
            + (1 - c.baseTransparency) * math.clamp(curveAt(c.alpha, index, f, p.alphaRandom), 0, 1)
        if c.scroll then
            label.GroupTransparency = alpha
        else
            label.ImageTransparency = alpha
        end
    end
    if (c.colors and not p.atEnd) or initial then
        local color = if c.colors then c.colors[index]:Lerp(c.colors[index + 1], f) else c.color
        label.BackgroundColor3 = color
        if c.scroll then
            -- Tint images directly so the group's background gets the same color once,
            -- without multiplying it again through GroupColor3.
            for _, image in p.images do
                image.ImageColor3 = color
            end
        else
            label.ImageColor3 = color
        end
    end
    if p.gradient and (initial or (p.gradientOffsetAnimated and not p.atEnd and p.gradient.Enabled)) then
        updateGradientOffset(p, t)
    end
    if initial or c.rotationAnimated then
        local angle = p.rotation + p.spin * seconds + curveAt(c.rotationCurve, index, f, p.rotationRandom)
        if c.align and c.moving then
            local nextTime = if c.hold then seconds + 0.001 else math.min(seconds + 0.001, p.life)
            local nextIndex, nextF = curveIndex(nextTime / p.life, c.samples)
            local nx, ny = motionAt(p, nextTime, nextIndex, nextF)
            local dx, dy = (nx - x) * metricX, (ny - y) * metricY
            if dx * dx + dy * dy > 1e-16 then
                p.heading = math.deg(math.atan2(dy, dx))
            end
            angle += p.heading
        end
        label.Rotation = angle
    end
    local book = c.flipbook
    if book then
        local frame = math.floor(if book.fps > 0
            then seconds * book.fps
            else (if book.looped then seconds / p.life else t) * book.frames) + p.startFrame
        frame = if book.looped then frame % book.frames else math.min(frame, book.frames - 1)
        if frame ~= p.lastFrame then
            if c.scroll then
                for _, tile in p.images do
                    tile.ImageRectOffset = book.offsets[frame + 1]
                end
            else
                label.ImageRectOffset = book.offsets[frame + 1]
            end
            p.lastFrame = frame
        end
    end
    local scroll = c.scroll
    if scroll and (initial or scroll.moving) then
        local x = if scroll.shiftX then ((p.scrollPhaseX + seconds * scroll.velocity.X) % 1 - 1) * scroll.size.X else 0
        local y = if scroll.shiftY then ((p.scrollPhaseY + seconds * scroll.velocity.Y) % 1 - 1) * scroll.size.Y else 0
        if not scroll.copies and scroll.rotation ~= 0 then
            x += scroll.surfaceWidth * 0.5
            y += scroll.surfaceHeight * 0.5
        end
        p.surface.Position = UDim2.fromScale(x, y)
    end
    local zIndex = math.max(1, e.zIndex + c.zOffset)
    if initial or p.lastZ ~= zIndex then
        label.ZIndex, p.lastZ = zIndex, zIndex
    end
    p.atEnd = seconds >= p.life
end

-- A single shared connection for all automatically running component instances.
local running: { Record } = {}
local renderConnection: RBXScriptConnection? = nil
local advance: (Record, number) -> ()
local refresh: (Record) -> ()

local function unregister(e: Record)
    local index = e.runningIndex
    if index == nil then
        return
    end
    local last = running[#running]
    running[index] = last
    last.runningIndex = index
    running[#running] = nil
    e.runningIndex = nil
    if #running == 0 and renderConnection then
        renderConnection:Disconnect()
        renderConnection = nil
    end
end

local function isShown(e: Record): boolean
    if e.frame.Parent == nil then
        return false
    end
    for _, ancestor in e.ancestors do
        if ancestor:IsA("GuiObject") then
            if not ancestor.Visible then
                return false
            end
        elseif ancestor:IsA("LayerCollector") and not ancestor.Enabled then
            return false
        end
    end
    return true
end

refresh = function(e: Record)
    local needsTicks = not e.dead
        and e.autoPlay
        and not e.paused
        and e.timeScale > 0
        and (
            #e.active > 0
            or (
                not e.completed
                and (not e.started or e.config.mode ~= "Continuous" or e.stopped or (e.enabled and e.config.rate > 0))
            )
        )
    if not needsTicks then
        unregister(e)
        return
    end
    if e.runningIndex then
        return
    end
    e.runningIndex = #running + 1
    running[e.runningIndex] = e
    if renderConnection == nil then
        renderConnection = RunService.PreRender:Connect(function(dt)
            local i = 1
            while i <= #running do
                local current = running[i]
                if not current.suspendHidden or isShown(current) then
                    advance(current, dt * current.timeScale)
                end
                -- The current emitter may have removed itself, swapping in the last one.
                if running[i] == current then
                    i += 1
                end
            end
        end)
    end
end

local function visual(className: string, name: string, parent: Instance): any
    local object = Instance.new(className) :: any
    object.Name, object.BackgroundTransparency, object.BorderSizePixel = name, 1, 0
    object.Active, object.Selectable = false, false
    object.Parent = parent
    return object
end

local function disconnectScrollResize(p: Record)
    if p.scrollResize then
        p.scrollResize:Disconnect()
        p.scrollResize = nil
    end
end

-- Quarter-turns swap pixel dimensions, not scale components. Resize only when the actual
-- aspect ratio changes, including mixed scale/offset sizes or UIScale.
local function resizeScroll(p: Record)
    local scroll = p.scrollLayout
    if not scroll or not scroll.swapAxes then
        return
    end
    local size = p.label.AbsoluteSize
    if size.X <= 0 or size.Y <= 0 then
        return
    end
    local aspect = size.Y / size.X
    if p.scrollAspect == aspect then
        return
    end
    p.scrollAspect = aspect
    if scroll.copies then
        local tileSize = UDim2.fromScale(scroll.size.Y * aspect, scroll.size.X / aspect)
        for _, tile in p.images do
            tile.Size = tileSize
        end
    else
        p.surface.Size = UDim2.fromScale(scroll.surfaceHeight * aspect, scroll.surfaceWidth / aspect)
    end
end

-- Only called for allocation, reuse, or structural config edits; never per frame.
local function prepareParticle(e: Record, p: Record, c: Record)
    local scroll = c.scroll
    local kind = if scroll then (if scroll.copies then "Copies" else "Tile") else "Image"
    if p.kind ~= kind then
        disconnectScrollResize(p)
        if p.label then
            p.label:Destroy()
        end
        p.gradient, p.gradientBase, p.gradientOverride, p.scrollLayout, p.aspectConstraint = nil, nil, nil, nil, nil
        p.kind = kind
        local root = visual(if scroll then "CanvasGroup" else "ImageLabel", "Particle", e.frame)
        root.Visible, root.AnchorPoint = false, Vector2.new(0.5, 0.5)
        p.label = root
        if scroll then
            root.ClipsDescendants = true
            root.GroupColor3 = WHITE
            p.surface = visual(if scroll.copies then "Frame" else "ImageLabel", "ScrollSurface", root)
            p.surface.AnchorPoint = ZERO
            if scroll.copies then
                p.images = {}
            else
                p.surface.ScaleType = Enum.ScaleType.Tile
                p.surface.ImageColor3, p.surface.ImageTransparency = WHITE, 0
                p.images = { p.surface }
            end
        else
            root.ScaleType = Enum.ScaleType.Stretch
            p.surface, p.images = nil, nil
        end
    end
    if c.aspectRatio then
        if not p.aspectConstraint then
            local constraint = Instance.new("UIAspectRatioConstraint")
            constraint.Name = "ParticleAspectRatio"
            constraint.AspectType = Enum.AspectType.FitWithinMaxSize
            constraint.DominantAxis = Enum.DominantAxis.Width
            p.aspectConstraint = constraint
        end
        p.aspectConstraint.AspectRatio = c.aspectRatio
        p.aspectConstraint.Parent = p.label
    elseif p.aspectConstraint then
        p.aspectConstraint:Destroy()
        p.aspectConstraint = nil
    end
    p.label.BackgroundTransparency = c.backgroundTransparency
    if scroll and p.scrollLayout ~= scroll then
        p.scrollLayout, p.scrollAspect = scroll, nil
        if scroll.copies then
            for i = #p.images, scroll.count + 1, -1 do
                p.images[i]:Destroy()
                p.images[i] = nil
            end
            p.surface.Size = UDim2.fromScale(1, 1)
            for i = 1, scroll.count do
                local tile = p.images[i]
                if tile == nil then
                    tile = visual("ImageLabel", "ScrollTile" .. i, p.surface)
                    tile.ScaleType, tile.AnchorPoint = Enum.ScaleType.Stretch, ZERO
                    tile.ImageColor3, tile.ImageTransparency = WHITE, 0
                    p.images[i] = tile
                end
                tile.Rotation = scroll.rotation
                tile.AnchorPoint = if scroll.rotation == 0 then ZERO else Vector2.new(0.5, 0.5)
                tile.Size = UDim2.fromScale(scroll.size.X, scroll.size.Y)
                local center = if scroll.rotation == 0 then 0 else 0.5
                tile.Position = UDim2.fromScale(
                    ((i - 1) % scroll.columns + center) * scroll.size.X,
                    (math.floor((i - 1) / scroll.columns) + center) * scroll.size.Y
                )
            end
        else
            local width, height = scroll.surfaceWidth, scroll.surfaceHeight
            p.surface.Rotation = scroll.rotation
            p.surface.AnchorPoint = if scroll.rotation == 0 then ZERO else Vector2.new(0.5, 0.5)
            p.surface.Size = UDim2.fromScale(width, height)
            -- TileSize scale is relative to the expanded image surface, not the clip.
            p.surface.TileSize = if scroll.swapAxes
                then UDim2.fromScale(scroll.size.Y / height, scroll.size.X / width)
                else UDim2.fromScale(scroll.size.X / width, scroll.size.Y / height)
        end
        if scroll.swapAxes then
            if not p.scrollResize then
                p.scrollResize = p.label:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
                    resizeScroll(p)
                end)
            end
            resizeScroll(p)
        else
            disconnectScrollResize(p)
        end
    end
end

local function newParticle(e: Record): Record
    local particle: Record = { config = e.config }
    prepareParticle(e, particle, e.config)
    applyGradient(e, particle) -- Prewarm includes the optional UIGradient allocation.
    particle.config = nil
    return particle
end

local function disposeParticle(p: Record)
    disconnectScrollResize(p)
    p.label:Destroy()
end

local function release(e: Record, index: number)
    local p = e.active[index]
    e.active[index] = e.active[#e.active]
    e.active[#e.active] = nil
    p.label.Visible = false
    p.config = nil -- Old compiled configs can be collected when the last particle dies.
    if e.config.automaticAllocation and #e.active + #e.free >= e.config.capacity then
        disposeParticle(p)
    else
        e.free[#e.free + 1] = p
    end
    if e.config.automaticAllocation then
        e.capacity = math.max(e.config.capacity, #e.active)
    end
end

local function clear(e: Record)
    for i = #e.active, 1, -1 do
        release(e, i)
    end
    e.credit = 0
end

local function prewarm(e: Record, count: number)
    for _ = #e.active + #e.free + 1, math.min(count, e.capacity) do
        e.free[#e.free + 1] = newParticle(e)
    end
end

local function measure(e: Record)
    local size = e.frame.AbsoluteSize
    e.width, e.height = math.max(size.X, 0.0001), math.max(size.Y, 0.0001)
    e.zIndex = e.frame.ZIndex
end

local function spawn(e: Record, age: number): boolean
    local c, rng = e.config, e.random
    local limit = if c.automaticAllocation then c.hardLimit else e.capacity
    if #e.active >= limit then
        return false
    end
    local life = rng:NextNumber(c.lifeMin, c.lifeMax)
    if age >= life and not c.hold then
        return false
    end
    local p = table.remove(e.free) or newParticle(e)
    p.config, p.age, p.life = c, age, life
    p.atEnd = false
    prepareParticle(e, p, c)
    p.spawnX, p.spawnY = 0, 0
    if c.shape == "Box" then
        p.spawnX = rng:NextNumber(-0.5, 0.5) * c.spread.X
        p.spawnY = rng:NextNumber(-0.5, 0.5) * c.spread.Y
    elseif c.shape == "BoxEdge" then
        local sx, sy = c.spread.X, c.spread.Y
        -- Weight edges by displayed length, including rectangular Scale canvases.
        local width, height = sx, sy
        if c.space == "Scale" then
            width *= e.width
            height *= e.height
        end
        if width == 0 then
            p.spawnY = rng:NextNumber(-0.5, 0.5) * sy
        elseif height == 0 then
            p.spawnX = rng:NextNumber(-0.5, 0.5) * sx
        else
            local edge = rng:NextNumber() * 2 * (width + height)
            if edge < width then
                p.spawnX, p.spawnY = (edge / width - 0.5) * sx, -sy * 0.5
            elseif edge < width + height then
                p.spawnX, p.spawnY = sx * 0.5, ((edge - width) / height - 0.5) * sy
            elseif edge < 2 * width + height then
                p.spawnX, p.spawnY = (0.5 - (edge - width - height) / width) * sx, sy * 0.5
            else
                p.spawnX, p.spawnY = -sx * 0.5, (0.5 - (edge - 2 * width - height) / height) * sy
            end
        end
    elseif c.shape == "Ellipse" or c.shape == "Ring" then
        local angle = rng:NextNumber(0, TAU)
        local radius = if c.shape == "Ring" then 0.5 else 0.5 * math.sqrt(rng:NextNumber())
        p.spawnX, p.spawnY = math.cos(angle) * radius * c.spread.X, math.sin(angle) * radius * c.spread.Y
    end
    local direction = math.rad(rng:NextNumber(c.directionMin, c.directionMax))
    if c.directionMode ~= "Fixed" then
        local radial = if p.spawnX == 0 and p.spawnY == 0
            then rng:NextNumber(0, TAU)
            else math.atan2(p.spawnY, p.spawnX)
        direction += radial + (if c.directionMode == "Inward" then math.pi else 0)
    end
    local speed = rng:NextNumber(c.speedMin, c.speedMax)
    p.vx, p.vy = math.cos(direction) * speed, math.sin(direction) * speed
    p.rotation = rng:NextNumber(c.rotationMin, c.rotationMax)
    p.spin = rng:NextNumber(c.spinMin, c.spinMax)
    p.heading = 0
    p.sizeVariation = rng:NextNumber(c.sizeMin, c.sizeMax)
    p.orbitPhase = math.rad(rng:NextNumber(c.phaseMin, c.phaseMax))
    p.orbitSpeed = math.rad(rng:NextNumber(c.orbitMin, c.orbitMax))
    p.wobbleX, p.wobbleY = rng:NextNumber(0, TAU), rng:NextNumber(0, TAU)
    p.wobbleStartX, p.wobbleStartY = math.sin(p.wobbleX), math.sin(p.wobbleY)
    p.flutter = rng:NextNumber(c.flutterMin, c.flutterMax)
    p.flutterPhase = rng:NextNumber(0, TAU)
    p.scaleRandom, p.widthRandom, p.heightRandom = rng:NextNumber(-1, 1), rng:NextNumber(-1, 1), rng:NextNumber(-1, 1)
    p.alphaRandom, p.rotationRandom, p.pathRandom = rng:NextNumber(-1, 1), rng:NextNumber(-1, 1), rng:NextNumber(-1, 1)
    -- A separate seeded stream supports adding envelope curves to live particles without
    -- changing the existing random stream or drawing randomness per frame.
    p.gradientRandomX, p.gradientRandomY = e.gradientRandom:NextNumber(-1, 1), e.gradientRandom:NextNumber(-1, 1)
    p.startFrame = if c.flipbook and c.flipbook.randomStart then rng:NextInteger(0, c.flipbook.frames - 1) else 0
    p.lastFrame, p.lastZ = -1, -1
    local texture = c.textures[rng:NextInteger(1, #c.textures)]
    -- Existing configs consume exactly the same random stream as before.
    p.targetRandom = if c.target then rng:NextNumber(-1, 1) else 0
    if c.scroll then
        local scroll = c.scroll
        p.scrollPhaseX = (
            scroll.offset.X + (if scroll.randomStart and scroll.velocity.X ~= 0 then rng:NextNumber() else 0)
        ) % 1
        p.scrollPhaseY = (
            scroll.offset.Y + (if scroll.randomStart and scroll.velocity.Y ~= 0 then rng:NextNumber() else 0)
        ) % 1
        for _, tile in p.images do
            tile.Image, tile.ImageRectSize, tile.ImageRectOffset =
                texture, if c.flipbook then c.flipbook.size else c.rectSize, c.rectOffset
        end
    else
        p.label.Image, p.label.ImageRectSize, p.label.ImageRectOffset =
            texture, if c.flipbook then c.flipbook.size else c.rectSize, c.rectOffset
    end
    e.active[#e.active + 1] = p
    applyGradient(e, p)
    render(e, p, true)
    p.label.Visible = true
    return true
end

local function emit(e: Record, requested: number): number
    -- Explicit Emit calls can temporarily exceed the automatic steady-state estimate.
    -- Grow on demand, keep visible particles, then shed surplus on death.
    if e.config.automaticAllocation then
        e.capacity = math.max(e.capacity, math.min(e.config.hardLimit, #e.active + requested))
    end
    local permitted = math.max(0, math.min(requested, e.capacity - #e.active))
    measure(e)
    for _ = 1, permitted do
        spawn(e, 0)
    end
    e.dropped += requested - permitted
    return permitted
end

local function begin(e: Record)
    if e.started then
        return
    end
    e.started = true
    local c = e.config
    if c.mode ~= "Continuous" and e.enabled then
        emit(e, c.burst)
    end
    e.stopped = c.mode == "Burst" or (c.mode == "Duration" and c.duration == 0)
    -- A bounded analytic step creates the already-aged startup appearance. Setting
    -- started first makes the nested advance skip begin on re-entry.
    if c.startTime > 0 then
        advance(e, c.startTime)
    end
end

advance = function(e: Record, dt: number)
    if e.dead or e.completed then
        return
    end
    begin(e)
    if e.dead or e.completed then
        return
    end -- StartTime may have exhausted a finite run.
    measure(e)
    for i = #e.active, 1, -1 do
        local p = e.active[i]
        p.age += dt
        if p.age >= p.life and not p.config.hold then
            release(e, i)
        else
            render(e, p, false)
        end
    end
    local c = e.config
    local emissionTime = if e.stopped then 0 else dt
    if c.mode == "Duration" then
        emissionTime = math.min(emissionTime, math.max(0, c.duration - e.elapsed))
    end
    e.elapsed += dt
    if e.enabled and c.rate > 0 and emissionTime > 0 then
        local total = e.credit + emissionTime * c.rate
        local due = math.floor(total + 1e-9)
        e.credit = math.max(0, total - due)
        -- Consume emission debt with bounded work. A step crossing the duration boundary
        -- ages new particles through the remaining time after emission ends. The
        -- working-pool estimate is not an emission cutoff. Allow old live configs and
        -- explicit bursts to overlap, up to the safety ceiling. Expired catch-up attempts
        -- retain their original seeded RNG draws.
        local limit = if c.automaticAllocation then c.hardLimit else e.capacity
        local count = math.max(0, math.min(due, c.maxSpawn, limit - #e.active))
        e.dropped += due - count
        for j = count - 1, 0, -1 do
            local age = dt - emissionTime + (e.credit + j) / c.rate
            if not spawn(e, age) then
                e.dropped += 1
            end
        end
    end
    if c.automaticAllocation then
        e.capacity = math.max(c.capacity, #e.active)
    end
    if c.mode == "Duration" and e.elapsed >= c.duration then
        e.stopped = true
        e.credit = 0
    end
    if e.stopped and #e.active == 0 then
        e.completed = true
        unregister(e)
        e.finish()
    else
        refresh(e)
    end
end

local function component(outerScope: Scope, props: Properties, onDrained: (() -> ())?): (Frame, Controller)
    assert(
        not RunService:IsRunning() or RunService:IsClient(),
        "UIParticles must run on the client or in Studio edit mode"
    )
    assert(props.Preset == nil or props.Config == nil, "Pass either Preset or Config, not both")
    local named = props.Preset ~= nil
    local input = if named then props.Preset else props.Config
    local registry: any = nil
    if named then
        local module = script.Parent:FindFirstChild("Configs")
        assert(
            module and module:IsA("ModuleScript"),
            "Install the Configs ModuleScript beside UIParticles to use named presets"
        )
        registry = require(module)
    end
    local function resolve(value: any): Config
        return if named then registry.Get(value) else value
    end
    local initialGradient = compileGradient(peek(props.Gradient))
    local initialConfig = compile(resolve(peek(input))) -- Validate before allocating resources.
    local scope = Fusion.innerScope(outerScope)
    local frame = scope:New "Frame" {
        Name = props.Name or "UIParticles",
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Active = false,
        Position = props.Position or UDim2.fromScale(0, 0),
        Size = props.Size or UDim2.fromScale(1, 1),
        AnchorPoint = props.AnchorPoint or ZERO,
        ZIndex = props.ZIndex or 1,
        Visible = if props.Visible == nil then true else props.Visible,
        ClipsDescendants = if props.ClipsDescendants == nil then false else props.ClipsDescendants,
        Parent = props.Parent
    } :: Frame
    local e: Record = {
        frame = frame,
        config = initialConfig,
        gradientOverride = initialGradient,
        active = {},
        free = {},
        ancestors = {},
        capacity = initialConfig.capacity,
        random = Random.new(initialConfig.seed),
        gradientRandom = Random.new(initialConfig.seed),
        credit = 0,
        dropped = 0,
        dead = false,
        enabled = true,
        paused = false,
        timeScale = 1,
        autoPlay = props.AutoPlay ~= false,
        suspendHidden = if props.SuspendWhenHidden == nil
            then initialConfig.mode == "Continuous"
            else props.SuspendWhenHidden,
        started = false,
        stopped = false,
        completed = false,
        elapsed = 0,
        generation = 0,
        width = 1,
        height = 1,
        zIndex = frame.ZIndex
    }
    local controller: any = {}
    local constructing = true
    local function alive()
        assert(not e.dead, "UIParticles controller has been cleaned up")
    end
    function controller:Emit(count: number?): number
        alive()
        local requested = integer(count, 1, 0, 1000000, "Emit count")
        if requested == 0 then
            return 0
        end
        -- Manual bursts can reuse a completed emitter when it was retained.
        if e.completed then
            e.completed = false
            e.generation += 1
        end
        local permitted = emit(e, requested)
        refresh(e)
        return permitted
    end
    function controller:Play()
        alive()
        controller:Reset()
        e.paused = false
        begin(e)
        refresh(e)
    end
    function controller:Stop()
        alive()
        e.started, e.stopped, e.credit = true, true, 0
        refresh(e)
    end
    function controller:Destroy()
        if e.dead then
            return
        end
        Fusion.doCleanup(scope)
    end
    function controller:IsComplete(): boolean
        return e.completed
    end
    local completeCallback = props.OnComplete
    e.finish = function()
        local callback, generation = completeCallback, e.generation
        local function complete()
            if e.generation ~= generation then
                return
            end
            if onDrained then
                onDrained()
            end
            local destroy = if props.DestroyOnComplete == nil
                then named and e.config.mode ~= "Continuous"
                else props.DestroyOnComplete
            if destroy then
                controller:Destroy()
            end
            if callback then
                const notify: (Controller) -> () = callback
                -- User callbacks cannot block the shared renderer, even if they yield.
                task.defer(function()
                    if e.generation ~= generation then
                        return
                    end
                    local ok, err = pcall(notify, controller)
                    if not ok then
                        warn("UIParticles OnComplete failed: " .. tostring(err))
                    end
                end)
            end
        end
        -- A start offset beyond the effect's end must still return a Frame that Fusion
        -- Children can parent before its completed scope is disposed.
        if constructing then
            task.defer(complete)
        else
            complete()
        end
    end
    function controller:Clear()
        alive()
        clear(e)
        refresh(e)
    end
    function controller:Reset(seed: number?)
        alive()
        local nextSeed = integer(seed, e.config.seed, -2147483648, 2147483647, "Seed")
        clear(e)
        e.random, e.dropped = Random.new(nextSeed), 0
        e.gradientRandom = Random.new(nextSeed)
        e.started, e.stopped, e.completed, e.elapsed = false, false, false, 0
        e.generation += 1
        refresh(e)
    end
    function controller:SetConfig(config: Config, restart: boolean?)
        alive()
        local nextConfig = compile(config) -- Transactional: invalid edits retain the previous config.
        local previousSeed, previousMode = e.config.seed, e.config.mode
        e.config, e.credit = nextConfig, 0
        if props.SuspendWhenHidden == nil then
            e.suspendHidden = nextConfig.mode == "Continuous"
        end
        if restart then
            clear(e)
            e.dropped = 0
        end
        if restart or previousMode ~= nextConfig.mode then
            e.started, e.stopped, e.completed, e.elapsed = false, false, false, 0
            e.generation += 1
        end
        if restart or previousSeed ~= nextConfig.seed then
            e.random, e.gradientRandom = Random.new(nextConfig.seed), Random.new(nextConfig.seed)
        end
        -- Auto edits never kill existing particles just to meet a smaller budget. Remove
        -- only idle slots now; older live particles drain naturally.
        if not nextConfig.automaticAllocation then
            while #e.active > nextConfig.capacity do
                release(e, #e.active)
            end
        end
        e.capacity = math.max(nextConfig.capacity, #e.active)
        while #e.free > 0 and #e.active + #e.free > nextConfig.capacity do
            disposeParticle(table.remove(e.free))
        end
        prewarm(e, nextConfig.preallocate)
        refresh(e)
    end
    function controller:SetGradient(value: any)
        alive()
        e.gradientOverride = compileGradient(value)
        for _, p in e.active do
            applyGradient(e, p)
        end
    end
    function controller:SetEnabled(enabled: boolean)
        alive()
        e.enabled, e.credit = enabled, 0
        refresh(e)
    end
    function controller:SetPaused(paused: boolean)
        alive()
        e.paused = paused
        refresh(e)
    end
    function controller:SetTimeScale(scale: number)
        alive()
        e.timeScale = bounded(scale, 1, 0, 100, "TimeScale")
        refresh(e)
    end
    function controller:Step(seconds: number)
        alive()
        assert(not e.autoPlay or e.paused or e.timeScale == 0, "Pause or set AutoPlay=false before manual Step")
        local dt = bounded(seconds, 0, 0, 60, "Step seconds")
        advance(e, dt) -- Explicit simulation time: ignores Paused, TimeScale and visibility.
    end
    function controller:Prewarm(count: number?)
        alive()
        local defaultCount = if e.config.automaticAllocation then e.config.preallocate else e.capacity
        prewarm(e, integer(count, defaultCount, 0, e.capacity, "Prewarm count"))
    end
    function controller:GetStats()
        return {
            Alive = #e.active,
            Pooled = #e.free,
            Capacity = e.capacity,
            Dropped = e.dropped,
            Elapsed = e.elapsed,
            Completed = e.completed,
            Destroyed = e.dead
        }
    end

    -- A trailing call in { scope:UIParticles { ... } } expands both returns. Fusion
    -- recursively scans table children using pairs(), so the public controller must have
    -- no enumerable fields. Methods remain available via __index; freezing the facade
    -- prevents accidental fields from becoming children.
    controller = table.freeze(setmetatable({}, table.freeze({ __index = table.freeze(controller) })))

    local function updateAncestors()
        table.clear(e.ancestors)
        local current: Instance? = frame
        while current do
            if current:IsA("GuiObject") or current:IsA("LayerCollector") then
                e.ancestors[#e.ancestors + 1] = current
            end
            current = current.Parent
        end
    end
    updateAncestors()
    table.insert(scope, frame.AncestryChanged:Connect(updateAncestors))
    local function shutdown()
        if e.dead then
            return
        end
        e.dead = true
        if not e.completed then
            e.generation += 1
        end
        completeCallback = nil
        unregister(e)
        -- Labels stay parented, including the pool; the scoped Frame owns them all.
        for _, p in e.active do
            disconnectScrollResize(p)
        end
        for _, p in e.free do
            disconnectScrollResize(p)
        end
        table.clear(e.active)
        table.clear(e.free)
        table.clear(e.ancestors)
    end
    table.insert(
        scope,
        frame.Destroying:Connect(function()
            -- External destruction must release the Fusion bridges and remove the inner
            -- scope too. Normal scope cleanup has already marked the emitter dead.
            if not e.dead then
                -- Roblox is already destroying this Frame; do not re-enter Destroy().
                local index = table.find(scope, frame)
                if index then
                    table.remove(scope, index)
                end
                controller:Destroy()
            end
        end)
    )

    -- Pure Computed bridges make both raw values and states work across 0.3 builds. These
    -- only run when props change. They never participate in animation.
    local function watch(input: any, callback: (any) -> ())
        local state = scope:Computed(function(use)
            return use(input)
        end)
        scope:Observer(state):onChange(function()
            if not e.dead then
                callback(peek(state))
            end
        end)
        return peek(state)
    end
    watch(input, function(value)
        controller:SetConfig(resolve(value), props.RestartOnChange == true)
    end)
    watch(props.Gradient, function(value)
        controller:SetGradient(value)
    end)
    e.enabled = watch(if props.Enabled == nil then true else props.Enabled, function(value)
        controller:SetEnabled(value)
    end)
    e.paused = watch(if props.Paused == nil then false else props.Paused, function(value)
        controller:SetPaused(value)
    end)
    e.timeScale = bounded(
        watch(props.TimeScale or 1, function(value)
            controller:SetTimeScale(value)
        end),
        1,
        0,
        100,
        "TimeScale"
    )
    -- Last-in, first-out scope cleanup stops simulation before observers/instances die.
    table.insert(scope, shutdown)
    prewarm(e, initialConfig.preallocate)
    begin(e)
    constructing = false
    refresh(e)
    return frame, controller :: Controller
end

-- The compositor owns configuration and lifecycle only. Layers share the single PreRender
-- scheduler above; it does not add a heartbeat or particle states.
local function cloneConfig(value: any): any
    if typeof(value) ~= "table" then
        return value
    end
    local result = {}
    for key, item in value do
        result[key] = cloneConfig(item)
    end
    return result
end
local function sameConfig(a: any, b: any): boolean
    local kind = typeof(a)
    if kind ~= typeof(b) then
        return false
    end
    if kind == "table" then
        for key, value in a do
            if not sameConfig(value, b[key]) then
                return false
            end
        end
        for key in b do
            if a[key] == nil then
                return false
            end
        end
        return true
    elseif kind == "NumberSequence" or kind == "ColorSequence" then
        local left, right = a.Keypoints, b.Keypoints
        if #left ~= #right then
            return false
        end
        for i, key in left do
            if key.Time ~= right[i].Time or key.Value ~= right[i].Value then
                return false
            end
            if kind == "NumberSequence" and key.Envelope ~= right[i].Envelope then
                return false
            end
        end
        return true
    elseif kind == "NumberRange" then
        return a.Min == b.Min and a.Max == b.Max
    end
    return a == b
end
local function validateCanvasSize(value: any)
    if value == nil then
        return
    end
    local size = vector(value, ONE, "CanvasSize")
    assert(
        size.X >= 32 and size.X <= 4096 and size.Y >= 32 and size.Y <= 4096 and size.X % 1 == 0 and size.Y % 1 == 0,
        "CanvasSize requires whole pixel dimensions from 32 to 4096"
    )
end
local function projectLayers(value: any): { any }
    assert(
        type(value) == "table" and getmetatable(value) == nil,
        "Config must be a plain particle config or layered project"
    )
    validateCanvasSize(value.CanvasSize)
    if value.Layers == nil then
        compile(value)
        return { { Id = "layer-1", Name = "Particles", Config = value } }
    end
    assert(value.Version == nil or value.Version == 2, "Unsupported particle project version")
    for key in value do
        assert(
            key == "Version" or key == "Layers" or key == "CanvasSize" or key == "Clip" or key == "Editor",
            "Unknown project field: " .. tostring(key)
        )
    end
    assert(value.Clip == nil or type(value.Clip) == "boolean", "Project Clip must be boolean")
    local layers, ids = value.Layers, {}
    assert(
        type(layers) == "table" and getmetatable(layers) == nil and #layers >= 1 and #layers <= 32,
        "Projects require 1..32 layers"
    )
    local count = 0
    for index, layer in layers do
        count += 1
        assert(
            type(index) == "number" and index % 1 == 0 and index >= 1 and index <= #layers,
            "Layers must be a dense array"
        )
        assert(type(layer) == "table" and getmetatable(layer) == nil, "Each layer must be a plain table")
        for key in layer do
            assert(
                key == "Id" or key == "Name" or key == "Enabled" or key == "Config",
                "Unknown layer field: " .. tostring(key)
            )
        end
        assert(
            type(layer.Id) == "string" and #layer.Id > 0 and #layer.Id <= 100 and not ids[layer.Id],
            "Layer IDs must be unique nonempty strings"
        )
        assert(
            layer.Name == nil or (type(layer.Name) == "string" and #layer.Name <= 80),
            "Layer Name must be at most 80 characters"
        )
        assert(layer.Enabled == nil or type(layer.Enabled) == "boolean", "Layer Enabled must be boolean")
        ids[layer.Id] = true
        compile(layer.Config)
        validateCanvasSize(layer.Config.CanvasSize)
    end
    assert(count == #layers, "Layers must be a dense array")
    return layers
end

return function(outerScope: Scope, props: Properties): (Frame, Controller)
    assert(
        not RunService:IsRunning() or RunService:IsClient(),
        "UIParticles must run on the client or in Studio edit mode"
    )
    assert(props.Config == nil or props.Preset == nil, "Pass either Preset or Config, not both")
    local named = props.Preset ~= nil
    local registry: any = nil
    if named then
        local module = script.Parent:FindFirstChild("Configs")
        assert(module and module:IsA("ModuleScript"), "Install Configs beside UIParticles to use named presets")
        registry = require(module)
    end
    local input = if named then props.Preset else props.Config
    local function resolve(value)
        return if named then registry.Get(value) else value
    end
    local initial = resolve(peek(input))
    projectLayers(initial)
    compileGradient(peek(props.Gradient))
    local timeScale = bounded(peek(props.TimeScale), 1, 0, 100, "TimeScale")
    local enabled, paused = peek(props.Enabled) ~= false, peek(props.Paused) == true
    local gradient = peek(props.Gradient)
    local scope = Fusion.innerScope(outerScope)
    local frame = scope:New "Frame" {
        Name = props.Name or "UIParticles",
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Active = false,
        Position = props.Position or UDim2.fromScale(0, 0),
        Size = props.Size or UDim2.fromScale(1, 1),
        AnchorPoint = props.AnchorPoint or ZERO,
        ZIndex = props.ZIndex or 1,
        Parent = props.Parent,
        Visible = if props.Visible == nil then true else props.Visible,
        ClipsDescendants = if props.ClipsDescendants == nil
            then initial.Layers ~= nil and initial.Clip == true
            else props.ClipsDescendants
    } :: Frame
    local entries: { any } = {}
    local function setCanvas(entry: any, size: Vector2?)
        if size == entry.CanvasSize then
            return
        end
        if size == nil then
            if entry.CanvasScope then
                entry.Frame.Parent = frame
                Fusion.doCleanup(entry.CanvasScope)
                entry.CanvasScope, entry.DesignCanvas, entry.Reference, entry.CanvasScale = nil, nil, nil, nil
            end
            entry.CanvasSize = nil
            return
        end
        if entry.CanvasScope == nil then
            local canvasScope = Fusion.innerScope(entry.CanvasOwner)
            entry.CanvasScope = canvasScope
            -- This unscaled reference measures inherited UIScale, so fitting also works
            -- inside scaled interfaces without applying their scale twice.
            local reference = canvasScope:New "Frame" {
                Name = "DesignReference_" .. entry.Id,
                Parent = frame,
                BackgroundTransparency = 1,
                BorderSizePixel = 0,
                Position = UDim2.fromScale(0.5, 0.5),
                AnchorPoint = Vector2.new(0.5, 0.5),
                Size = UDim2.fromOffset(size.X, size.Y),
                Active = false
            } :: Frame
            local designCanvas = canvasScope:New "Frame" {
                Name = "DesignCanvas",
                Parent = reference,
                BackgroundTransparency = 1,
                BorderSizePixel = 0,
                Position = UDim2.fromScale(0.5, 0.5),
                AnchorPoint = Vector2.new(0.5, 0.5),
                Size = UDim2.fromScale(1, 1),
                Active = false,
                ClipsDescendants = frame.ClipsDescendants
            } :: Frame
            local canvasScale = canvasScope:New "UIScale" { Parent = designCanvas, Scale = 1 } :: UIScale
            entry.Reference, entry.DesignCanvas, entry.CanvasScale = reference, designCanvas, canvasScale
            local function fit()
                local host, basis = frame.AbsoluteSize, reference.AbsoluteSize
                canvasScale.Scale = if basis.X > 0 and basis.Y > 0
                    then math.max(0, math.min(host.X / basis.X, host.Y / basis.Y))
                    else 1
            end
            table.insert(canvasScope, frame:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit))
            table.insert(canvasScope, reference:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit))
            if entry.Frame then
                entry.Frame.Parent = designCanvas
            end
            fit()
        end
        local reference, canvasScale = entry.Reference, entry.CanvasScale
        reference.Size = UDim2.fromOffset(size.X, size.Y)
        local host, basis = frame.AbsoluteSize, reference.AbsoluteSize
        canvasScale.Scale = if basis.X > 0 and basis.Y > 0
            then math.max(0, math.min(host.X / basis.X, host.Y / basis.Y))
            else 1
        entry.CanvasSize = size
    end
    local function setLayerZIndex(entry: any)
        local z = math.max(1, frame.ZIndex + entry.Index - 1)
        entry.Frame.ZIndex = z
        -- Sibling ZIndexBehavior compares the outer wrappers too.
        if entry.Reference then
            entry.Reference.ZIndex = z
            entry.DesignCanvas.ZIndex = z
        end
    end
    local function particleConfig(config: any): any
        if config.CanvasSize == nil then
            return config
        end
        local result = table.clone(config)
        result.CanvasSize = nil
        return result
    end
    local dead, completed, constructing, editing = false, false, true, false
    local generation = 0
    local autoDestroy = false
    local finalStats: any = nil
    local callback = props.OnComplete
    local controller: any = {}
    local function alive()
        assert(not dead, "UIParticles controller has been cleaned up")
    end
    local function finish()
        if dead or completed or editing then
            return
        end
        for _, entry in entries do
            if not entry.Controller:IsComplete() then
                return
            end
        end
        completed = true
        local token, onComplete = generation, callback
        local function deliver()
            if dead or token ~= generation or not completed then
                return
            end
            local destroy = if props.DestroyOnComplete == nil then autoDestroy else props.DestroyOnComplete
            if destroy then
                controller:Destroy()
            end
            if onComplete then
                const notify: (Controller) -> () = onComplete
                task.defer(function()
                    if token ~= generation then
                        return
                    end
                    local ok, err = pcall(notify, controller)
                    if not ok then
                        warn("UIParticles OnComplete failed: " .. tostring(err))
                    end
                end)
            end
        end
        if constructing then
            task.defer(deliver)
        else
            deliver()
        end
    end
    function controller:Destroy()
        if dead then
            return
        end
        Fusion.doCleanup(scope)
    end
    function controller:GetLayer(id: string)
        for _, entry in entries do
            if entry.Id == id then
                return entry.Controller
            end
        end
        return nil
    end
    function controller:SetConfig(value: any, restart: any)
        alive()
        local layers = projectLayers(value)
        assert(
            restart == nil or type(restart) == "boolean" or type(restart) == "table",
            "restart must be a boolean or layer-ID map"
        )
        local previous = {}
        for _, entry in entries do
            previous[entry.Id] = entry
        end
        local nextEntries, added = {}, {}
        editing = true
        local ok, err = pcall(function()
            for index, layer in layers do
                if layer.Enabled == false then
                    continue
                end
                local entry = previous[layer.Id]
                if not entry then
                    local layerScope = Fusion.innerScope(scope)
                    table.insert(added, layerScope)
                    -- Always clean the emitter before its canvas, including when a canvas
                    -- is added after the emitter was already running.
                    entry = { Id = layer.Id, Scope = layerScope, CanvasOwner = Fusion.innerScope(layerScope) }
                    setCanvas(entry, layer.Config.CanvasSize or value.CanvasSize)
                    local config = particleConfig(layer.Config)
                    local child, controls = component(layerScope, {
                        Config = config,
                        Parent = entry.DesignCanvas or frame,
                        Name = layer.Name or layer.Id,
                        ZIndex = math.max(1, frame.ZIndex + index - 1),
                        Enabled = enabled,
                        Paused = paused,
                        TimeScale = timeScale,
                        AutoPlay = props.AutoPlay,
                        SuspendWhenHidden = props.SuspendWhenHidden,
                        DestroyOnComplete = false,
                        Gradient = gradient
                    }, finish)
                    entry.Frame, entry.Controller, entry.Config = child, controls, cloneConfig(config)
                end
                table.insert(nextEntries, entry)
            end
        end)
        if not ok then
            for _, item in added do
                Fusion.doCleanup(item)
            end
            editing = false
            error(err, 0)
        end
        -- Matching IDs retain particles unless restart is requested. Disabling or
        -- removing a layer explicitly disposes it; reordering does not restart it.
        local byId = {}
        for _, layer in layers do
            byId[layer.Id] = layer
        end
        for _, entry in nextEntries do
            local layer = byId[entry.Id]
            setCanvas(entry, layer.Config.CanvasSize or value.CanvasSize)
            local config = particleConfig(layer.Config)
            local reset = if type(restart) == "table" then restart[entry.Id] == true else restart == true
            if previous[entry.Id] and (reset or not sameConfig(entry.Config, config)) then
                entry.Controller:SetConfig(config, reset)
                entry.Config = cloneConfig(config)
            end
            entry.Frame.Name = layer.Name or entry.Id
            entry.Index = table.find(layers, layer)
            setLayerZIndex(entry)
            previous[entry.Id] = nil
        end
        for _, old in previous do
            Fusion.doCleanup(old.Scope)
        end
        autoDestroy = named
        for _, layer in layers do
            if
                layer.Enabled ~= false
                and ((layer.Config.EmissionMode or "Continuous") == "Continuous" or layer.Config.LifetimeMode == "Hold")
            then
                autoDestroy = false
                break
            end
        end
        entries = nextEntries
        if props.ClipsDescendants == nil then
            frame.ClipsDescendants = value.Layers ~= nil and value.Clip == true
        end
        generation += 1
        completed = false
        editing = false
        finish()
    end
    function controller:SetGradient(value: any)
        alive()
        compileGradient(value)
        gradient = value
        for _, entry in entries do
            entry.Controller:SetGradient(value)
        end
    end
    function controller:Emit(count: number?, id: string?): number
        alive()
        integer(count, 1, 0, 1000000, "Emit count")
        if id ~= nil then
            assert(self:GetLayer(id), "Layer is disabled or does not exist: " .. id)
        end
        if completed then
            completed = false
            generation += 1
        end
        local total = 0
        for _, entry in entries do
            if id == nil or entry.Id == id then
                total += entry.Controller:Emit(count)
            end
        end
        return total
    end
    function controller:Play()
        alive()
        generation += 1
        completed = false
        paused = false
        editing = true
        for _, entry in entries do
            entry.Controller:Play()
        end
        editing = false
        finish()
    end
    function controller:Reset(seed: number?)
        alive()
        if seed ~= nil then
            integer(seed, 1337, -2147483648, 2147483647, "Seed")
        end
        generation += 1
        completed = false
        for _, entry in entries do
            entry.Controller:Reset(seed)
        end
    end
    function controller:Stop(id: string?)
        alive()
        if id ~= nil then
            assert(self:GetLayer(id), "Layer is disabled or does not exist: " .. id)
        end
        for _, entry in entries do
            if id == nil or entry.Id == id then
                entry.Controller:Stop()
            end
        end
    end
    function controller:Clear()
        alive()
        for _, entry in entries do
            entry.Controller:Clear()
        end
    end
    function controller:SetEnabled(value: boolean)
        alive()
        enabled = value
        for _, entry in entries do
            entry.Controller:SetEnabled(value)
        end
    end
    function controller:SetPaused(value: boolean)
        alive()
        paused = value
        for _, entry in entries do
            entry.Controller:SetPaused(value)
        end
    end
    function controller:SetTimeScale(value: number)
        alive()
        timeScale = bounded(value, 1, 0, 100, "TimeScale")
        for _, entry in entries do
            entry.Controller:SetTimeScale(timeScale)
        end
    end
    function controller:Step(seconds: number)
        alive()
        bounded(seconds, 0, 0, 60, "Step seconds")
        assert(props.AutoPlay == false or paused or timeScale == 0, "Pause or set AutoPlay=false before manual Step")
        editing = true
        for _, entry in entries do
            entry.Controller:Step(seconds)
        end
        editing = false
        finish()
    end
    function controller:Prewarm(count: number?)
        alive()
        if count ~= nil then
            integer(count, 0, 0, 10000, "Prewarm count")
            for _, entry in entries do
                assert(count <= entry.Controller:GetStats().Capacity, "Prewarm count exceeds layer capacity")
            end
        end
        for _, entry in entries do
            entry.Controller:Prewarm(count)
        end
    end
    function controller:IsComplete(): boolean
        return completed
    end
    function controller:GetStats()
        if finalStats then
            return table.clone(finalStats)
        end
        local stats =
            { Alive = 0, Pooled = 0, Capacity = 0, Dropped = 0, Elapsed = 0, Completed = completed, Destroyed = dead }
        for _, entry in entries do
            local child = entry.Controller:GetStats()
            stats.Alive += child.Alive
            stats.Pooled += child.Pooled
            stats.Dropped += child.Dropped
            stats.Capacity += child.Capacity
            stats.Elapsed = math.max(stats.Elapsed, child.Elapsed)
        end
        return stats
    end
    controller = table.freeze(setmetatable({}, table.freeze({ __index = table.freeze(controller) })))
    -- Fit mode clips to the saved design bounds as well as the outer container. Mirror an
    -- explicit/reactive prop override without per-particle state work.
    table.insert(
        scope,
        frame:GetPropertyChangedSignal("ClipsDescendants"):Connect(function()
            for _, entry in entries do
                if entry.DesignCanvas then
                    entry.DesignCanvas.ClipsDescendants = frame.ClipsDescendants
                end
            end
        end)
    )
    table.insert(
        scope,
        frame:GetPropertyChangedSignal("ZIndex"):Connect(function()
            for _, entry in entries do
                setLayerZIndex(entry)
            end
        end)
    )
    table.insert(
        scope,
        frame.Destroying:Connect(function()
            if dead then
                return
            end
            local index = table.find(scope, frame)
            if index then
                table.remove(scope, index)
            end
            controller:Destroy()
        end)
    )
    local function watch<T>(value: Fusion.UsedAs<T>, action: (T) -> ()): ()
        local state = scope:Computed(function(use)
            return use(value)
        end)
        scope:Observer(state):onChange(function()
            if not dead then
                action(peek(state))
            end
        end)
    end
    watch(input, function(value)
        controller:SetConfig(resolve(value), props.RestartOnChange == true)
    end)
    watch(props.Gradient, function(value)
        controller:SetGradient(value)
    end)
    watch(if props.Enabled == nil then true else props.Enabled, function(value)
        controller:SetEnabled(value)
    end)
    watch(if props.Paused == nil then false else props.Paused, function(value)
        controller:SetPaused(value)
    end)
    watch(props.TimeScale or 1, function(value)
        controller:SetTimeScale(value)
    end)
    controller:SetConfig(initial, true)
    table.insert(scope, function()
        finalStats = controller:GetStats()
        finalStats.Alive = 0
        finalStats.Pooled = 0
        finalStats.Destroyed = true
        dead = true
        if not completed then
            generation += 1
        end
        callback = nil
        table.clear(entries)
    end)
    constructing = false
    return frame, controller :: Controller
end
