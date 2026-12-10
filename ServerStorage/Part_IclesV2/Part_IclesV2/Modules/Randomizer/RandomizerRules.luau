--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    Bounds and value generators for the Randomizer.
      derive(typeName, propKey, propDef) -> rule or nil: bounds from byTypeAndName, then byName, then
        defaults from propDef.type and nonNegative. nil (row hidden) for excluded keys, enums,
        asset ids and instance refs. A raw PE has its own table, having no TypeRegistry entry.
      roll(rule) -> a value of the rule's shape; rollScalar, rollNumberRange, rollNumberSequence,
        rollColor, rollColorSequence, rollVector, rollUDim2, rollBoolean and rollEnum are its parts.
      byName, byTypeAndName, typeExcludes, globalExcludes, PALETTE_MODES.
    EmitCount, EmitDelay and EmitDuration are virtualEmitAttr: they live on the item, not in
    PartIcleProperties.
]]

local RandomizerRules = {}

-- Bounds and policy only. The shape comes from propDef.type at derive time, since one key
-- can differ by type (Lifetime is a NumberRange on Part, a number on Trail).
RandomizerRules.byName = {
    -- On the item, not in TypeRegistry: always a scalar.
    EmitCount = { min = 1, max = 40, integer = true, perfSensitive = true, virtualEmitAttr = true },
    EmitDelay = { min = 0, max = 2, perfSensitive = true, virtualEmitAttr = true },
    EmitDuration = { min = 0, max = 3, perfSensitive = true, virtualEmitAttr = true },

    TotalKeyFrames = { min = 20, max = 180, integer = true, perfSensitive = true },
    Rate = { min = 1, max = 80, perfSensitive = true },
    Lifetime = { min = 0.1, max = 5, perfSensitive = true, minKeypoints = 3, maxKeypoints = 7 },
    FlipbookFramerate = {
        min = 1,
        max = 60,
        perfSensitive = true,
        minKeypoints = 3,
        maxKeypoints = 7
    },
    MeshFrameFramerate = {
        min = 1,
        max = 60,
        perfSensitive = true,
        minKeypoints = 3,
        maxKeypoints = 7
    },

    Transparency = { min = 0, max = 1, minKeypoints = 3, maxKeypoints = 7 },
    LightEmission = { min = 0, max = 1, minKeypoints = 3, maxKeypoints = 7 },
    LightInfluence = { min = 0, max = 1, minKeypoints = 3, maxKeypoints = 7 },
    Brightness = { min = 0, max = 2, minKeypoints = 3, maxKeypoints = 7 },
    Speed = { min = -20, max = 50, minKeypoints = 3, maxKeypoints = 7 },
    SizeX = { min = 0.1, max = 10, minKeypoints = 3, maxKeypoints = 7 },
    SizeY = { min = 0.1, max = 10, minKeypoints = 3, maxKeypoints = 7 },
    SizeZ = { min = 0.1, max = 10, minKeypoints = 3, maxKeypoints = 7 },
    Width0 = { min = 0.1, max = 10, minKeypoints = 3, maxKeypoints = 7 },
    Width1 = { min = 0.1, max = 10, minKeypoints = 3, maxKeypoints = 7 },
    CurveSize0 = { min = -5, max = 5, minKeypoints = 3, maxKeypoints = 7 },
    CurveSize1 = { min = -5, max = 5, minKeypoints = 3, maxKeypoints = 7 },
    TextureLength = { min = 0.5, max = 10, minKeypoints = 3, maxKeypoints = 7 },
    TextureSpeed = { min = -5, max = 5, minKeypoints = 3, maxKeypoints = 7 },
    Segments = { min = 20, max = 60, integer = true, minKeypoints = 3, maxKeypoints = 7 },

    Range = { min = 4, max = 60, minKeypoints = 3, maxKeypoints = 7 },
    WidthScale = { min = 0, max = 2, minKeypoints = 3, maxKeypoints = 7 },
    AccelStrength = { min = -50, max = 50, minKeypoints = 3, maxKeypoints = 7 },

    -- MinLength's max <= MaxLength's min: a Trail with MinLength > MaxLength draws
    -- nothing or distorts.
    MinLength = { min = 0, max = 5 },
    MaxLength = { min = 5, max = 50 },
    Drag = { min = 0, max = 20 },
    Turbulence = { min = 0, max = 3, minKeypoints = 2, maxKeypoints = 5 },
    TurbulenceFrequency = { min = 0.1, max = 10 },
    ZOffset = { min = -2, max = 2 },
    -- 0 = solid volume, 1 = surface shell. Without the nonNegative flag auto-derive would
    -- roll -10..10.
    ShapePartial = { min = 0, max = 1 },

    -- ImageLabel: AnchorPoint is 0..1, the rest are integers.
    AnchorPoint = { min = 0, max = 1 },
    ZIndex = { min = 0, max = 32, integer = true },
    GridCols = { min = 1, max = 16, integer = true },
    GridRows = { min = 1, max = 16, integer = true },

    -- Lightning: each segment is a part, and jitter rebuilds the bolt JitterRate times a
    -- second.
    SegmentCount = { min = 6, max = 24, integer = true, perfSensitive = true },
    JitterRate = { min = 2, max = 30, perfSensitive = true },
    ForkChance = { min = 0, max = 0.6, perfSensitive = true },
    ForkDepth = { min = 0, max = 2, integer = true, perfSensitive = true },
    ForkLengthScale = { min = 0.2, max = 0.7 },
    Amplitude = { min = 0.05, max = 0.4 },
    AmplitudeDecay = { min = 0.2, max = 0.8 },
    Sag = { min = -0.3, max = 0.3 },
    SagShape = { min = 0.4, max = 2 },
    SeekRadius = { min = 10, max = 80 },
    SeekBias = { min = 0, max = 1 },
    RetargetSpeed = { min = 0, max = 80 },
    GrowthSpeed = { min = -100, max = 100 },
    Length = { min = 5, max = 60 },
    Thickness = { min = 0.05, max = 0.5, minKeypoints = 2, maxKeypoints = 4 },
    ScrollSpeed = { min = -4, max = 4 },
    Waves = { min = 1, max = 8 },

    -- CameraShake: amplitude in studs (the noise spans about ±0.5, so the peak is about
    -- half).
    ShakeAmplitude = { min = 0, max = 3, minKeypoints = 2, maxKeypoints = 5 },
    ShakeRotAmplitude = { min = 0, max = 2, minKeypoints = 2, maxKeypoints = 5 },
    ShakeFrequency = { min = 2, max = 25 },
    ShakeFalloff = { min = 0, max = 150 },

    -- Rocks: each chunk is a simulated body.
    ChunkCount = { min = 4, max = 16, integer = true, perfSensitive = true },
    ChunkScale = { min = 0.3, max = 2 },
    Bounciness = { min = 0, max = 0.8 },
    Friction = { min = 0, max = 0.8 },
    TumbleSpeed = { min = 0, max = 540 },

    -- Rope: Stiffness is relaxation passes per substep.
    Stiffness = { min = 1, max = 8, integer = true, perfSensitive = true },
    BendStiffness = { min = 0, max = 1 },
    Damping = { min = 0, max = 0.2 },
    WindAmplitude = { min = 0, max = 3 },
    WindFrequency = { min = 0.5, max = 6 },
    Slack = { min = 1, max = 2 },
    LaunchSpeed = { min = 10, max = 120 },
    GrowIn = { min = 0, max = 0.4 },
    ThicknessProfile = { min = 0.1, max = 1.5, minKeypoints = 2, maxKeypoints = 4 },

    -- Distortion (screen UV units).
    Wavelength = { min = 0.3, max = 3 },
    NoiseScale = { min = 0.5, max = 6 },
    LensRadius = { min = 0.5, max = 3 },
    Falloff = { min = 0, max = 120 },
    Strength = { min = 0.3, max = 2 }
}

