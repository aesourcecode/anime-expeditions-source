--[[
    Qwinkle's Part-Icles runtime, by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script in this module: free in your own experiences,
    no redistribution, resale or repackaging; monetized experiences credit Qwinkle's Part-Icles.
]]

--[[
    TypeData  -  the property descriptors of the 3D types; the other types' tables merge in at the end.
    An entry: { type, default, attrName?, enumType?, nonNegative?, attribute?, optional? }
      attrName     the attribute's name where it differs (a native property of that name exists)
      enumType     the Enum for type "enum"
      nonNegative  a NumberSequence's keypoints kept at 0 or more
      attribute    directAccess types: stored as an attribute, not a property
      optional     absent until set, read as the default (not stamped by Transform, not missing to Migrate)
]]

local TypeData = {}

TypeData.PartProperties = {
    Brightness = { type = "NumberSequence", default = NumberSequence.new(1) },
    Color = { type = "ColorSequence", default = ColorSequence.new(Color3.new(1, 1, 1)) },
    SizeX = { type = "NumberSequence", default = NumberSequence.new(1) },
    SizeY = { type = "NumberSequence", default = NumberSequence.new(1) },
    SizeZ = { type = "NumberSequence", default = NumberSequence.new(1) },
    Transparency = { type = "NumberSequence", default = NumberSequence.new(0) },
    Speed = { type = "NumberSequence", default = NumberSequence.new(0) },
    -- Position offsets over life (studs, spawn frame), added to Speed x Direction.
    PosOffsetX = { type = "NumberSequence", default = NumberSequence.new(0) },
    PosOffsetY = { type = "NumberSequence", default = NumberSequence.new(0) },
    PosOffsetZ = { type = "NumberSequence", default = NumberSequence.new(0) },
    -- Wander: amplitude (studs) and noise frequency (Turbulence.luau).
    Turbulence = { type = "NumberSequence", default = NumberSequence.new(0) },
    TurbulenceFrequency = { type = "number", default = 1 },
    RotSpeedX = { type = "NumberSequence", default = NumberSequence.new(0) },
    RotSpeedY = { type = "NumberSequence", default = NumberSequence.new(0) },
    RotSpeedZ = { type = "NumberSequence", default = NumberSequence.new(0) },
    -- Scales the play's time: below 1 slows, 0 freezes, negative rewinds (a play starting
    -- below 0 starts at its end). Read at real time, so the graph always runs forward;
    -- death at 0 or the Lifetime comes only once the graph has run.
    Timescale = { type = "NumberSequence", default = NumberSequence.new(1) },

    Lifetime = { type = "NumberRange", default = NumberRange.new(1) },
    Rate = { type = "number", default = 10 },
    Drag = { type = "number", default = 0 },
    Acceleration = { type = "Vector3", default = Vector3.new(0, 0, 0) },
    SpreadAngle = { type = "Vector2", default = Vector2.new(0, 0) },
    RotX = { type = "NumberRange", default = NumberRange.new(0) },
    RotY = { type = "NumberRange", default = NumberRange.new(0) },
    RotZ = { type = "NumberRange", default = NumberRange.new(0) },
    PosX = { type = "NumberRange", default = NumberRange.new(0) },
    PosY = { type = "NumberRange", default = NumberRange.new(0) },
    PosZ = { type = "NumberRange", default = NumberRange.new(0) },
    PosMode = { type = "string", default = "Local" },
    RotMode = { type = "string", default = "OverLife" },
    RotOrder = { type = "string", default = "Global" },
    TotalKeyFrames = { type = "number", default = 100 },
    PartLife = { type = "number", default = 0, nonNegative = true },
    ShapePartial = { type = "number", default = 0 },
    VelocityVectored = { type = "boolean", default = false },
    DirMode = { type = "string", default = "RigidLocal" },
    -- The frame of PosOffsetX/Y/Z: Global (world), Local (the spawn frame), RigidLocal
    -- (the emitter's frame at spawn), Rotating (the particle's own axes as it turns).
    DisplacementMode = { type = "string", default = "Global" },
    InvertMotion = { type = "boolean", default = false },
    Enabled = { type = "boolean", default = false },

    -- Pull towards AccelTarget (an ObjectValue child) by AccelStrength over life;
    -- negative repels.
    AccelerationTowardsInstance = { type = "boolean", default = false },
    AccelStrength = { type = "NumberSequence", default = NumberSequence.new(0) },

    -- Axis links: SizeYLinkedTo = "SizeX" makes Y follow X's graph and seed. "" is
    -- unlinked.
    SizeXLinkedTo = { type = "string", default = "" },
    SizeYLinkedTo = { type = "string", default = "" },
    SizeZLinkedTo = { type = "string", default = "" },
    RotSpeedXLinkedTo = { type = "string", default = "" },
    RotSpeedYLinkedTo = { type = "string", default = "" },
    RotSpeedZLinkedTo = { type = "string", default = "" },
    PosOffsetXLinkedTo = { type = "string", default = "" },
    PosOffsetYLinkedTo = { type = "string", default = "" },
    PosOffsetZLinkedTo = { type = "string", default = "" },
    RotXLinkedTo = { type = "string", default = "" },
    RotYLinkedTo = { type = "string", default = "" },
    RotZLinkedTo = { type = "string", default = "" },
    PosXLinkedTo = { type = "string", default = "" },
    PosYLinkedTo = { type = "string", default = "" },
    PosZLinkedTo = { type = "string", default = "" },
    -- An even spread across [Min, Max] instead of random: by the burst's EmitIndex /
    -- EmitCount, or a rolling cycle for rate emits. A linked axis follows its primary's
    -- spread.
    RotXEven = { type = "boolean", default = false },
    RotYEven = { type = "boolean", default = false },
    RotZEven = { type = "boolean", default = false },
    PosXEven = { type = "boolean", default = false },
    PosYEven = { type = "boolean", default = false },
    PosZEven = { type = "boolean", default = false },
    -- A rate emit's cycle length for the even spread; the sign is the direction, 0 uses
    -- the Rate.
    PositionEvenCycle = { type = "NumberRange", default = NumberRange.new(0) },
    RotationEvenCycle = { type = "NumberRange", default = NumberRange.new(0) },

    -- Off: particles emit at the item's origin, with no shape.
    UseShape = { type = "boolean", default = false },
    -- Particles face outward from the shape (its lookAt rotation); off, they keep the
    -- emitter's.
    LookAtInitially = { type = "boolean", default = false },
    -- Enums are stored by Name.
    Shape = { type = "enum", enumType = "ParticleEmitterShape", default = Enum.ParticleEmitterShape.Box },
    ShapeInOut = {
        type = "enum",
        enumType = "ParticleEmitterShapeInOut",
        default = Enum.ParticleEmitterShapeInOut.Outward
    },
    EmissionDirection = { type = "enum", enumType = "NormalId", default = Enum.NormalId.Top },
    Orientation = { type = "string", default = "None" },
    ZOffset = { type = "number", default = 0 },

    FlipbookMode = { type = "enum", enumType = "ParticleFlipbookMode", default = Enum.ParticleFlipbookMode.OneShot },
    -- Decal layers (DecalLayers.luau): the part's graphs drive the mesh, each decal its
    -- own Layer* graphs.
    DecalLayers = { type = "boolean", default = false },
    FlipbookFramerate = { type = "NumberRange", default = NumberRange.new(30) },
    FlipbookStartRandom = { type = "boolean", default = false },
    FlipbookReverse = { type = "boolean", default = false },

    -- Mesh Frames (MeshFrames.luau): MeshParts named 1..N in a MeshFrames folder play as
    -- a flipbook.
    MeshFrameMode = {
        type = "enum",
        enumType = "ParticleFlipbookMode",
        default = Enum.ParticleFlipbookMode.OneShot
    },
    MeshFrameFramerate = { type = "NumberRange", default = NumberRange.new(24) },
    MeshFrameStartRandom = { type = "boolean", default = false },
    MeshFrameReverse = { type = "boolean", default = false },

    Pool = { type = "boolean", default = false }
}

