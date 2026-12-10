-- This is the complete public UIParticles.Config schema; the UI is generated from it.
local GradientBlend = require(script.Parent.Dependencies).GetGradientBlend()
local AllocationPolicy = require(script.Parent.Dependencies).GetAllocationPolicy()
local ALLOCATION_FIELDS = { MaxParticles = true, MaxSpawnPerStep = true, Preallocate = true }
type FieldKind =
    "bool"
    | "canvas"
    | "color"
    | "curve"
    | "enum"
    | "number"
    | "optionalcolor"
    | "optionalnumber"
    | "points"
    | "range"
    | "text"
    | "textures"
    | "udim2"
    | "vec2"
type FieldValue =
    boolean
    | number
    | string
    | Color3
    | ColorSequence
    | NumberRange
    | NumberSequence
    | UDim2
    | Vector2
    | { string }
    | { Vector2 }
type FieldOptions = {
    Automatic: boolean?,
    Integer: boolean?,
    Label: string?,
    Max: number?,
    Min: number?,
    Options: ({ string } | { number })?,
    Static: boolean?,
    Step: number?
}
type Group = {
    Default: { [string]: FieldValue }?,
    Fields: { Field },
    Help: string?,
    Key: string?,
    Name: string,
    Title: string
}
type Field = FieldOptions & {
    Default: FieldValue?,
    Group: Group,
    Help: string,
    Kind: FieldKind,
    Name: string?,
    Path: string
}
type FieldDraft = FieldOptions & {
    Default: FieldValue?,
    Group: Group?,
    Help: string?,
    Kind: FieldKind?,
    Name: string?,
    Path: string?
}
local S: any = { Groups = {}, Fields = {}, ByPath = {} }
local groupHelp: { [string]: string } = {
    ["Layer canvas"] = "Choose whether this layer follows the full parent or fits a centered design canvas. Each layer can use a different aspect ratio. Locked layers keep scale and pixel-offset geometry proportional, leaving unused space transparent. Changing the preview size tests the layout without changing saved design sizes.",
    Emission = "Control when particles are created, how many appear, how long they live, and whether the effect loops continuously or ends after a burst or duration.",
    Optimization = "Auto derives capacity and spawn budgets from emission mode, burst count, rate, maximum lifetime and duration. It warms only a small startup pool and grows on demand. Copied legacy allocation values are ignored in Auto. Manual restores explicit control. Curve/path sampling quality is not changed.",
    ["Origin & shape"] = "Place the emitter and choose the area particles spawn within. Space selects scale fractions or pixels for movement and spread; Origin retains its independent UDim2 components.",
    Velocity = "Set launch direction, speed, acceleration, and drag. These combine with any path, orbit, or wobble movement. Different Min and Max values randomize each particle.",
    Target = "Bring particles from any spawn position to one destination. Position is relative to Origin in the selected Space; zero returns to Origin. Progress blends the complete movement toward the target, so paths, velocity, orbit, and wobble also converge. Add to enable.",
    Path = "Move particles along a Bezier curve or a series of straight segments. Progress controls travel over their lifetime. Add this group to reveal its settings and canvas handles.",
    Orbit = "Add circular or elliptical motion around each particle's moving position. Radius sets the ellipse, Speed controls rotation, and Phase sets its starting angle. Add to enable.",
    Wobble = "Add gentle side-to-side or up-and-down movement. Amplitude sets the distance and Frequency sets the speed on each axis. Useful for drifting sparks or floating feathers. Add to enable.",
    ["Size & appearance"] = "Set the base image size, per-particle size variation, and size, transparency, and color changes over each particle's lifetime.",
    ["Image gradient"] = "Apply a UIGradient across each particle image. Color and transparency keys describe positions on the image. Blend Color recolors the resolved gradient, including component overrides; choose a mode and opacity, with a live preview. Offset X/Y Over Life animate its placement over particle lifetime, added to the base Offset. Add to enable.",
    ["Image scroll"] = "Flow a repeating texture inside each particle. Movement, lifetime, rotation and appearance still work normally; Image gradient covers the clipping window and can animate its own offset. Uses CanvasGroup, so the containing ScreenGui needs ZIndexBehavior Sibling. Best for a few trail/ribbon layers because each group uses a render texture. Add to enable.",
    Rotation = "Set the initial angle, continuous spin, additional rotation over lifetime, and optional alignment to the direction of travel.",
    Flutter = "Repeatedly squeeze each particle's width to imitate a turning feather, leaf, or glint. Frequency sets the speed; MinWidth controls how thin it becomes. Add to enable and reveal these settings.",
    ["Texture & sampling"] = "Choose the image or random image pool, crop a texture, adjust render order, and control curve sampling quality.",
    Flipbook = "Animate particles using a grid-based spritesheet. Choose frame size, columns, frame count, playback speed, looping, and random starting frames. Add to enable."
}
const function group(name: string, key: string?, defaults: { [string]: FieldValue }?): Group
    const g: Group = {
        Name = name,
        Title = name:gsub("%a[%w_]*", function(word)
            return word:sub(1, 1):upper() .. word:sub(2)
        end),
        Key = key,
        Default = defaults,
        Help = groupHelp[name],
        Fields = {}
    }
    table.insert(S.Groups, g)
    return g
end
const function field(
    g: Group,
    path: string,
    kind: FieldKind,
    default: FieldValue?,
    help: string,
    options: FieldOptions?
)
    const f = (options or {}) :: FieldDraft
    f.Path, f.Kind, f.Default, f.Help, f.Group = path, kind, default, help, g
    f.Name = path:match("[^.]+$")
    table.insert(g.Fields, f :: Field)
    table.insert(S.Fields, f)
    S.ByPath[path] = f