-- Keys rolled on one type only. Trail rolls its Duration (stored as EmitDuration); the
-- other types roll the emit attribute EmitDuration.
RandomizerRules.typeExcludes = {
    -- Trail does not use the emit attributes.
    Trail = { EmitCount = true, EmitDelay = true, EmitDuration = true },
    Part = { Duration = true },
    Beam = { Duration = true },
    PointLight = { Duration = true },
    Highlight = { Duration = true },
    Attachment = { Duration = true },
    Model = { Duration = true },
    Lightning = { Duration = true },
    CameraShake = { Duration = true },
    Sound = { Duration = true },
    Rocks = { Duration = true },
    Rope = { Duration = true },
    Container = { Duration = true },
    Force = { Duration = true },
    Reactor = { Duration = true },
    -- Resolution rebuilds the shared canvas: a performance setting, not a look.
    Distortion = { Duration = true, Resolution = true }
}

-- Never rolled on any type: authored setup, not variety. AccelerationTowardsInstance
-- needs the user's AccelTarget; Strength still rolls.
RandomizerRules.globalExcludes = {
    AccelerationTowardsInstance = true,
    Reacts = true,
    ScaleMotion = true,
    ScaleRotation = true,
    Gravity = true,
    SinkOut = true,
    InheritFloor = true,
    PinMode = true,
    RopeLength = true,
    MotionTarget = true,
    SpawnTarget = true,
    DeathMode = true,
    DeathWindow = true,
    SeekRetarget = true,
    -- Distortion's field setup is authored; Amplify relies on an engine bug and must
    -- never turn on by itself.
    FieldKind = true,
    EpicenterMode = true,
    Amplify = true,
    AllowOverdrive = true
}