TypeData.BeamProperties = {
    Brightness = { type = "NumberSequence", default = NumberSequence.new(1), attrName = "BeamBrightness" },
    Width0 = { type = "NumberSequence", default = NumberSequence.new(1) },
    Width1 = { type = "NumberSequence", default = NumberSequence.new(1) },
    CurveSize0 = { type = "NumberSequence", default = NumberSequence.new(0) },
    CurveSize1 = { type = "NumberSequence", default = NumberSequence.new(0) },
    LightEmission = { type = "NumberSequence", default = NumberSequence.new(0) },
    -- Beams are unlit (the RenderTemplate forces 0), against the native default of 1.
    LightInfluence = { type = "NumberSequence", default = NumberSequence.new(0), attrName = "BeamLightInfluence" },
    Segments = { type = "NumberSequence", default = NumberSequence.new(10) },
    TextureLength = { type = "NumberSequence", default = NumberSequence.new(1) },
    TextureSpeed = { type = "NumberSequence", default = NumberSequence.new(1) },
    Timescale = { type = "NumberSequence", default = NumberSequence.new(1), attrName = "BeamTimescale" },

    Lifetime = { type = "NumberRange", default = NumberRange.new(1), attrName = "BeamLifetime" },
    Rate = { type = "number", default = 10 },
    TotalKeyFrames = { type = "number", default = 100 },
    Enabled = { type = "boolean", default = false },
    FaceCamera = { type = "boolean", default = false },
    ZOffset = { type = "number", default = 0 },
    TextureMode = {
        type = "enum",
        enumType = "TextureMode",
        default = Enum.TextureMode.Stretch,
        attrName = "BeamTextureMode"
    },

    FlipbookMode = {
        type = "enum",
        enumType = "ParticleFlipbookMode",
        default = Enum.ParticleFlipbookMode.OneShot,
        attrName = "BeamFlipbookMode"
    },
    FlipbookFramerate = { type = "NumberRange", default = NumberRange.new(30), attrName = "BeamFlipbookFramerate" },
    FlipbookStartRandom = { type = "boolean", default = false, attrName = "BeamFlipbookStartRandom" },
    FlipbookReverse = { type = "boolean", default = false, attrName = "BeamFlipbookReverse" },

    Pool = { type = "boolean", default = false }
}