end
local canvas = group("Layer canvas")
field(
    canvas,
    "CanvasSize",
    "canvas",
    nil,
    "Parent fills the available parent. Locked saves this layer's design width and height, uniformly fits it inside the parent, and centers it. All positions, paths, particle sizes and pixel offsets use that design space. Locking captures the current preview size; edit the dimensions below or choose Use preview size to recapture. Other layers keep their own settings.",
    { Min = 32, Max = 4096, Integer = true, Step = 1 }
)
local emission = group("Emission")
field(
    emission,
    "EmissionMode",
    "enum",
    "Continuous",
    "Continuous runs until stopped. Burst emits once. Duration emits for a fixed time, then lets particles finish.",
    { Options = { "Continuous", "Burst", "Duration" } }
)
field(
    emission,
    "BurstCount",
    "number",
    8,
    "Particles emitted together at the start of Burst or Duration mode. Use zero for a timed effect without an initial burst.",
    { Min = 0, Max = 1000000, Integer = true }
)
field(
    emission,
    "EmissionDuration",
    "number",
    1,
    "Seconds of emission in Duration mode. Particle lifetimes continue after this ends.",
    { Min = 0, Max = 3600, Step = 0.1 }
)
field(
    emission,
    "Rate",
    "number",
    8,
    "Automatic particles per second in Continuous or Duration mode. Burst mode ignores Rate.",
    { Min = 0, Max = 1000000, Step = 1 }
)
field(emission, "Lifetime", "range", 1, "Particle lifetime in seconds.", { Min = 0.001, Step = 0.1 })
field(
    emission,
    "LifetimeMode",
    "enum",
    "Expire",
    "Expire removes particles at Lifetime. Hold keeps them permanently: lifetime number/color curves stay at their final values, while scrolling, spin, velocity, orbit, wobble, flutter and looping flipbooks keep running. Use Burst with BurstCount 1 for a permanent ribbon. Hold particles occupy MaxParticles until Clear or Destroy; Stop ends emission but does not remove them. An ending transparency of 1 still makes the held particle invisible.",
    { Options = { "Expire", "Hold" } }
)
field(
    emission,
    "StartTime",
    "number",
    0,
    "Start and replay this many seconds into the effect. Existing startup particles appear already aged, skipping their fade-in, movement and other early animation. Later particles still start at age zero. The skipped time counts toward emission duration and lifetime; a completed one-shot stays completed. Uses one bounded simulation step, subject to capacity and MaxSpawnPerStep.",
    { Min = 0, Max = 3600, Step = 0.1 }
)
field(emission, "Seed", "number", 1337, "Reset/replay uses this random seed.", {
    Min = -2147483648,
    Max = 2147483647,
    Integer = true
})
local optimization = group("Optimization")
field(
    optimization,
    "AllocationMode",
    "enum",
    "Auto",
    "Auto recalculates allocation when emission settings change, including duplicated and imported layers. Old Preallocate, MaxParticles and MaxSpawnPerStep values do not control Auto pools. Manual uses the saved numeric values instead. This does not change curve or path sampling quality.",
    { Label = "Allocation Mode", Options = { "Auto", "Manual" } }
)
field(
    optimization,
    "MaxParticles",
    "number",
    128,
    "Auto: conservative peak capacity from burst count plus rate times maximum lifetime, limited by emission duration when applicable. This is a working-pool target, not a count of precreated objects or an emission cutoff. Explicit Emit calls and older live configurations may temporarily grow the capacity; live particles finish before it shrinks. A 10,000-particle safety ceiling remains. Manual: use the saved hard cap, including for Emit calls.",
    { Label = "Particle Capacity", Min = 1, Max = 10000, Integer = true, Automatic = true }
)
field(
    optimization,
    "MaxSpawnPerStep",
    "number",
    64,
    "Auto uses the greater of the calculated capacity and 64 attempts per step. The 64-attempt floor preserves seeded startup catch-up for existing presets; already-expired attempts do not create GUI objects. Larger effects raise the budget automatically, up to 10,000. Manual restores a separate per-step birth limit.",
    { Label = "Births Per Step", Min = 1, Max = 10000, Integer = true, Automatic = true }
)
field(
    optimization,
    "Preallocate",
    "number",
    0,
    "Auto warms the initial burst plus up to 0.25 seconds of emission, never more than the calculated capacity or 32 particles per layer. Remaining slots are created only as needed and reused. Lowering demand discards surplus idle objects; live particles are not removed early. Manual uses this many upfront objects.",
    { Label = "Startup Preallocation", Min = 0, Max = 10000, Integer = true, Automatic = true }
)
field(
    optimization,
    "HoldLimit",
    "number",
    128,
    "Only for Auto with Continuous emission, Hold lifetime and nonzero Rate. These particles never expire, so rate times lifetime cannot predict a finite population. Stop adding particles at this safety ceiling. Older layers fall back to their saved MaxParticles ceiling until this value is set. Use Burst for a fixed permanent ribbon.",
    { Label = "Endless Hold Limit", Min = 1, Max = 10000, Integer = true }
)
local shape = group("Origin & shape")
field(
    shape,
    "Space",
    "enum",
    "Offset",
    "Offset uses canvas pixels; Scale uses fractions of canvas width and height. Applies to target positions, path points, spread, velocity, orbit, and wobble. Switching Space reinterprets existing numbers; it does not convert them.",
    { Options = { "Offset", "Scale" } }
)
field(
    shape,
    "Origin",
    "udim2",
    UDim2.fromScale(0.5, 0.5),
    "UDim2 anchor inside the particle layer. XS/YS are fractions of the canvas; XO/YO are pixel offsets. Options > Origin drag units chooses which pair O edits, using the corresponding Scale or Offset snap step."
)
field(
    shape,
    "SpawnShape",
    "enum",
    "Point",
    "Point emits at Origin. Box fills a rectangle; BoxEdge emits only on its four edges, weighted by displayed edge length. Ellipse fills an ellipse; Ring emits on its rim. Spread supplies the full width and height.",
    { Options = { "Point", "Box", "BoxEdge", "Ellipse", "Ring" } }
)
field(
    shape,
    "Spread",
    "vec2",
    Vector2.zero,
    "Full width and height of the centered spawn shape, in the selected Space. Blue edges and corners snap the resulting dimensions using Options > Scale snap step or Offset snap step. Point shapes ignore Spread.",
    { Min = 0 }
)
local motion = group("Velocity")
field(
    motion,
    "DirectionMode",
    "enum",
    "Fixed",
    "Fixed uses Direction as an absolute launch angle. Outward launches away from the shape center; Inward launches toward it, independently for each spawn point. In radial modes Direction is an additional angle: keep it at 0 to aim exactly away/toward the center, or use a range for angular variation. An exact-center spawn uses a seeded random direction. This sets initial velocity, not a homing target; use Target to stop at or follow a destination.",
    { Options = { "Fixed", "Outward", "Inward" } }
)
field(
    motion,
    "Direction",
    "range",
    0,
    "Degrees: Fixed mode uses 0 right and 90 down. Outward/Inward modes add this angle to each particle's radial direction; 0 aims exactly away from/toward the center. A range adds launch-angle variation. Speed must be greater than zero to move.",
    { Step = 5 }
)
field(motion, "Speed", "range", 0, "Space units per second.", { Min = 0, Step = 1 })
field(motion, "Acceleration", "vec2", Vector2.zero, "Constant acceleration in Space units per second squared.")
field(motion, "Drag", "number", 0, "Linear drag coefficient per second.", { Min = 0, Max = 10000, Step = 0.1 })
local target = group("Target", "Target", { Position = Vector2.zero, Progress = NumberSequence.new(0, 1) })
field(
    target,
    "Target.Position",
    "vec2",
    Vector2.zero,
    "Destination relative to Origin, in the selected Space. (0, 0) targets Origin. For example, (0.2, -0.1) in Scale targets a point 20% of the canvas width right and 10% of its height above Origin. Drag the T handle to place it; the small marker at the connector's end is the exact destination."
)
field(
    target,
    "Target.Progress",
    "curve",
    NumberSequence.new(0, 1),
    "How far particles have converged over normalized lifetime: 0 follows the usual movement; 1 reaches and holds the exact target, regardless of spawn spread, path, velocity, orbit, or wobble. The default arrives at the end of life. Reach 1 earlier (for example at time 0.8) to hold at the target while fading out. Values are clamped to 0..1. Keep the final envelope at zero for every particle to arrive.",
    { Min = 0, Max = 1, Step = 0.05 }
)
local path = group("Path", "Path", {
    Kind = "Bezier",
    Points = { Vector2.zero, Vector2.new(80, -120), Vector2.new(230, 80), Vector2.new(320, -100) }
})
field(path, "Path.Kind", "enum", "Bezier", "Connected Bezier segments or straight polyline segments.", {
    Options = { "Bezier", "Polyline" }
})
field(path, "Path.Points", "points", {}, "Drag numbered handles in the preview, or edit each coordinate.")
field(
    path,
    "Path.Progress",
    "curve",
    NumberSequence.new(0, 1),
    "Normalized age to path progress. Use decreasing values to reverse direction.",
    { Min = 0, Max = 1 }
)
field(
    path,
    "Path.ConstantSpeed",
    "bool",
    false,
    "Map progress to approximate traveled distance; Progress still controls timing."
)
field(path, "Path.Samples", "number", 128, "Path sampling intervals. Increase for tight bends or sharp corners.", {
    Min = 8,
    Max = 1024,
    Integer = true
})
local orbit = group("Orbit", "Orbit", { Radius = Vector2.new(40, 20), Speed = 90, Phase = 0 })
field(orbit, "Orbit.Radius", "vec2", Vector2.zero, "Ellipse radii, in Space units.")
field(orbit, "Orbit.Speed", "range", 90, "Angular speed, degrees per second.", { Step = 5 })
field(orbit, "Orbit.Phase", "range", 0, "Initial angle, in degrees.", { Step = 5 })
local wobble = group("Wobble", "Wobble", { Amplitude = Vector2.new(10, 15), Frequency = Vector2.new(1, 1) })
field(
    wobble,
    "Wobble.Amplitude",
    "vec2",
    Vector2.zero,
    "Sinusoidal displacement on each axis; begins at zero displacement."
)
field(wobble, "Wobble.Frequency", "vec2", Vector2.new(1, 1), "Cycles per second on each axis.", { Step = 0.1 })
local appearance = group("Size & appearance")
field(
    appearance,
    "Size",
    "udim2",
    UDim2.fromOffset(16, 16),
    "Base sprite width and height, independent of movement Space. XS/YS are fractions of the particle layer; XO/YO add pixel offsets. Lifetime size curves multiply this base size.",
    { Min = 0 }
)
field(
    appearance,
    "AspectRatio",
    "optionalnumber",
    nil,
    "Optional width / height ratio for each particle. For example, 1 is square, 2 is twice as wide as tall, and 0.5 is portrait. Fits inside the animated Size bounds and follows parent resizing. Applies to scrolling particles too. Clear the input or click X to restore unconstrained sizing. This is separate from the layer design canvas.",
    { Label = "Aspect Ratio", Min = 0.000001, Max = 1000000, Step = 0.1 }
)
field(appearance, "SizeVariation", "range", 1, "One random size multiplier per particle.", { Min = 0, Step = 0.1 })
field(appearance, "Scale", "curve", 1, "Overall size multiplier over normalized lifetime.", { Min = 0, Step = 0.1 })
field(appearance, "Width", "curve", 1, "Additional width multiplier over normalized lifetime.", { Min = 0, Step = 0.1 })
field(appearance, "Height", "curve", 1, "Additional height multiplier over normalized lifetime.", {
    Min = 0,
    Step = 0.1
})
field(
    appearance,
    "BaseTransparency",
    "number",
    0,
    "Overall particle transparency, independent of the lifetime curve. 0 preserves the curve; 1 hides the particle. Fades and keyframe times remain unchanged. Combined as 1 - (1 - overall) * (1 - curve).",
    { Label = "Overall Transparency", Min = 0, Max = 1, Step = 0.05 }
)
field(
    appearance,
    "Transparency",
    "curve",
    0,
    "0 is opaque; 1 is invisible. Envelopes use stable per-particle randomness.",
    { Min = 0, Max = 1, Step = 0.05 }
)
field(
    appearance,
    "BackgroundTransparency",
    "number",
    1,
    "Transparency of each particle's rectangular background: 0 is opaque, 1 is fully transparent (the default). Applies to the ImageLabel, or to the CanvasGroup for scrolling particles. Scrolling particles' Transparency also fades the whole group, including this background. Internal texture tiles and emitter frames stay transparent.",
    { Min = 0, Max = 1, Step = 0.05 }
)
field(
    appearance,
    "Color",
    "color",
    Color3.new(1, 1, 1),
    "A constant color or color keyframes over normalized lifetime. Tints both the image and BackgroundColor3; lower Background Transparency to show the background."
)
local gradient = group("Image gradient", "Gradient", {
    Color = ColorSequence.new(Color3.new(1, 1, 1)),
    Transparency = 0,
    Rotation = 0,
    Offset = Vector2.zero,
    Enabled = true
})
field(
    gradient,
    "Gradient.Color",
    "color",
    Color3.new(1, 1, 1),
    "Static colors across each particle image, like a child UIGradient. These keypoints are spatial positions, not particle age. Multiplies the image tint; use white Color for faithful gradient colors.",
    { Static = true }
)
field(
    gradient,
    "Gradient.BlendColor",
    "optionalcolor",
    nil,
    "Optional solid color blended over the resolved Image Gradient Color, including a Gradient override passed to the component. None preserves the base. Mode chooses the blend; Opacity controls its strength. The saved base ColorSequence stays editable.",
    { Label = "Blend Color" }
)
field(
    gradient,
    "Gradient.BlendMode",
    "enum",
    "Overlay",
    "How Blend Color combines with the base or overridden gradient. Overlay preserves shadows/highlights; Normal mixes toward the chosen color, Multiply darkens and Screen lightens. The result preview uses the renderer's calculation.",
    { Label = "Blend Mode", Options = GradientBlend.Modes :: { string } }
)
field(
    gradient,
    "Gradient.BlendOpacity",
    "number",
    1,
    "Strength of Blend Color: 0 preserves the base gradient; 1 applies the full blend. Equivalent to color alpha (1 minus transparency). This does not change the particle's or gradient's transparency.",
    { Label = "Blend Opacity", Min = 0, Max = 1, Step = 0.05 }
)
field(
    gradient,
    "Gradient.Transparency",
    "curve",
    0,
    "Transparency across each image: 0 opaque, 1 invisible. Spatial positions, independent of particle lifetime. Envelopes are not supported by UIGradient.",
    { Min = 0, Max = 1, Step = 0.05, Static = true }
)
field(gradient, "Gradient.Rotation", "number", 0, "Static gradient angle in degrees, relative to the particle image.", {
    Step = 5
})
field(
    gradient,
    "Gradient.Offset",
    "vec2",
    Vector2.zero,
    "Base gradient displacement as a fraction of the particle image width and height. Offset X/Y Over Life are added to this position.",
    { Step = 0.01 }
)
field(
    gradient,
    "Gradient.OffsetXOverLife",
    "curve",
    0,
    "Horizontal displacement added to Offset.X over normalized particle lifetime: 0 is birth, 1 is the end of Lifetime. Values are fractions of image width; negative moves left, positive moves right. For a left-to-right shine, use keys (0, -1) and (1, 1), with Offset.X at 0. Supports curve presets and stable random envelopes. StartTime starts partway through; Hold retains the final value.",
    { Label = "Offset X over life", Step = 0.05 }
)
field(
    gradient,
    "Gradient.OffsetYOverLife",
    "curve",
    0,
    "Vertical displacement added to Offset.Y over normalized particle lifetime. Values are fractions of image height; negative moves up, positive moves down. Combine with Offset X Over Life for diagonal sweeps. Supports curve presets and stable random envelopes. Pause and playback speed follow the particle clock; Hold retains the final value.",
    { Label = "Offset Y over life", Step = 0.05 }
)
field(
    gradient,
    "Gradient.Enabled",
    "bool",
    true,
    "Enable the spatial image gradient while retaining its saved settings."
)
local scroll = group("Image scroll", "Scroll", {
    Velocity = Vector2.new(0.1, 0),
    TileSize = Vector2.new(1, 1),
    Rotation = 0,
    Offset = Vector2.zero,
    RandomStart = false
})
field(
    scroll,
    "Scroll.Velocity",
    "vec2",
    Vector2.new(0.1, 0),
    "Texture repeats per simulated second. Positive X moves right; positive Y moves down, relative to the particle's rotation. Negative values reverse the flow. (0, 0) holds a static repeated image. Uses the same playback clock as the particle, including speed, pause, and StartTime.",
    { Step = 0.05 }
)
field(
    scroll,
    "Scroll.TileSize",
    "vec2",
    Vector2.new(1, 1),
    "One texture repeat's size as fractions of the particle bounds, independent of movement Space. (0.5, 1) fits two copies across the width and one vertically; X corresponds to Length in a horizontal scrolling strip. Each component allows 1/32..32. Crops/flipbooks use ceil(1/X) by ceil(1/Y) copies plus one on each shifting axis, with at most 64 total.",
    { Min = 1 / 32, Max = 32, Step = 0.05 }
)
field(
    scroll,
    "Scroll.Rotation",
    "enum",
    0,
    "Rotate only the scrolling texture clockwise by 0, 90, 180 or 270 degrees. Use 90 or 270 to turn a vertical source texture into a horizontal one, or vice versa. Fits the rotated image inside each existing repeat, preserving particle Size, Rotation, Tile Size, scrolling direction and the Image Gradient. Also rotates cropped images and individual flipbook frames.",
    { Label = "Texture Rotation", Options = { 0, 90, 180, 270 } }
)
field(
    scroll,
    "Scroll.Offset",
    "vec2",
    Vector2.zero,
    "Starting texture phase in repeats. Values wrap modulo 1: 0.5 shifts the image half of one tile to the right/down. This offsets the moving texture. Image gradient covers the particle window and uses its own Offset and Offset X/Y Over Life settings.",
    { Step = 0.05 }
)
field(
    scroll,
    "Scroll.RandomStart",
    "bool",
    false,
    "Add a seeded random starting phase to each moving axis once per particle. Does not randomize an axis whose Velocity is zero. Replay uses the same Seed and reproduces the phases."
)
local rotation = group("Rotation")
field(rotation, "Rotation", "range", 0, "Initial rotation, or texture alignment offset when OrientToMotion is on.", {
    Step = 5
})
field(rotation, "Spin", "range", 0, "Angular speed in degrees per second.", { Step = 5 })
field(rotation, "RotationOverLife", "curve", 0, "Additional rotation in degrees over normalized lifetime.", { Step = 5 })
field(rotation, "OrientToMotion", "bool", false, "Point the sprite's right side in its direction of travel.")
local flutter = group("Flutter", "Flutter", { Frequency = 1, MinWidth = 0.15 })
field(flutter, "Flutter.Frequency", "range", 0, "Width-squeeze frequency in cycles per second.", { Min = 0, Step = 0.1 })
field(flutter, "Flutter.MinWidth", "number", 0.15, "Smallest width multiplier reached during a flutter.", {
    Min = 0,
    Max = 1,
    Step = 0.05
})
local sprite = group("Texture & sampling")
field(
    sprite,
    "Texture",
    "text",
    "",
    "Image content ID. Numeric IDs become rbxassetid://. Browse shows images from this draft and saved projects. Selecting one also copies its saved Flipbook and crop origin; multiple setups offer a choice. Manual ID entry keeps current settings."
)
field(
    sprite,
    "Textures",
    "textures",
    nil,
    "Optional random image pool; overrides Texture. Click used images to add/remove them, or enter IDs manually. A saved Flipbook selection stages that setup for the whole pool; the last setup chosen wins. Apply commits IDs and settings together; Cancel keeps both unchanged. Empty uses Texture."
)
field(sprite, "ImageRectOffset", "vec2", Vector2.zero, "Top-left crop offset in source texture pixels.", {
    Integer = true
})
field(sprite, "ImageRectSize", "vec2", Vector2.zero, "Static crop size. Zero uses the full image.", { Integer = true })
field(sprite, "ZIndexOffset", "number", 0, "Offset relative to the emitter layer's ZIndex.", {
    Min = -10000,
    Max = 10000,
    Integer = true
})
field(sprite, "CurveSamples", "number", 64, "Intervals used to bake appearance/progress curves.", {
    Min = 8,
    Max = 512,
    Integer = true
})
local flipbook = group("Flipbook", "Flipbook", {
    FrameSize = Vector2.new(64, 64),
    Columns = 4,
    Frames = 16,
    FPS = 12,
    Loop = true,
    RandomStart = false
})
field(
    flipbook,
    "Flipbook.FrameSize",
    "vec2",
    Vector2.new(64, 64),
    "Width and height of each sprite frame in source texture pixels.",
    { Min = 1, Integer = true }
)
field(flipbook, "Flipbook.Columns", "number", 4, "Number of columns in the spritesheet.", {
    Min = 1,
    Max = 10000,
    Integer = true
})
field(flipbook, "Flipbook.Frames", "number", 16, "Total frames, read left-to-right then top-to-bottom.", {
    Min = 1,
    Max = 10000,
    Integer = true
})
field(flipbook, "Flipbook.FPS", "number", 0, "Frames per second. Zero plays the strip across one lifetime.", {
    Min = 0,
    Max = 10000,
    Step = 1
})
field(flipbook, "Flipbook.Loop", "bool", false, "Wrap the animation instead of holding its last frame.")
field(flipbook, "Flipbook.RandomStart", "bool", false, "Choose a random starting frame for each particle.")