-- A rule from override bounds, shaped by propDef.type.
local function _decorateOverride(override, propDef)
    if override.virtualEmitAttr then
        return {
            scalar = true,
            min = override.min,
            max = override.max,
            integer = override.integer,
            perfSensitive = override.perfSensitive,
            virtualEmitAttr = true
        }
    end
    -- No propDef (a key not in TypeRegistry): no shape to roll.
    if not propDef then
        return nil
    end

    local nn = propDef.nonNegative or false
    -- nonNegative clamps lo to 0 even over a negative override, or TypeRegistry.write
    -- would clamp the roll afterwards and pile values up at 0.
    local lo = override.min
    if lo == nil then
        lo = nn and 0 or -10
    end
    if nn and lo < 0 then
        lo = 0
    end
    local hi = override.max
    if hi == nil then
        hi = 10
    end
    local rule = {
        min = lo,
        max = hi,
        integer = override.integer,
        perfSensitive = override.perfSensitive
    }
    local t = propDef.type
    if t == "boolean" then
        return { coin = true }
    end
    if t == "enum" then
        return nil
    end
    if t == "ColorSequence" then
        return { colorSequence = true }
    end
    if t == "NumberSequence" then
        rule.numberSequence = true
        rule.minKeypoints = override.minKeypoints or 3
        rule.maxKeypoints = override.maxKeypoints or 7
        return rule
    end
    if t == "NumberRange" then
        rule.numberRange = true
        return rule
    end
    if t == "number" then
        rule.scalar = true
        return rule
    end
    if t == "Vector3" then
        return { vector = true, axes = 3, min = lo, max = hi }
    end
    if t == "Vector2" then
        return { vector = true, axes = 2, min = lo, max = hi }
    end
    if t == "UDim2" then
        return { udim2 = true }
    end
    return nil
end

-- No override: defaults from propDef.type and nonNegative.
local function _autoFromPropDef(propDef)
    if not propDef then
        return nil
    end
    if propDef.type == "boolean" then
        return { coin = true }
    end
    if propDef.type == "enum" then
        return nil
    end
    if propDef.type == "ColorSequence" then
        return { colorSequence = true }
    end
    local nn = propDef.nonNegative or false
    if propDef.type == "NumberSequence" then
        return { numberSequence = true, min = nn and 0 or -10, max = 10, minKeypoints = 3, maxKeypoints = 7 }
    end
    if propDef.type == "NumberRange" then
        return { numberRange = true, min = nn and 0 or -10, max = 10 }
    end
    if propDef.type == "number" then
        return { scalar = true, min = nn and 0 or -10, max = 10 }
    end
    if propDef.type == "Vector3" then
        return { vector = true, axes = 3, min = -10, max = 10 }
    end
    if propDef.type == "Vector2" then
        return { vector = true, axes = 2, min = -10, max = 10 }
    end
    if propDef.type == "UDim2" then
        return { udim2 = true }
    end
    return nil
end

-- Kinds of the native ParticleEmitter properties (a PE has no TypeRegistry entry).
-- Booleans are left out; the emit attributes take the virtualEmitAttr path.
local PE_PROP_TYPES = {
    Rate = "scalarPos",
    Lifetime = "numberRange",
    SpreadAngle = "vector2", -- degrees
    EmitCount = "scalarPosInt",
    EmitDelay = "scalarNonNeg",
    EmitDuration = "scalarNonNeg",
    Brightness = "scalarPos",
    Size = "numberSequence",
    Transparency = "numberSequence",
    Color = "colorSequence",
    Squash = "numberSequence",
    LightEmission = "scalarUnit",
    LightInfluence = "scalarUnit",
    ZOffset = "scalarSym",
    Speed = "numberRange",
    RotSpeed = "numberRange",
    Rotation = "numberRange",
    Acceleration = "vector3",
    Drag = "scalarNonNeg",
    VelocityInheritance = "scalarUnit",
    TimeScale = "scalarPos",
    FlipbookFramerate = "numberRange"
}