local ScreenData = require(script.Parent.TypeDataScreen)
TypeData.BlurProperties = ScreenData.BlurProperties
TypeData.BloomProperties = ScreenData.BloomProperties
TypeData.ColorCorrectionProperties = ScreenData.ColorCorrectionProperties
TypeData.AtmosphereProperties = ScreenData.AtmosphereProperties
TypeData.ImageLabelProperties = ScreenData.ImageLabelProperties

TypeData.PointLightProperties = {
    Range = { type = "NumberSequence", default = NumberSequence.new(8), attrName = "PLRange" },
    Brightness = { type = "NumberSequence", default = NumberSequence.new(1), attrName = "PLBrightness" },
    Color = { type = "ColorSequence", default = ColorSequence.new(Color3.new(1, 1, 1)), attrName = "PLColor" },
    -- Cone lights only (SpotLight, SurfaceLight).
    Angle = { type = "NumberSequence", default = NumberSequence.new(90), attrName = "PLAngle" },
    Face = { type = "enum", enumType = "NormalId", default = Enum.NormalId.Front, attrName = "PLFace" },
    Timescale = { type = "NumberSequence", default = NumberSequence.new(1), attrName = "PLTimescale" },

    Lifetime = { type = "NumberRange", default = NumberRange.new(1) },
    Rate = { type = "number", default = 10 },
    TotalKeyFrames = { type = "number", default = 100 },
    PartLife = { type = "number", default = 0, nonNegative = true },
    Enabled = { type = "boolean", default = false },
    Shadows = { type = "boolean", default = false },

    Pool = { type = "boolean", default = false }
}

-- Not spatial. The copy goes under the source; Adornee from its Adornee ObjectValue, else
-- the source's parent.
TypeData.HighlightProperties = {
    FillColor = { type = "ColorSequence", default = ColorSequence.new(Color3.new(1, 1, 1)), attrName = "HLFillColor" },
    FillTransparency = { type = "NumberSequence", default = NumberSequence.new(0), attrName = "HLFillTransparency" },
    OutlineColor = {
        type = "ColorSequence",
        default = ColorSequence.new(Color3.new(1, 1, 1)),
        attrName = "HLOutlineColor"
    },
    OutlineTransparency = {
        type = "NumberSequence",
        default = NumberSequence.new(0),
        attrName = "HLOutlineTransparency"
    },
    Timescale = { type = "NumberSequence", default = NumberSequence.new(1), attrName = "HLTimescale" },

    Lifetime = { type = "NumberRange", default = NumberRange.new(1) },
    Rate = { type = "number", default = 10 },
    TotalKeyFrames = { type = "number", default = 100 },
    PartLife = { type = "number", default = 0, nonNegative = true },
    DepthMode = {
        type = "enum",
        enumType = "HighlightDepthMode",
        default = Enum.HighlightDepthMode.AlwaysOnTop,
        attrName = "HLDepthMode"
    },
    Enabled = { type = "boolean", default = false },

    Pool = { type = "boolean", default = false }
}