function S.Clone(value: unknown): unknown
    if typeof(value) ~= "table" then
        return value
    end
    local out: { [unknown]: unknown } = {}
    for k, v in value :: { [unknown]: unknown } do
        out[k] = S.Clone(v)
    end
    return out
end
-- Compare actual values, including sequences; userdata identity is not equality.
function S.Equal(a, b)
    if a == b then
        return true
    end
    local kind = typeof(a)
    if kind ~= typeof(b) then
        if kind == "NumberRange" and type(b) == "number" then
            return a.Min == b and a.Max == b
        end
        if type(a) == "number" and typeof(b) == "NumberRange" then
            return b.Min == a and b.Max == a
        end
        return false
    end
    if kind == "table" then
        for key, value in a do
            if not S.Equal(value, b[key]) then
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
        local x, y = a.Keypoints, b.Keypoints
        if #x ~= #y then
            return false
        end
        for i, k in x do
            if
                k.Time ~= y[i].Time
                or k.Value ~= y[i].Value
                or (kind == "NumberSequence" and k.Envelope ~= y[i].Envelope)
            then
                return false
            end
        end
        return true
    elseif kind == "NumberRange" then
        return a.Min == b.Min and a.Max == b.Max
    end
    return false
end
function S.Component(value, component: string?): unknown
    if not component then
        return value
    end
    for key in component:gmatch("[^.]+") do
        if value == nil then
            return nil
        end
        if type(value) == "number" and (key == "Min" or key == "Max") then
            continue
        end
        value = value[key]
    end
    return value