-- Native-scale bounds where the kind's defaults (numberRange 0..5, numberSequence 0..1)
-- are too small.
local PE_BOUNDS = {
    Speed = { min = 0, max = 50 },
    RotSpeed = { min = -360, max = 360 },
    Rotation = { min = 0, max = 360 },
    Lifetime = { min = 0.1, max = 5 },
    Size = { min = 0.5, max = 5 },
    Squash = { min = -10, max = 10 },
    Rate = { min = 1, max = 80 },
    FlipbookFramerate = { min = 1, max = 60 },
    Brightness = { min = 0, max = 100 },
    -- PE clamps both to 0..1. LightInfluence rolls a value 25% of the time and 0
    -- otherwise, so most rolled PEs stay unlit.
    LightEmission = { min = 0, max = 1 },
    LightInfluence = { min = 0, max = 1, probability = 0.25 },
    -- Negative spread angles mean nothing.
    SpreadAngle = { vector = true, axes = 2, min = 0, max = 360 }
}

local function _peRule(propKey)
    local kind = PE_PROP_TYPES[propKey]
    if not kind then
        return nil
    end
    local override = PE_BOUNDS[propKey]
    local rule
    if kind == "scalarPos" then
        local hi = override and override.max or ((propKey == "Rate" or propKey == "FlipbookFramerate") and 30 or 2)
        local lo = override and override.min or 0
        rule = { scalar = true, min = lo, max = hi }
    elseif kind == "scalarPosInt" then
        rule = { scalar = true, min = 0, max = 50, integer = true }
    elseif kind == "scalarNonNeg" then
        rule = { scalar = true, min = 0, max = 3 }
    elseif kind == "scalarUnit" then
        local lo = override and override.min or 0
        local hi = override and override.max or 1
        rule = { scalar = true, min = lo, max = hi, probability = override and override.probability }
    elseif kind == "scalarSym" then
        rule = { scalar = true, min = -2, max = 2 }
    elseif kind == "numberRange" then
        local lo = override and override.min or 0
        local hi = override and override.max or 5
        rule = { numberRange = true, min = lo, max = hi }
    elseif kind == "vector2" then
        local lo = override and override.min or -180
        local hi = override and override.max or 180
        rule = { vector = true, axes = 2, min = lo, max = hi }
    elseif kind == "vector3" then
        rule = { vector = true, axes = 3, min = -10, max = 10 }
    elseif kind == "numberSequence" then
        local lo = override and override.min or 0
        local hi = override and override.max or 1
        rule = { numberSequence = true, min = lo, max = hi }
    elseif kind == "colorSequence" then
        rule = { colorSequence = true }
    end
    if rule then
        rule.nativePE = true
    end
    -- Emit attributes are written on the item, not as emitter properties.
    if propKey == "EmitCount" or propKey == "EmitDelay" or propKey == "EmitDuration" then
        rule.virtualEmitAttr = true
        rule.nativePE = nil
    end
    return rule
end

-- Per-type bounds where a property's native scale differs; ahead of byName
-- (ColorCorrection Brightness is -1..1).
RandomizerRules.byTypeAndName = {
    ColorCorrection = {
        Brightness = { min = -1, max = 1, minKeypoints = 3, maxKeypoints = 7 },
        Contrast = { min = -1, max = 1, minKeypoints = 3, maxKeypoints = 7 },
        Saturation = { min = -1, max = 1, minKeypoints = 3, maxKeypoints = 7 }
    },
    Atmosphere = {
        Density = { min = 0, max = 1, minKeypoints = 3, maxKeypoints = 7 },
        Offset = { min = 0, max = 1, minKeypoints = 3, maxKeypoints = 7 },
        Glare = { min = 0, max = 24, minKeypoints = 3, maxKeypoints = 7 },
        Haze = { min = 0, max = 10, minKeypoints = 3, maxKeypoints = 7 }
    },
    Distortion = {
        -- byName's Amplitude and Speed are tuned for Lightning and Part.
        Amplitude = { min = 0.1, max = 1, minKeypoints = 2, maxKeypoints = 5 },
        Speed = { min = -8, max = 8 }
    }
}