-- A Trail transformed as an emitter (it has a PartIcleProperties): the whole particle
-- pipeline.
TypeData.TrailEmitterProperties = {
    -- Lifetime: how long each Trail copy lives; TrailLife: its native Lifetime, how long
    -- its tail fades.
    Lifetime = { type = "NumberRange", default = NumberRange.new(2) },
    TrailLife = { type = "NumberRange", default = NumberRange.new(2), attrName = "TEmitTrailLife" },
    Rate = { type = "number", default = 10 },
    TotalKeyFrames = { type = "number", default = 100 },
    PartLife = { type = "number", default = 0, nonNegative = true },
    Timescale = { type = "NumberSequence", default = NumberSequence.new(1), attrName = "TEmitTimescale" },

    -- Per particle, written to the copy each frame.
    Brightness = { type = "NumberSequence", default = NumberSequence.new(1), attrName = "TEmitBrightness" },
    LightEmission = { type = "NumberSequence", default = NumberSequence.new(0), attrName = "TEmitLightEmission" },
    LightInfluence = { type = "NumberSequence", default = NumberSequence.new(1), attrName = "TEmitLightInfluence" },
    TextureLength = {
        type = "NumberSequence",
        default = NumberSequence.new(1),
        attrName = "TEmitTextureLength",
        nonNegative = true
    },
    MinLength = {
        type = "NumberSequence",
        default = NumberSequence.new(0.1),
        attrName = "TEmitMinLength",
        nonNegative = true
    },
    MaxLength = {
        type = "NumberSequence",
        default = NumberSequence.new(0),
        attrName = "TEmitMaxLength",
        nonNegative = true
    },

    -- Texture, TextureMode and FaceCamera are native properties of the RenderTemplate.
    Enabled = { type = "boolean", default = false },

    -- Flipbook: cycles the Texture through TrailFlipbooks / Decals over life.
    TrailFlipbookMode = {
        type = "enum",
        enumType = "ParticleFlipbookMode",
        default = Enum.ParticleFlipbookMode.OneShot,
        attrName = "TEmitFlipbookMode"
    },
    TrailFlipbookFramerate = {
        type = "NumberRange",
        default = NumberRange.new(30),
        attrName = "TEmitFlipbookFramerate"
    },
    TrailFlipbookStartRandom = { type = "boolean", default = false, attrName = "TEmitFlipbookStartRandom" },
    TrailFlipbookReverse = { type = "boolean", default = false, attrName = "TEmitFlipbookReverse" },

    Pool = { type = "boolean", default = false }
}

-- A plain Beam (no PartIcleProperties): its native properties, read and written directly.
TypeData.BeamNativeProperties = {
    Transparency = { type = "NumberSequence", default = NumberSequence.new(0) },
    Color = { type = "ColorSequence", default = ColorSequence.new(Color3.new(1, 1, 1)) },

    Brightness = { type = "number", default = 1 },
    Width0 = { type = "number", default = 1 },
    Width1 = { type = "number", default = 1 },
    CurveSize0 = { type = "number", default = 0 },
    CurveSize1 = { type = "number", default = 0 },
    LightEmission = { type = "number", default = 0 },
    LightInfluence = { type = "number", default = 0 },
    Segments = { type = "number", default = 10, nonNegative = true },
    TextureLength = { type = "number", default = 1 },
    TextureSpeed = { type = "number", default = 1 },
    ZOffset = { type = "number", default = 0 },

    Texture = { type = "string", default = "" },
    TextureMode = { type = "enum", enumType = "TextureMode", default = Enum.TextureMode.Stretch },
    FaceCamera = { type = "boolean", default = false },
    Enabled = { type = "boolean", default = true }
}

TypeData.TrailProperties = {
    Transparency = { type = "NumberSequence", default = NumberSequence.new(0.5) },
    WidthScale = { type = "NumberSequence", default = NumberSequence.new(1) },
    Color = { type = "ColorSequence", default = ColorSequence.new(Color3.new(1, 1, 1)) },

    Brightness = { type = "number", default = 1 },
    LightEmission = { type = "number", default = 0 },
    LightInfluence = { type = "number", default = 1 },
    TextureLength = { type = "number", default = 1 },
    Lifetime = { type = "number", default = 2 },
    MinLength = { type = "number", default = 0.1 },
    MaxLength = { type = "number", default = 0 },

    -- An attribute; may be a "min,max" range.
    Duration = { type = "string", default = "2", attribute = true, attrName = "EmitDuration" },

    Enabled = { type = "boolean", default = true },
    FaceCamera = { type = "boolean", default = false },

    TextureMode = { type = "enum", enumType = "TextureMode", default = Enum.TextureMode.Stretch }
}