end
function S.Get(config, path: string, fallback: boolean?): unknown
    if fallback ~= false and config.AllocationMode ~= "Manual" and (ALLOCATION_FIELDS[path] or path == "HoldLimit") then
        const budget = AllocationPolicy.Resolve(config)
        if path == "MaxParticles" then
            return budget.MaxParticles
        end
        if path == "MaxSpawnPerStep" then
            return budget.MaxSpawnPerStep
        end
        if path == "Preallocate" then
            return budget.Preallocate
        end
        return budget.HoldLimit
    end
    const field = S.ByPath[path]
    local current: unknown = config
    const gradient = config.Gradient
    if path == "Gradient.BlendColor" and type(gradient) == "table" and gradient.BlendColor == nil then
        current = gradient.OverlayColor
        if current ~= nil then
            return current
        end
        current = config
    end
    for key in path:gmatch("[^.]+") do
        if current == nil then
            break
        end
        if type(current) ~= "table" then
            -- A saved group can be malformed, so known fields fall back to their
            -- defaults.
            assert(field, "Config paths must traverse tables")
            current = nil
            break
        end
        current = (current :: { [string]: unknown })[key]
    end
    if current == nil and fallback ~= false then
        return if field then field.Default else nil
    end
    return current
end
-- Nil means active; a reason explains why a saved value is currently unused.
function S.UnusedReason(config, path: string): string?
    if ALLOCATION_FIELDS[path] and config.AllocationMode ~= "Manual" then
        return "Calculated automatically from this layer's emission settings. Switch Allocation Mode to Manual to override."
    end
    if
        path == "HoldLimit"
        and (config.AllocationMode == "Manual" or not AllocationPolicy.Resolve(config).UnboundedHold)
    then
        return "Only needed for Auto with Continuous emission, Hold lifetime and a nonzero Rate."
    end
    local mode = S.Get(config, "EmissionMode")
    if path == "EmissionDuration" and mode ~= "Duration" then
        return "Set Emission Mode to Duration to use this value."
    end
    if path == "BurstCount" and mode == "Continuous" then
        return "Used by Burst and Duration emission modes."
    end
    if path == "Rate" and mode == "Burst" then
        return "Burst emits its Burst Count once and does not use Rate."
    end
    if path == "Rate" and mode == "Duration" and S.Get(config, "EmissionDuration") == 0 then
        return "Increase Emission Duration above zero to use automatic emission."
    end
    if
        path == "MaxSpawnPerStep"
        and (
            mode == "Burst"
            or S.Get(config, "Rate") == 0
            or (mode == "Duration" and S.Get(config, "EmissionDuration") == 0)
        )
    then
        return "Used for automatic births when Rate is above zero and emission runs for a nonzero duration."
    end
    if path == "Spread" and S.Get(config, "SpawnShape") == "Point" then
        return "Point emits at Origin. Choose Box, BoxEdge, Ellipse, or Ring to use Spread."
    end
    local function zeroRange(value)
        return if typeof(value) == "NumberRange" then value.Min == 0 and value.Max == 0 else value == 0
    end
    if (path == "Direction" or path == "DirectionMode") and zeroRange(S.Get(config, "Speed")) then
        return "Set Speed above zero to use launch direction. Acceleration and paths work independently."
    end
    if path == "Texture" and config.Textures ~= nil then
        return "The Textures image pool overrides Texture. Remove the pool to use a single image."
    end
    if path == "ImageRectSize" and config.Flipbook ~= nil then
        return "Flipbook uses Frame Size instead of Image Rect Size."
    end
    const gradient = config.Gradient
    if
        path:sub(1, 9) == "Gradient."
        and path ~= "Gradient.Enabled"
        and type(gradient) == "table"
        and gradient.Enabled == false
    then
        return "Turn on Image Gradient > Enabled to use these saved settings."
    end
    if
        (path == "Gradient.BlendMode" or path == "Gradient.BlendOpacity")
        and typeof(S.Get(config, "Gradient.BlendColor")) ~= "Color3"
    then
        return "Choose an Image Gradient > Blend Color to use these settings."
    end
    if path == "Scroll.RandomStart" and S.Get(config, "Scroll.Velocity") == Vector2.zero then
        return "Random Start affects moving texture axes. Set Image Scroll > Velocity above or below zero."
    end
    if (path == "Orbit.Speed" or path == "Orbit.Phase") and S.Get(config, "Orbit.Radius") == Vector2.zero then
        return "Set an Orbit Radius component above zero to use orbital motion."
    end
    if path == "Wobble.Frequency" and S.Get(config, "Wobble.Amplitude") == Vector2.zero then
        return "Set a nonzero Wobble Amplitude to use its Frequency."
    end
    if path == "Flutter.MinWidth" and zeroRange(S.Get(config, "Flutter.Frequency")) then
        return "Set Flutter Frequency above zero to use Min Width."
    end
    return nil
