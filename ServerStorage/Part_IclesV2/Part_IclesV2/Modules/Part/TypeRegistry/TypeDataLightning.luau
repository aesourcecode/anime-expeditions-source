--[[
    Qwinkle's Part-Icles runtime, by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script in this module: free in your own experiences,
    no redistribution, resale or repackaging; monetized experiences credit Qwinkle's Part-Icles.
]]

-- TypeDataLightning: property table + Types entry for Lightning (procedural part-based
-- bolts). Same schema as TypeData (see its header). Lightning is a BasePart told apart
-- from Part by the IsLightning item attribute; Part's classCheck excludes it so the
-- predicates stay disjoint.

local Lightning = {}

Lightning.LightningProperties = {
    Color = { type = "ColorSequence", default = ColorSequence.new(Color3.new(1, 1, 1)) },
    -- Spatial gradient along the bolt arc (source to tip); multiplies the Color graph.
    -- Forks inherit the colour at their branch position.
    Gradient = { type = "ColorSequence", default = ColorSequence.new(Color3.new(1, 1, 1)) },
    Brightness = { type = "NumberSequence", default = NumberSequence.new(1) },
    Transparency = { type = "NumberSequence", default = NumberSequence.new(0) },
    -- Segment cross-section in studs (writeVisuals floors the width at 0.05).
    Thickness = { type = "NumberSequence", default = NumberSequence.new(0.15) },
    -- Width along the arc (0 source, 1 tip) multiplying Thickness; forks continue their
    -- parent's profile.
    ThicknessProfile = { type = "NumberSequence", default = NumberSequence.new(1) },
    Timescale = { type = "NumberSequence", default = NumberSequence.new(1) },
    -- Impact disk at the strike point (Lightning/ImpactDisk), shown only while the strike
    -- ray hits. "Follow" scales it with the bolt; "Manual" uses the DiskSize /
    -- DiskTransparency / DiskBrightness graphs.
    DiskEnabled = { type = "boolean", default = false },
    DiskMode = { type = "string", default = "Follow" },
    DiskSize = { type = "NumberSequence", default = NumberSequence.new(2) },
    DiskTransparency = { type = "NumberSequence", default = NumberSequence.new(0) },
    DiskBrightness = { type = "NumberSequence", default = NumberSequence.new(1) },
    DiskTexture = { type = "string", default = "" },
    DiskOffset = { type = "number", default = 0.05 },

    Rate = { type = "number", default = 10 },
    Lifetime = { type = "NumberRange", default = NumberRange.new(1) },
    Enabled = { type = "boolean", default = false },
    -- "Directional" shoots along EmissionDirection +- SpreadAngle for Length studs;
    -- "Point" arcs to the Target ObjectValue; "Seek" snaps to a random surface within
    -- SeekRadius and fires OnHit per strike.
    TargetMode = { type = "string", default = "Directional" },
    SeekRadius = { type = "NumberRange", default = NumberRange.new(30), nonNegative = true },
    -- true re-scans every jitter roll.
    SeekRetarget = { type = "boolean", default = false },
    -- 0 random among found surfaces; 1 strongly prefers the nearest.
    SeekBias = { type = "number", default = 0, nonNegative = true },
    -- Strike point glides toward each new target at this speed (studs/s); 0 snaps.
    RetargetSpeed = { type = "number", default = 0, nonNegative = true },
    Length = { type = "NumberRange", default = NumberRange.new(20) },
    -- Tip extension speed in studs/s, rolled per bolt; 0 shows the full bolt. Negative
    -- reveals from the far end.
    GrowthSpeed = { type = "NumberRange", default = NumberRange.new(0) },
    SpreadAngle = { type = "Vector2", default = Vector2.new(0, 0) },
    EmissionDirection = { type = "enum", enumType = "NormalId", default = Enum.NormalId.Top },

    -- Bolt shape: NumberRanges, each bolt rolls its own value. SegmentCount is clamped to
    -- 2..64 total parts (the rig is sized for the Max).
    SegmentCount = { type = "NumberRange", default = NumberRange.new(12) },
    -- Lateral midpoint displacement as a fraction of bolt length. Negative mirrors the
    -- Scroll wave.
    Amplitude = { type = "NumberRange", default = NumberRange.new(0.15) },
    -- Amplitude multiplier per subdivision level (0..1).
    AmplitudeDecay = { type = "NumberRange", default = NumberRange.new(0.5), nonNegative = true },
    -- Shape re-roll frequency in Hz; 0 freezes the shape after spawn.
    JitterRate = { type = "NumberRange", default = NumberRange.new(15), nonNegative = true },
    ForkChance = { type = "NumberRange", default = NumberRange.new(0), nonNegative = true },
    ForkDepth = { type = "NumberRange", default = NumberRange.new(0), nonNegative = true },
    -- Fork length, amplitude and thickness scale by this per fork generation.
    ForkLengthScale = { type = "NumberRange", default = NumberRange.new(0.4), nonNegative = true },
    -- Droop of the base path as a fraction of bolt length; negative arches upward.
    -- Direction follows DisplacementMode (Global = world down, Local / RigidLocal =
    -- origin-frame down).
    Sag = { type = "NumberRange", default = NumberRange.new(0) },
    -- Sag profile: 1 parabola (higher = pointier), 0.5 circular arc, 0 square trough,
    -- between blends.
    SagShape = { type = "NumberRange", default = NumberRange.new(1), nonNegative = true },
    -- Jitter re-rolls only; Scroll is a traveling Perlin wave (JitterRate re-rolls forks
    -- only); JitterScroll is a zigzag base plus the wave.
    ShapeMode = { type = "string", default = "Jitter" },
    -- Wave cycles passing a point per second; negative reverses.
    ScrollSpeed = { type = "NumberRange", default = NumberRange.new(1) },
    -- Perlin undulations along the bolt.
    Waves = { type = "NumberRange", default = NumberRange.new(3), nonNegative = true },

    -- Spawn Shape (shared keys): the bolt start scatters within the volume; Directional
    -- fires along the shape's outward normal (ShapeInOut flips inward). A ShapePart
    -- ObjectValue overrides the volume.
    UseShape = { type = "boolean", default = false },
    Shape = { type = "enum", enumType = "ParticleEmitterShape", default = Enum.ParticleEmitterShape.Box },
    ShapeInOut = {
        type = "enum",
        enumType = "ParticleEmitterShapeInOut",
        default = Enum.ParticleEmitterShapeInOut.Outward
    },
    ShapePartial = { type = "number", default = 0 },
    -- "Emitter" keeps the authored Direction +- Spread (the shape scatters starts only);
    -- "Radial" fires along the shape's outward normal.
    ShapeDirection = { type = "string", default = "Emitter" },

    -- Spawn offsets and rotation (shared keys). Pos offsets the bolt origin in the origin
    -- frame (PosMode Global = world axes); Rot rotates the Directional launch frame
    -- (RotOrder composes axes).
    PosX = { type = "NumberRange", default = NumberRange.new(0) },
    PosY = { type = "NumberRange", default = NumberRange.new(0) },
    PosZ = { type = "NumberRange", default = NumberRange.new(0) },
    PosXEven = { type = "boolean", default = false },
    PosYEven = { type = "boolean", default = false },
    PosZEven = { type = "boolean", default = false },
    PositionEvenCycle = { type = "NumberRange", default = NumberRange.new(0) },
    PosMode = { type = "string", default = "Local" },
    RotX = { type = "NumberRange", default = NumberRange.new(0) },
    RotY = { type = "NumberRange", default = NumberRange.new(0) },
    RotZ = { type = "NumberRange", default = NumberRange.new(0) },
    RotXEven = { type = "boolean", default = false },
    RotYEven = { type = "boolean", default = false },
    RotZEven = { type = "boolean", default = false },
    RotationEvenCycle = { type = "NumberRange", default = NumberRange.new(0) },
    RotOrder = { type = "string", default = "Global" },
    -- RigidLocal: direction ignores per-bolt RotXYZ (rings keep their facing); Local:
    -- direction rotates with RotXYZ; Global: world-axis direction.
    DirMode = { type = "string", default = "RigidLocal" },
    -- Speed moves the origin along the launch direction; PosOffset graphs displace it
    -- over life in the DisplacementMode frame.
    Speed = { type = "NumberSequence", default = NumberSequence.new(0) },
    Acceleration = { type = "Vector3", default = Vector3.new(0, 0, 0) },
    Drag = { type = "number", default = 0 },
    PosOffsetX = { type = "NumberSequence", default = NumberSequence.new(0) },
    PosOffsetY = { type = "NumberSequence", default = NumberSequence.new(0) },
    PosOffsetZ = { type = "NumberSequence", default = NumberSequence.new(0) },
    DisplacementMode = { type = "string", default = "Global" },
    -- Perlin wander on the bolt origin (Turbulence.luau).
    Turbulence = { type = "NumberSequence", default = NumberSequence.new(0) },
    TurbulenceFrequency = { type = "number", default = 1 },

    -- Axis-link metadata (QOL snapshot and Randomizer read these).
    PosXLinkedTo = { type = "string", default = "" },
    PosYLinkedTo = { type = "string", default = "" },
    PosZLinkedTo = { type = "string", default = "" },
    RotXLinkedTo = { type = "string", default = "" },
    RotYLinkedTo = { type = "string", default = "" },
    RotZLinkedTo = { type = "string", default = "" },
    PosOffsetXLinkedTo = { type = "string", default = "" },
    PosOffsetYLinkedTo = { type = "string", default = "" },
    PosOffsetZLinkedTo = { type = "string", default = "" },

    TotalKeyFrames = { type = "number", default = 100 },
    PartLife = { type = "number", default = 0, nonNegative = true },
    Pool = { type = "boolean", default = false }
}