TypeData.AttachmentProperties = {
    Speed = { type = "NumberSequence", default = NumberSequence.new(0) },
    -- Position offsets over life, as on a Part.
    PosOffsetX = { type = "NumberSequence", default = NumberSequence.new(0) },
    PosOffsetY = { type = "NumberSequence", default = NumberSequence.new(0) },
    PosOffsetZ = { type = "NumberSequence", default = NumberSequence.new(0) },
    -- Wander: amplitude (studs) and noise frequency (Turbulence.luau).
    Turbulence = { type = "NumberSequence", default = NumberSequence.new(0) },
    TurbulenceFrequency = { type = "number", default = 1 },
    RotSpeedX = { type = "NumberSequence", default = NumberSequence.new(0) },
    RotSpeedY = { type = "NumberSequence", default = NumberSequence.new(0) },
    RotSpeedZ = { type = "NumberSequence", default = NumberSequence.new(0) },
    -- Scales the play's time, as on a Part.
    Timescale = { type = "NumberSequence", default = NumberSequence.new(1) },

    Lifetime = { type = "NumberRange", default = NumberRange.new(1) },
    Rate = { type = "number", default = 10 },
    Drag = { type = "number", default = 0 },
    Acceleration = { type = "Vector3", default = Vector3.new(0, 0, 0) },
    SpreadAngle = { type = "Vector2", default = Vector2.new(0, 0) },
    RotX = { type = "NumberRange", default = NumberRange.new(0) },
    RotY = { type = "NumberRange", default = NumberRange.new(0) },
    RotZ = { type = "NumberRange", default = NumberRange.new(0) },
    PosX = { type = "NumberRange", default = NumberRange.new(0) },
    PosY = { type = "NumberRange", default = NumberRange.new(0) },
    PosZ = { type = "NumberRange", default = NumberRange.new(0) },
    PosMode = { type = "string", default = "Local" },
    RotMode = { type = "string", default = "OverLife" },
    RotOrder = { type = "string", default = "Global" },
    TotalKeyFrames = { type = "number", default = 100 },
    PartLife = { type = "number", default = 0, nonNegative = true },
    VelocityVectored = { type = "boolean", default = false },
    DirMode = { type = "string", default = "RigidLocal" },
    DisplacementMode = { type = "string", default = "Global" },
    InvertMotion = { type = "boolean", default = false },
    Enabled = { type = "boolean", default = false },

    EmissionDirection = { type = "enum", enumType = "NormalId", default = Enum.NormalId.Top },
    Orientation = { type = "string", default = "None" },
    ZOffset = { type = "number", default = 0 },

    -- Axis links, as on a Part (no Size rows here).
    RotSpeedXLinkedTo = { type = "string", default = "" },
    RotSpeedYLinkedTo = { type = "string", default = "" },
    RotSpeedZLinkedTo = { type = "string", default = "" },
    PosOffsetXLinkedTo = { type = "string", default = "" },
    PosOffsetYLinkedTo = { type = "string", default = "" },
    PosOffsetZLinkedTo = { type = "string", default = "" },
    RotXLinkedTo = { type = "string", default = "" },
    RotYLinkedTo = { type = "string", default = "" },
    RotZLinkedTo = { type = "string", default = "" },
    PosXLinkedTo = { type = "string", default = "" },
    PosYLinkedTo = { type = "string", default = "" },
    PosZLinkedTo = { type = "string", default = "" },
    -- An even spread, as on a Part.
    RotXEven = { type = "boolean", default = false },
    RotYEven = { type = "boolean", default = false },
    RotZEven = { type = "boolean", default = false },
    PosXEven = { type = "boolean", default = false },
    PosYEven = { type = "boolean", default = false },
    PosZEven = { type = "boolean", default = false },
    -- A rate emit's cycle length for the even spread, as on a Part.
    PositionEvenCycle = { type = "NumberRange", default = NumberRange.new(0) },
    RotationEvenCycle = { type = "NumberRange", default = NumberRange.new(0) },

    Pool = { type = "boolean", default = false }
}