function RandomizerRules.derive(typeName, propKey, propDef)
    if RandomizerRules.globalExcludes[propKey] then
        return nil
    end
    if typeName == "PE" then
        return _peRule(propKey)
    end
    local excludes = RandomizerRules.typeExcludes[typeName]
    if excludes and excludes[propKey] then
        return nil
    end

    -- Trail Duration is stored as a "min, max" string: roll a number, the writer makes it
    -- a string.
    if typeName == "Trail" and propKey == "Duration" then
        return { scalar = true, min = 0, max = 3, perfSensitive = true, stringForm = true }
    end

    local typeOverrides = RandomizerRules.byTypeAndName[typeName]
    local override = typeOverrides and typeOverrides[propKey] or RandomizerRules.byName[propKey]
    if override then
        return _decorateOverride(override, propDef)
    end

    return _autoFromPropDef(propDef)
end

function RandomizerRules.rollScalar(rule)
    -- probability: the chance of rolling a value instead of 0 (PE LightInfluence).
    if rule.probability and math.random() > rule.probability then
        return 0
    end
    local lo, hi = rule.min or 0, rule.max or 1
    if rule.integer then
        return math.random(math.floor(lo), math.floor(hi))
    end
    return lo + math.random() * (hi - lo)
end

function RandomizerRules.rollNumberRange(rule)
    local lo, hi = rule.min or 0, rule.max or 1
    local a = lo + math.random() * (hi - lo)
    local b = lo + math.random() * (hi - lo)
    if a > b then
        a, b = b, a
    end
    return NumberRange.new(a, b)
end

-- 2 keypoints at 0 and 1, or minKeypoints..maxKeypoints when rule.randomizeKeypoints is
-- on.
function RandomizerRules.rollNumberSequence(rule)
    local minKp, maxKp
    if rule.randomizeKeypoints then
        minKp = rule.minKeypoints or 3
        maxKp = rule.maxKeypoints or 7
    else
        minKp, maxKp = 2, 2
    end
    local n = math.random(minKp, maxKp)
    local times = { 0 }
    for i = 1, n - 2 do
        table.insert(times, math.random())
    end
    table.insert(times, 1)
    table.sort(times)
    local lo, hi = rule.min or 0, rule.max or 1
    local rangeSpan = hi - lo
    local kps = {}
    for _, t in ipairs(times) do
        local v = lo + math.random() * rangeSpan
        if rule.integer then
            v = math.floor(v + 0.5)
        end
        -- Envelope up to half the headroom to the nearer bound, so it stays inside [lo,
        -- hi].
        local headroom = math.min(v - lo, hi - v)
        local env = math.random() * headroom * 0.5
        if rule.integer then
            env = math.floor(env + 0.5)
        end
        table.insert(kps, NumberSequenceKeypoint.new(t, v, env))
    end
    return NumberSequence.new(kps)
end

function RandomizerRules.rollColor()
    local h = math.random()
    local s = 0.6 + math.random() * 0.4
    local v = 0.5 + math.random() * 0.5
    return Color3.fromHSV(h, s, v)
end

-- Palette modes and their weights when the mode is Auto.
local COLOR_MODES = {
    { name = "Analogous", weight = 3 },
    { name = "Complementary", weight = 2 },
    { name = "Monochrome", weight = 2 },
    { name = "Warm", weight = 1 },
    { name = "Cool", weight = 1 },
    { name = "WhiteToColor", weight = 1 }
}

local function pickColorMode()
    local total = 0
    for _, m in ipairs(COLOR_MODES) do
        total = total + m.weight
    end
    local r = math.random() * total
    local acc = 0
    for _, m in ipairs(COLOR_MODES) do
        acc = acc + m.weight
        if r <= acc then
            return m.name
        end
    end
    return COLOR_MODES[1].name
end

local function hsv(h, s, v)
    return Color3.fromHSV(h % 1, math.clamp(s, 0, 1), math.clamp(v, 0, 1))
end

-- Choices of the per-row palette dropdown (rule.paletteMode); Auto picks by weight.
RandomizerRules.PALETTE_MODES = { "Auto", "Analogous", "Complementary", "Monochrome", "Warm", "Cool", "WhiteToColor" }