Lightning.Types = {
    Lightning = {
        classCheck = function(item)
            return item:IsA("BasePart")
                and item:GetAttribute("IsLightning") == true
                and item:FindFirstChild("PartIcleProperties") ~= nil
        end,
        pDataType = "Lightning",
        uiSection = "Lightnings",
        properties = Lightning.LightningProperties,

        resize = {
            scaleGraphs = { "Thickness", "Speed", "PosOffsetX", "PosOffsetY", "PosOffsetZ", "Turbulence", "DiskSize" },
            scaleVectors = { "Acceleration" },
            scaleRanges = { "Length", "PosX", "PosY", "PosZ", "SeekRadius", "GrowthSpeed" },
            scaleNumbers = { "RetargetSpeed", "DiskOffset" }
        },
        retime = {
            multiplyNumbers = { "Rate", "Drag", "TurbulenceFrequency", "RetargetSpeed" },
            multiplyRanges = { "JitterRate", "ScrollSpeed", "GrowthSpeed" },
            multiplyGraphs = { "Speed" },
            squareVectors = { "Acceleration" },
            divideRanges = { "Lifetime" }
        },
        clipboard = {
            {
                name = "Emission",
                props = { "Rate", "Lifetime", "PartLife", "Timescale", "EmitCount", "EmitDelay", "EmitDuration" }
            },
            {
                name = "Bolt",
                props = {
                    "TargetMode",
                    "SeekRadius",
                    "SeekRetarget",
                    "SeekBias",
                    "RetargetSpeed",
                    "EmissionDirection",
                    "SpreadAngle",
                    "Length",
                    "GrowthSpeed",
                    "ShapeMode",
                    "SegmentCount",
                    "Amplitude",
                    "AmplitudeDecay",
                    "JitterRate",
                    "ScrollSpeed",
                    "Waves",
                    "Sag",
                    "SagShape",
                    "ForkChance",
                    "ForkDepth",
                    "ForkLengthScale"
                }
            },
            {
                name = "Spawn",
                props = {
                    "DirMode",
                    "RotOrder",
                    "RotX",
                    "RotY",
                    "RotZ",
                    "RotXEven",
                    "RotYEven",
                    "RotZEven",
                    "RotationEvenCycle",
                    "PosMode",
                    "PosX",
                    "PosY",
                    "PosZ",
                    "PosXEven",
                    "PosYEven",
                    "PosZEven",
                    "PositionEvenCycle",
                    "UseShape",
                    "Shape",
                    "ShapeDirection",
                    "ShapeInOut",
                    "ShapePartial"
                }
            },
            {
                name = "Motion",
                props = {
                    "Speed",
                    "Acceleration",
                    "Drag",
                    "DisplacementMode",
                    "PosOffsetX",
                    "PosOffsetY",
                    "PosOffsetZ",
                    "Turbulence",
                    "TurbulenceFrequency"
                }
            },
            {
                name = "Appearance",
                props = {
                    "Material",
                    "Color",
                    "Gradient",
                    "Brightness",
                    "Transparency",
                    "Thickness",
                    "ThicknessProfile"
                }
            },
            {
                name = "Impact",
                props = {
                    "DiskEnabled",
                    "DiskMode",
                    "DiskSize",
                    "DiskTransparency",
                    "DiskBrightness",
                    "DiskTexture",
                    "DiskOffset"
                }
            },
            { name = "Advanced", props = { "TotalKeyFrames", "Pool" } },
            { name = "Events", props = { "OnEmit", "OnDeath", "OnDestruction" } }
        }
    }
}

return Lightning