TypeData.Types = {
    Part = {
        -- The BaseParts of the types below are theirs; excluded so the checks never
        -- overlap.
        classCheck = function(item)
            return item:IsA("BasePart")
                and not item:GetAttribute("IsLightning")
                and not item:GetAttribute("IsCameraShake")
                and not item:GetAttribute("IsRocks")
                and not item:GetAttribute("IsRope")
                and not item:GetAttribute("IsDistortion")
                and not item:GetAttribute("IsContainer")
                and not item:GetAttribute("IsForce")
                and not item:GetAttribute("IsReactor")
                and not item:GetAttribute("IsMatte")
        end,
        pDataType = "Part",
        uiSection = "Meshes",
        properties = TypeData.PartProperties,

        resize = {
            scaleGraphs = {
                "SizeX",
                "SizeY",
                "SizeZ",
                "Speed",
                "AccelStrength",
                "PosOffsetX",
                "PosOffsetY",
                "PosOffsetZ",
                "Turbulence"
            },
            scaleVectors = { "Acceleration" },
            scaleRanges = { "PosX", "PosY", "PosZ" }
        },
        retime = {
            multiplyNumbers = { "Rate", "Drag", "TurbulenceFrequency" },
            divideRanges = { "Lifetime" },
            multiplyRanges = { "FlipbookFramerate", "MeshFrameFramerate" },
            multiplyGraphs = { "Speed" },
            rotSpeedGraphs = { "RotSpeedX", "RotSpeedY", "RotSpeedZ" },
            squareVectors = { "Acceleration" },
            squareGraphs = { "AccelStrength" }
        },
        clipboard = {
            {
                name = "Emission",
                props = { "Rate", "Lifetime", "PartLife", "Timescale", "EmitCount", "EmitDelay", "EmitDuration" }
            },
            {
                name = "Spawn",
                props = {
                    "Orientation",
                    "PosMode",
                    "PosX",
                    "PosY",
                    "PosZ",
                    "PosXEven",
                    "PosYEven",
                    "PosZEven",
                    "PositionEvenCycle",
                    "RotOrder",
                    "RotX",
                    "RotY",
                    "RotZ",
                    "RotXEven",
                    "RotYEven",
                    "RotZEven",
                    "RotationEvenCycle",
                    "UseShape",
                    "Shape",
                    "ShapeInOut",
                    "ShapePartial",
                    "LookAtInitially"
                }
            },
            {
                name = "Motion",
                props = {
                    "EmissionDirection",
                    "SpreadAngle",
                    "DirMode",
                    "Speed",
                    "Acceleration",
                    "Drag",
                    "InvertMotion",
                    "DisplacementMode",
                    "PosOffsetX",
                    "PosOffsetY",
                    "PosOffsetZ",
                    "Turbulence",
                    "TurbulenceFrequency",
                    "RotMode",
                    "RotSpeedX",
                    "RotSpeedY",
                    "RotSpeedZ",
                    "AccelerationTowardsInstance",
                    "AccelStrength"
                }
            },
            {
                name = "Appearance",
                props = { "Material", "Color", "Brightness", "Transparency", "SizeX", "SizeY", "SizeZ", "ZOffset" }
            },
            -- Filled per decal layer by the Clipboard and Shifter (Modules/ClipSlots).
            { name = "Decals", props = {} },
            {
                name = "Flipbook",
                props = { "FlipbookMode", "FlipbookFramerate", "FlipbookStartRandom", "FlipbookReverse" }
            },
            {
                name = "Mesh Frames",
                props = { "MeshFrameMode", "MeshFrameFramerate", "MeshFrameStartRandom", "MeshFrameReverse" }
            },
            { name = "Advanced", props = { "TotalKeyFrames", "Pool" } },
            -- One row per event; EventsSchema.VALID_PER_TYPE hides the ones a selection
            -- does not take.
            { name = "Events", props = { "OnEmit", "OnDeath", "OnDestruction", "OnHit" } }
        }
    },

    -- A Beam transformed as an emitter (it has a PartIcleProperties).
    Beam = {
        classCheck = function(item)
            return item:IsA("Beam") and item:FindFirstChild("PartIcleProperties") ~= nil
        end,
        pDataType = "Beam",
        uiSection = "Beams",
        properties = TypeData.BeamProperties,

        resize = {
            scaleGraphs = { "Width0", "Width1", "CurveSize0", "CurveSize1", "Segments" }
        },
        retime = {
            multiplyNumbers = { "Rate" },
            divideRanges = { "Lifetime" },
            multiplyRanges = { "FlipbookFramerate" },
            multiplyGraphs = { "TextureSpeed" }
        },
        clipboard = {
            {
                name = "Emission",
                props = { "Rate", "Lifetime", "Timescale", "EmitCount", "EmitDelay", "EmitDuration" }
            },
            { name = "Shape", props = { "Width0", "Width1", "CurveSize0", "CurveSize1", "Segments", "FaceCamera" } },
            { name = "Appearance", props = { "Brightness", "LightEmission", "LightInfluence", "ZOffset" } },
            { name = "Texture", props = { "TextureLength", "TextureSpeed", "TextureMode" } },
            {
                name = "Flipbook",
                props = { "FlipbookMode", "FlipbookFramerate", "FlipbookStartRandom", "FlipbookReverse" }
            },
            { name = "Advanced", props = { "TotalKeyFrames", "Pool" } },
            -- Every Blender state at once; each state's rows come from Modules/ClipSlots.
            { name = "Blender", props = { "Blender" } },
            { name = "Events", props = { "OnEmit", "OnDeath", "OnDestruction" } }
        }
    },

    PointLight = {
        classCheck = function(item)
            return item:IsA("Light")
        end,
        pDataType = "PointLight",
        uiSection = "Lights",
        properties = TypeData.PointLightProperties,

        resize = {
            scaleGraphs = { "Range" }
        },
        retime = {
            multiplyNumbers = { "Rate" },
            divideRanges = { "Lifetime" }
        },
        clipboard = {
            {
                name = "Emission",
                props = { "Rate", "Lifetime", "PartLife", "Timescale", "EmitCount", "EmitDelay", "EmitDuration" }
            },
            { name = "Light", props = { "Range", "Brightness", "Color", "Angle", "Face", "Shadows" } },
            { name = "Advanced", props = { "TotalKeyFrames", "Pool" } },
            { name = "Events", props = { "OnEmit", "OnDeath", "OnDestruction" } }
        }
    },

    Highlight = {
        classCheck = function(item)
            return item:IsA("Highlight")
        end,
        pDataType = "Highlight",
        uiSection = "Highlights",
        properties = TypeData.HighlightProperties,

        retime = {
            multiplyNumbers = { "Rate" },
            divideRanges = { "Lifetime" }
        },
        clipboard = {
            {
                name = "Emission",
                props = { "Rate", "Lifetime", "PartLife", "Timescale", "EmitCount", "EmitDelay", "EmitDuration" }
            },
            {
                name = "Appearance",
                props = { "FillColor", "FillTransparency", "OutlineColor", "OutlineTransparency", "DepthMode" }
            },
            { name = "Advanced", props = { "TotalKeyFrames", "Pool" } },
            { name = "Events", props = { "OnEmit", "OnDeath", "OnDestruction" } }
        }
    },

    -- A Trail with a PartIcleProperties; a plain one is Trail.
    TrailEmitter = {
        classCheck = function(item)
            return item:IsA("Trail") and item:FindFirstChild("PartIcleProperties") ~= nil
        end,
        pDataType = "TrailEmitter",
        uiSection = "TrailEmitters",
        properties = TypeData.TrailEmitterProperties,

        resize = {
            scaleGraphs = { "MinLength", "MaxLength" }
        },
        retime = {
            multiplyNumbers = { "Rate" },
            divideRanges = { "Lifetime", "TrailLife" },
            multiplyRanges = { "TrailFlipbookFramerate" }
        },
        clipboard = {
            {
                name = "Emission",
                props = { "Rate", "Lifetime", "PartLife", "Timescale", "EmitCount", "EmitDelay", "EmitDuration" }
            },
            { name = "Shape", props = { "MinLength", "MaxLength", "FaceCamera" } },
            { name = "Appearance", props = { "Brightness", "LightEmission", "LightInfluence" } },
            { name = "Texture", props = { "Texture", "TextureLength", "TextureMode" } },
            { name = "Advanced", props = { "TotalKeyFrames", "Pool" } },
            -- Every Blender state at once; each state's rows come from Modules/ClipSlots.
            { name = "Blender", props = { "Blender" } },
            { name = "Events", props = { "OnEmit", "OnDeath", "OnDestruction" } }
        }
    },

    -- A plain Beam; with a PartIcleProperties it is Beam.
    BeamNative = {
        classCheck = function(item)
            return item:IsA("Beam") and item:FindFirstChild("PartIcleProperties") == nil
        end,
        pDataType = "BeamNative",
        uiSection = "BeamNatives",
        directAccess = true,
        properties = TypeData.BeamNativeProperties,

        resize = {
            scaleNumbers = { "Width0", "Width1", "CurveSize0", "CurveSize1" }
        },
        retime = {
            multiplyNumbers = { "TextureSpeed" }
        },

        clipboard = {
            { name = "Shape", props = { "Width0", "Width1", "CurveSize0", "CurveSize1", "Segments", "FaceCamera" } },
            {
                name = "Appearance",
                props = { "Color", "Brightness", "Transparency", "LightEmission", "LightInfluence", "ZOffset" }
            },
            { name = "Texture", props = { "Texture", "TextureLength", "TextureSpeed", "TextureMode" } }
        }
    },

    Trail = {
        classCheck = function(item)
            return item:IsA("Trail") and item:FindFirstChild("PartIcleProperties") == nil
        end,
        pDataType = "Trail",
        uiSection = "Trails",
        directAccess = true,
        properties = TypeData.TrailProperties,

        resize = {
            scaleGraphs = { "WidthScale" }
        },
        retime = {
            divideNumbers = { "Lifetime" }
        },
        clipboard = {
            -- Trail's key is Duration (attribute EmitDuration), so the Randomizer shows
            -- its row.
            { name = "Emission", props = { "Lifetime", "Duration" } },
            { name = "Shape", props = { "MinLength", "MaxLength", "FaceCamera" } },
            {
                name = "Appearance",
                props = { "Color", "Brightness", "Transparency", "WidthScale", "LightEmission", "LightInfluence" }
            },
            { name = "Texture", props = { "TextureLength", "TextureMode" } }
        }
    },

    Attachment = {
        -- An IsContainer or IsForce Attachment belongs to that type.
        classCheck = function(item)
            return item:IsA("Attachment") and not item:GetAttribute("IsContainer") and not item:GetAttribute("IsForce")
        end,
        pDataType = "Attachment",
        uiSection = "Attachments",
        properties = TypeData.AttachmentProperties,

        resize = {
            scaleGraphs = { "Speed", "PosOffsetX", "PosOffsetY", "PosOffsetZ", "Turbulence" },
            scaleVectors = { "Acceleration" },
            scaleRanges = { "PosX", "PosY", "PosZ" }
        },
        retime = {
            multiplyNumbers = { "Rate", "Drag", "TurbulenceFrequency" },
            divideRanges = { "Lifetime" },
            multiplyGraphs = { "Speed" },
            rotSpeedGraphs = { "RotSpeedX", "RotSpeedY", "RotSpeedZ" },
            squareVectors = { "Acceleration" }
        },
        clipboard = {
            {
                name = "Emission",
                props = { "Rate", "Lifetime", "PartLife", "Timescale", "EmitCount", "EmitDelay", "EmitDuration" }
            },
            {
                name = "Spawn",
                props = {
                    "Orientation",
                    "PosMode",
                    "PosX",
                    "PosY",
                    "PosZ",
                    "PosXEven",
                    "PosYEven",
                    "PosZEven",
                    "PositionEvenCycle",
                    "RotOrder",
                    "RotX",
                    "RotY",
                    "RotZ",
                    "RotXEven",
                    "RotYEven",
                    "RotZEven",
                    "RotationEvenCycle",
                    "ZOffset"
                }
            },
            {
                name = "Motion",
                props = {
                    "EmissionDirection",
                    "SpreadAngle",
                    "DirMode",
                    "Speed",
                    "Acceleration",
                    "Drag",
                    "InvertMotion",
                    "DisplacementMode",
                    "PosOffsetX",
                    "PosOffsetY",
                    "PosOffsetZ",
                    "Turbulence",
                    "TurbulenceFrequency",
                    "RotMode",
                    "RotSpeedX",
                    "RotSpeedY",
                    "RotSpeedZ"
                }
            },
            { name = "Advanced", props = { "TotalKeyFrames", "Pool" } },
            { name = "Events", props = { "OnEmit", "OnDeath", "OnDestruction", "OnHit" } }
        }
    }
}