-- An unknown mode (a typo, a stale saved setting) falls back to Auto, not to
-- WhiteToColor.
local PALETTE_MODE_SET = {}
for _, name in ipairs(RandomizerRules.PALETTE_MODES) do
    PALETTE_MODE_SET[name] = true
end

-- Colour of keypoint i (0-based) of n; Complementary and WhiteToColor alternate, the rest
-- jitter.
local PALETTE_SAMPLERS = {
    Analogous = function(baseHue, _i, _n)
        local drift = (math.random() - 0.5) * 0.32 -- ±0.16 around baseHue
        return hsv(baseHue + drift, 0.6 + math.random() * 0.25, 0.8 + math.random() * 0.15)
    end,
    Complementary = function(baseHue, i, _n)
        local h = ((i % 2) == 0) and baseHue or (baseHue + 0.5) % 1
        return hsv(h, 0.65 + math.random() * 0.2, 0.85 + math.random() * 0.1)
    end,
    Monochrome = function(baseHue, _i, _n)
        return hsv(baseHue, 0.5 + math.random() * 0.4, 0.4 + math.random() * 0.55)
    end,
    Warm = function(_baseHue, _i, _n)
        return hsv(math.random() * 0.2, 0.7 + math.random() * 0.2, 0.85 + math.random() * 0.1)
    end,
    Cool = function(_baseHue, _i, _n)
        return hsv(0.45 + math.random() * 0.25, 0.7 + math.random() * 0.2, 0.85 + math.random() * 0.1)
    end,
    WhiteToColor = function(baseHue, i, _n)
        if (i % 2) == 0 then
            return Color3.new(1, 1, 1)
        end
        return hsv(baseHue, 0.7 + math.random() * 0.2, 0.85 + math.random() * 0.1)
    end
}

-- 2 keypoints, or 3..6 when randomizeKeypoints is on; the palette mode applies either
-- way.
function RandomizerRules.rollColorSequence(modeOverride, randomizeKeypoints)
    if modeOverride and not PALETTE_MODE_SET[modeOverride] then
        modeOverride = nil
    end
    local mode = (modeOverride and modeOverride ~= "Auto" and modeOverride) or pickColorMode()
    local sampler = PALETTE_SAMPLERS[mode] or PALETTE_SAMPLERS.WhiteToColor
    local n = randomizeKeypoints and math.random(3, 6) or 2
    local times
    if n == 2 then
        times = { 0, 1 }
    else
        times = { 0 }
        for _ = 1, n - 2 do
            table.insert(times, math.random())
        end
        table.insert(times, 1)
        table.sort(times)
    end
    local baseHue = math.random()
    local kps = {}
    for i, t in ipairs(times) do
        table.insert(kps, ColorSequenceKeypoint.new(t, sampler(baseHue, i - 1, n)))
    end
    return ColorSequence.new(kps)
end

function RandomizerRules.rollVector(rule)
    local axes = rule.axes or 3
    local lo, hi = rule.min or -10, rule.max or 10
    local span = hi - lo
    if axes == 2 then
        return Vector2.new(lo + math.random() * span, lo + math.random() * span)
    end
    return Vector3.new(lo + math.random() * span, lo + math.random() * span, lo + math.random() * span)
end

-- Scale 0..1, offset 0..200 px.
function RandomizerRules.rollUDim2()
    return UDim2.new(math.random(), math.random(0, 200), math.random(), math.random(0, 200))
end

function RandomizerRules.rollBoolean()
    return math.random() < 0.5
end

-- profile: a list of Enum item names.
function RandomizerRules.rollEnum(profile)
    if not profile or #profile == 0 then
        return nil
    end
    return profile[math.random(1, #profile)]
end

function RandomizerRules.roll(rule)
    if not rule then
        return nil
    end
    if rule.coin then
        return RandomizerRules.rollBoolean()
    end
    if rule.colorSequence then
        return RandomizerRules.rollColorSequence(rule.paletteMode, rule.randomizeKeypoints)
    end
    if rule.numberSequence then
        return RandomizerRules.rollNumberSequence(rule)
    end
    if rule.numberRange then
        return RandomizerRules.rollNumberRange(rule)
    end
    if rule.vector then
        return RandomizerRules.rollVector(rule)
    end
    if rule.udim2 then
        return RandomizerRules.rollUDim2()
    end
    return RandomizerRules.rollScalar(rule)
end

return RandomizerRules