end
function S.Set(config, path: string, value)
    local out = S.Clone(config)
    local parts = string.split(path, ".")
    local parent = out
    for i = 1, #parts - 1 do
        parent[parts[i]] = parent[parts[i]] or {}
        parent = parent[parts[i]]
    end
    if path == "Gradient.BlendColor" then
        parent.OverlayColor = nil
    end
    parent[parts[#parts]] = value
    return out
end
function S.GroupDefaults(config, g)
    local value = S.Clone(g.Default)
    if (config.Space or "Offset") == "Scale" then
        if g.Key == "Path" then
            for i, v in value.Points do
                value.Points[i] = Vector2.new(v.X / 512, v.Y / 320)
            end
        end
        if g.Key == "Orbit" then
            value.Radius = Vector2.new(0.1, 0.1)
        end
        if g.Key == "Wobble" then
            value.Amplitude = Vector2.new(0.015, 0.025)
        end
    end
    return value
end
function S.Upgrade(config)
    -- Old editor presets used Rate=0 and an unsaved preview burst count.
    local result = S.Clone(config)
    if result.Layers then
        -- Older projects fitted the entire composition. Copy that design size into each
        -- layer once so unlocking one never unlocks the others.
        if result.CanvasSize ~= nil then
            S.Validate(result)
        end
        for _, layer in result.Layers do
            layer.Config = S.Upgrade(layer.Config)
            if layer.Config.CanvasSize == nil then
                layer.Config.CanvasSize = result.CanvasSize
            end
        end
        result.CanvasSize = nil
    elseif result.EmissionMode == nil and result.Rate == 0 then
        result.EmissionMode = "Burst"
        result.BurstCount = result.BurstCount or 8
    end
    if not result.Layers and result.Gradient and result.Gradient.OverlayColor ~= nil then
        GradientBlend.Compile(result.Gradient)
        if result.Gradient.BlendColor == nil then
            result.Gradient.BlendColor = result.Gradient.OverlayColor
        end
        result.Gradient.OverlayColor = nil
    end
    return result
end
function S.Finite(n)
    return type(n) == "number" and n == n and math.abs(n) < math.huge
end
const function checkNumber(n: number, f: FieldOptions & { Path: string })
    assert(S.Finite(n), f.Path .. " must be finite")
    assert(f.Min == nil or n >= f.Min, f.Path .. " is below its minimum")
    assert(f.Max == nil or n <= f.Max, f.Path .. " exceeds its maximum")
    assert(not f.Integer or n % 1 == 0, f.Path .. " must be an integer")
end
function S.Validate(config)
    assert(type(config) == "table" and getmetatable(config) == nil, "Config must be a plain table")
    if config.Layers ~= nil then
        assert(config.Version == nil or config.Version == 2, "Unsupported project version")
        for key in config do
            assert(
                key == "Version" or key == "Layers" or key == "CanvasSize" or key == "Clip" or key == "Editor",
                "Unknown project field: " .. tostring(key)
            )
        end
        if config.Editor ~= nil then
            local editor = config.Editor
            assert(type(editor) == "table" and getmetatable(editor) == nil, "Project Editor must be a plain table")
            for key in editor do
                assert(
                    key == "CanvasSize"
                        or key == "PreviewDuration"
                        or key == "BackgroundColor"
                        or key == "BackgroundTransparency"
                        or key == "Guides"
                        or key == "Grid",
                    "Unknown editor setting: " .. tostring(key)
                )
            end
            local size = editor.CanvasSize
            assert(
                size == nil
                    or (
                        typeof(size) == "Vector2"
                        and S.Finite(size.X)
                        and S.Finite(size.Y)
                        and size.X >= 32
                        and size.X <= 4096
                        and size.Y >= 32
                        and size.Y <= 4096
                        and size.X % 1 == 0
                        and size.Y % 1 == 0
                    ),
                "Editor.CanvasSize requires whole pixel dimensions from 32 to 4096"
            )
            local color = editor.BackgroundColor
            if color ~= nil then
                assert(typeof(color) == "Color3", "Editor.BackgroundColor must be Color3")
                for _, v in { color.R, color.G, color.B } do
                    assert(S.Finite(v) and v >= 0 and v <= 1, "Editor.BackgroundColor requires RGB values from 0 to 1")
                end
            end
            local alpha = editor.BackgroundTransparency
            assert(
                alpha == nil or (S.Finite(alpha) and alpha >= 0 and alpha <= 1),
                "Editor.BackgroundTransparency requires 0 to 1"
            )
            for _, key in { "Guides", "Grid" } do
                assert(editor[key] == nil or type(editor[key]) == "boolean", "Editor." .. key .. " must be boolean")
            end
            local duration = editor.PreviewDuration
            assert(
                duration == nil or (S.Finite(duration) and duration >= 0.1 and duration <= 3600),
                "Editor.PreviewDuration requires 0.1 to 3600 seconds"
            )
        end
        assert(config.Clip == nil or type(config.Clip) == "boolean", "Project Clip must be boolean")
        if config.CanvasSize ~= nil then
            local size = config.CanvasSize
            assert(typeof(size) == "Vector2", "CanvasSize must be Vector2")
            assert(
                S.Finite(size.X)
                    and S.Finite(size.Y)
                    and size.X >= 32
                    and size.X <= 4096
                    and size.Y >= 32
                    and size.Y <= 4096
                    and size.X % 1 == 0
                    and size.Y % 1 == 0,
                "CanvasSize requires whole pixel dimensions from 32 to 4096"
            )
        end
        assert(
            type(config.Layers) == "table" and #config.Layers >= 1 and #config.Layers <= 32,
            "Projects require 1..32 layers"
        )
        local ids = {}
        local count = 0
        for index, layer in config.Layers do
            count += 1
            assert(
                type(index) == "number" and index % 1 == 0 and index >= 1 and index <= #config.Layers,
                "Layers must be a dense array"
            )
            assert(type(layer) == "table" and getmetatable(layer) == nil, "Layer must be a plain table")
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
                "Layer names must be at most 80 characters"
            )
            assert(layer.Enabled == nil or type(layer.Enabled) == "boolean", "Layer Enabled must be boolean")
            assert(
                type(layer.Config) == "table" and layer.Config.Layers == nil,
                "Layer Config must be a particle config"
            )
            ids[layer.Id] = true
            S.Validate(layer.Config)
        end
        assert(count == #config.Layers, "Layers must be a dense array")
        return config
    end
    local validRoots = {}
    for _, f in S.Fields do
        validRoots[f.Path:match("^[^.]+")] = true
    end
    for key in config do
        assert(validRoots[key], "Unknown config field: " .. tostring(key))
    end
    for _, g in S.Groups do
        if g.Key and config[g.Key] ~= nil then
            assert(typeof(config[g.Key]) == "table", g.Key .. " must be a table")
            local names = {}
            for _, f in g.Fields do
                names[f.Name] = true
            end
            if g.Key == "Gradient" then
                names.OverlayColor = true
                GradientBlend.Compile(config.Gradient)
            end
            for k in config[g.Key] do
                assert(names[k], "Unknown field: " .. g.Key .. "." .. tostring(k))
            end
        end
    end
    for _, f in S.Fields do
        local v = S.Get(config, f.Path, false)
        if v == nil then
            continue
        end
        local t = typeof(v)
        local k = f.Kind
        if k == "number" or k == "optionalnumber" then
            checkNumber(v, f)
        elseif k == "range" then
            if t == "NumberRange" then
                checkNumber(v.Min, f)
                checkNumber(v.Max, f)
                assert(v.Min <= v.Max, "Range minimum exceeds maximum")
            else
                checkNumber(v, f)
            end
        elseif k == "curve" then
            if t == "NumberSequence" then
                for _, p in v.Keypoints do
                    assert(S.Finite(p.Value) and S.Finite(p.Envelope), "Invalid curve keypoint")
                    if f.Static then
                        checkNumber(p.Value, f)
                        assert(p.Envelope == 0, "Image gradients do not support envelopes")
                    end
                end
            else
                assert(S.Finite(v), f.Path .. " must be a number or NumberSequence")
                if f.Static then
                    checkNumber(v, f)
                end
            end
        elseif k == "vec2" or k == "canvas" or k == "udim2" then
            assert(t == (if k == "udim2" then "UDim2" else "Vector2"), f.Path .. " has the wrong type")
            local nums = if k == "udim2" then { v.X.Scale, v.X.Offset, v.Y.Scale, v.Y.Offset } else { v.X, v.Y }
            for _, n in nums do
                checkNumber(n, f)
            end
        elseif k == "enum" then
            assert(table.find(f.Options, v), "Unknown " .. f.Path)
        elseif k == "bool" then
            assert(t == "boolean", f.Path .. " must be boolean")
        elseif k == "text" then
            assert(t == "string", f.Path .. " must be a string")
        elseif k == "optionalcolor" then
            assert(t == "Color3" or v == false, f.Path .. " must be a Color3, false, or omitted")
            if t == "Color3" then
                for _, channel in { v.R, v.G, v.B } do
                    assert(
                        S.Finite(channel) and channel >= 0 and channel <= 1,
                        f.Path .. " requires RGB values from 0 to 1"
                    )
                end
            end
        elseif k == "color" then
            assert(t == "Color3" or t == "ColorSequence", "Color must be Color3 or ColorSequence")
        elseif k == "textures" or k == "points" then
            assert(t == "table" and #v > 0, f.Path .. " must be a nonempty array")
            for key, item in v do
                assert(
                    type(key) == "number" and key % 1 == 0 and key >= 1 and key <= #v,
                    f.Path .. " must be a dense array"
                )
                assert(
                    typeof(item) == (if k == "textures" then "string" else "Vector2"),
                    f.Path .. " has an invalid item"
                )
                if k == "points" then
                    assert(S.Finite(item.X) and S.Finite(item.Y), "Path coordinates must be finite")
                end
            end
        end
    end
    AllocationPolicy.Resolve(config) -- Same allocation validation as the production runtime.
    if config.Path then
        assert(type(config.Path.Points) == "table", "Path requires Points")
        local n = #config.Path.Points
        assert(n >= 2 and n <= 1024, "Path requires 2..1024 points")
        assert(
            config.Path.Kind == "Polyline" or n == 2 or n == 3 or (n - 1) % 3 == 0,
            "Bezier requires 2, 3, 4, 7, 10, ... points"
        )
    end
    if config.Orbit then
        assert(config.Orbit.Radius, "Orbit requires Radius")
    end
    if config.Wobble then
        assert(config.Wobble.Amplitude, "Wobble requires Amplitude")
    end
    if config.Flipbook then
        assert(
            config.Flipbook.FrameSize and config.Flipbook.Columns and config.Flipbook.Frames,
            "Flipbook requires FrameSize, Columns and Frames"
        )
    end
    if
        config.Scroll
        and (config.Flipbook or (config.ImageRectSize and config.ImageRectSize.X ~= 0 and config.ImageRectSize.Y ~= 0))
    then
        local size = S.Get(config, "Scroll.TileSize")
        local velocity = S.Get(config, "Scroll.Velocity")
        local offset = S.Get(config, "Scroll.Offset")
        local columns = math.ceil(1 / size.X) + (if velocity.X ~= 0 or offset.X % 1 ~= 0 then 1 else 0)
        local rows = math.ceil(1 / size.Y) + (if velocity.Y ~= 0 or offset.Y % 1 ~= 0 then 1 else 0)
        assert(
            columns * rows <= 64,
            "Scroll with an image crop or Flipbook requires at most 64 copies; increase Scroll.TileSize"
        )
    end
    return config
end
-- Preview metadata never constrains the runtime parent. Legacy open drafts can supply
-- their previous global settings once; new projects use square 360.
function S.WithPreview(config, legacy: { [string]: unknown }?)
    local project = S.AsProject(config)
    local editor = project.Editor or {}
    local fallback = project.Layers[1].Config.CanvasSize or Vector2.new(360, 360)
    local function dimension(key: string, default: number): number
        local value = legacy and legacy[key]
        return if type(value) == "number"
                and S.Finite(value)
                and value >= 32
                and value <= 4096
                and value % 1 == 0
            then value
            else default
    end
    local duration = legacy and legacy.Duration
    project.Editor = {
        CanvasSize = editor.CanvasSize or Vector2.new(dimension("Width", fallback.X), dimension("Height", fallback.Y)),
        PreviewDuration = editor.PreviewDuration or (if type(duration) == "number"
                and S.Finite(duration)
                and duration >= 0.1
                and duration <= 3600
            then duration
            else 3)
    }
    local background = legacy and legacy.Background
    if type(background) == "string" then
        local hex = background:match("^#?(%x%x%x%x%x%x)$")
        background = if hex
            then Color3.fromRGB(tonumber(hex:sub(1, 2), 16), tonumber(hex:sub(3, 4), 16), tonumber(hex:sub(5, 6), 16))
            else nil
    end
    project.Editor.BackgroundColor = editor.BackgroundColor
        or (if typeof(background) == "Color3" then background else Color3.fromRGB(16, 22, 33))
    local transparency = legacy and legacy.BackgroundTransparency
    project.Editor.BackgroundTransparency = if editor.BackgroundTransparency ~= nil
        then editor.BackgroundTransparency
        else if type(transparency) == "number"
                and S.Finite(transparency)
                and transparency >= 0
                and transparency <= 1
            then transparency
            else 0
    for _, key in { "Guides", "Grid" } do
        project.Editor[key] = if editor[key] ~= nil
            then editor[key]
            else if legacy and type(legacy[key]) == "boolean" then legacy[key] else true
    end
    if project.Clip == nil then
        project.Clip = legacy ~= nil and legacy.Clip == true
    end
    S.Validate(project)
    return project
end
function S.AsProject(config)
    local result = S.Upgrade(config)
    S.Validate(result)
    if not result.Layers then
        result = { Version = 2, Layers = { { Id = "layer-1", Name = "Particles", Enabled = true, Config = result } } }
    end
    result.Version = 2
    return result
end
return S