-- The other types merge in.
for name, entry in pairs(ScreenData.Types) do
    TypeData.Types[name] = entry
end

local LightningData = require(script.Parent.TypeDataLightning)
TypeData.LightningProperties = LightningData.LightningProperties
for name, entry in pairs(LightningData.Types) do
    TypeData.Types[name] = entry
end

local ModelData = require(script.Parent.TypeDataModel)
TypeData.ModelProperties = ModelData.ModelProperties
for name, entry in pairs(ModelData.Types) do
    TypeData.Types[name] = entry
end

local CameraShakeData = require(script.Parent.TypeDataCameraShake)
TypeData.CameraShakeProperties = CameraShakeData.CameraShakeProperties
for name, entry in pairs(CameraShakeData.Types) do
    TypeData.Types[name] = entry
end

local SoundData = require(script.Parent.TypeDataSound)
TypeData.SoundProperties = SoundData.SoundProperties
for name, entry in pairs(SoundData.Types) do
    TypeData.Types[name] = entry
end

local RocksData = require(script.Parent.TypeDataRocks)
TypeData.RocksProperties = RocksData.RocksProperties
for name, entry in pairs(RocksData.Types) do
    TypeData.Types[name] = entry
end

local RopeData = require(script.Parent.TypeDataRope)
TypeData.RopeProperties = RopeData.RopeProperties
for name, entry in pairs(RopeData.Types) do
    TypeData.Types[name] = entry
end

local DistortionData = require(script.Parent.TypeDataDistortion)
TypeData.DistortionProperties = DistortionData.DistortionProperties
for name, entry in pairs(DistortionData.Types) do
    TypeData.Types[name] = entry
end

local ContainerData = require(script.Parent.TypeDataContainer)
TypeData.ContainerProperties = ContainerData.ContainerProperties
TypeData.ContainerModes = ContainerData.MODES
TypeData.ContainerDriveGraphs = ContainerData.DRIVE_GRAPHS
TypeData.ContainerColorModes = ContainerData.COLOR_MODES
TypeData.ContainerApplyKinds = ContainerData.APPLY_KINDS
TypeData.ContainerSkipRows = ContainerData.SKIP_ROWS
for name, entry in pairs(ContainerData.Types) do
    TypeData.Types[name] = entry
end

local MatteData = require(script.Parent.TypeDataMatte)
TypeData.MatteProperties = MatteData.MatteProperties
for name, entry in pairs(MatteData.Types) do
    TypeData.Types[name] = entry
end

local ForceData = require(script.Parent.TypeDataForce)
for _, key in ipairs(ForceData.FROM_PART) do
    ForceData.ForceProperties[key] = TypeData.PartProperties[key]
end
TypeData.ForceProperties = ForceData.ForceProperties
TypeData.ForceShapes = ForceData.SHAPES
TypeData.ForceKinds = ForceData.KINDS
for name, entry in pairs(ForceData.Types) do
    TypeData.Types[name] = entry
end

local ReactorData = require(script.Parent.TypeDataReactor)
TypeData.ReactorProperties = ReactorData.ReactorProperties
TypeData.ReactorAfter = ReactorData.AFTER
for name, entry in pairs(ReactorData.Types) do
    TypeData.Types[name] = entry
end
-- A mesh part-icle that becomes a Reactor keeps the Reactor's settings on its own config.
ReactorData.giveTo(TypeData.Types.Part)

return TypeData
