--[[
    TypeData — Part-Icles V4
    Copyright (C) 2026 Qwinkle

    Pure data tables. Zero dependencies.
    Defines property descriptors and defaults for all item types.
]]

local TypeData = {}

-- =========================================================
-- PART PROPERTIES
-- =========================================================

TypeData.PartProperties = {
    -- Graph properties (NumberSequence)
    Brightness = { type = "NumberSequence", default = NumberSequence.new(1) },
    Color = { type = "ColorSequence", default = ColorSequence.new(Color3.new(1, 1, 1)) },
    SizeX = { type = "NumberSequence", default = NumberSequence.new(1), nonNegative = true },
    SizeY = { type = "NumberSequence", default = NumberSequence.new(1), nonNegative = true },
    SizeZ = { type = "NumberSequence", default = NumberSequence.new(1), nonNegative = true },
    Transparency = { type = "NumberSequence", default = NumberSequence.new(0) },
    Speed = { type = "NumberSequence", default = NumberSequence.new(5) },
    RotSpeedX = { type = "NumberSequence", default = NumberSequence.new(0) },
    RotSpeedY = { type = "NumberSequence", default = NumberSequence.new(0) },
    RotSpeedZ = { type = "NumberSequence", default = NumberSequence.new(0) },

    -- Non-graph properties
    Lifetime = { type = "NumberRange", default = NumberRange.new(1) },
    Rate = { type = "number", default = 10 },
    Drag = { type = "number", default = 0 },
    Acceleration = { type = "Vector3", default = Vector3.new(0, 0, 0) },
    SpreadAngle = { type = "Vector2", default = Vector2.new(0, 0) },
    RotX = { type = "NumberRange", default = NumberRange.new(0) },
    RotY = { type = "NumberRange", default = NumberRange.new(0) },
    RotZ = { type = "NumberRange", default = NumberRange.new(0) },
    RotMode = { type = "string", default = "OverLife" },
    TotalKeyFrames = { type = "number", default = 100 },
    PartLife = { type = "number", default = 0 },
    ShapePartial = { type = "number", default = 0 },
    VelocityVectored = { type = "boolean", default = false },
    InvertMotion = { type = "boolean", default = false },
    Enabled = { type = "boolean", default = false },

    -- Enum properties (stored as string Name)
    Shape = { type = "enum", enumType = "ParticleEmitterShape", default = Enum.ParticleEmitterShape.Box },
    ShapeInOut = {
        type = "enum",
        enumType = "ParticleEmitterShapeInOut",
        default = Enum.ParticleEmitterShapeInOut.Outward
    },
    ShapeStyle = {
        type = "enum",
        enumType = "ParticleEmitterShapeStyle",
        default = Enum.ParticleEmitterShapeStyle.Volume
    },
    EmissionDirection = { type = "enum", enumType = "NormalId", default = Enum.NormalId.Top },

    -- Flipbook
    FlipbookMode = { type = "enum", enumType = "ParticleFlipbookMode", default = Enum.ParticleFlipbookMode.OneShot },
    FlipbookFramerate = { type = "NumberRange", default = NumberRange.new(1) },
    FlipbookStartRandom = { type = "boolean", default = false }
}

-- =========================================================
-- BEAM PROPERTIES
-- =========================================================

TypeData.BeamProperties = {
    -- Graph properties (NumberSequence)
    Brightness = {
        type = "NumberSequence",
        default = NumberSequence.new(1),
        attrName = "BeamBrightness",
        nonNegative = true
    },
    Width0 = { type = "NumberSequence", default = NumberSequence.new(1), nonNegative = true },
    Width1 = { type = "NumberSequence", default = NumberSequence.new(1), nonNegative = true },
    CurveSize0 = { type = "NumberSequence", default = NumberSequence.new(0) },
    CurveSize1 = { type = "NumberSequence", default = NumberSequence.new(0) },
    LightEmission = { type = "NumberSequence", default = NumberSequence.new(0) },
    Segments = { type = "NumberSequence", default = NumberSequence.new(10) },
    TextureLength = { type = "NumberSequence", default = NumberSequence.new(1) },
    TextureSpeed = { type = "NumberSequence", default = NumberSequence.new(1) },

    -- Non-graph properties
    Lifetime = { type = "NumberRange", default = NumberRange.new(1), attrName = "BeamLifetime" },
    Rate = { type = "number", default = 10 },
    TotalKeyFrames = { type = "number", default = 100 },
    Enabled = { type = "boolean", default = false },

    -- Flipbook
    FlipbookMode = {
        type = "enum",
        enumType = "ParticleFlipbookMode",
        default = Enum.ParticleFlipbookMode.OneShot,
        attrName = "BeamFlipbookMode"
    },
    FlipbookFramerate = { type = "NumberRange", default = NumberRange.new(1), attrName = "BeamFlipbookFramerate" },
    FlipbookStartRandom = { type = "boolean", default = false, attrName = "BeamFlipbookStartRandom" }
}

-- =========================================================
-- POINTLIGHT PROPERTIES
-- =========================================================

TypeData.PointLightProperties = {
    -- Graph properties
    Range = { type = "NumberSequence", default = NumberSequence.new(8), attrName = "PLRange", nonNegative = true },
    Brightness = {
        type = "NumberSequence",
        default = NumberSequence.new(1),
        attrName = "PLBrightness",
        nonNegative = true
    },
    Color = { type = "ColorSequence", default = ColorSequence.new(Color3.new(1, 1, 1)), attrName = "PLColor" },

    -- Non-graph properties
    Lifetime = { type = "NumberRange", default = NumberRange.new(1) },
    Rate = { type = "number", default = 10 },
    TotalKeyFrames = { type = "number", default = 100 },
    Enabled = { type = "boolean", default = false }
}

-- =========================================================
-- TRAIL PROPERTIES
-- =========================================================

TypeData.TrailProperties = {
    -- Graph properties (native NumberSequence / ColorSequence on Trail instance)
    Transparency = { type = "NumberSequence", default = NumberSequence.new(0.5) },
    WidthScale = { type = "NumberSequence", default = NumberSequence.new(1), nonNegative = true },
    Color = { type = "ColorSequence", default = ColorSequence.new(Color3.new(1, 1, 1)) },

    -- Number properties (native on Trail instance)
    Brightness = { type = "number", default = 1 },
    LightEmission = { type = "number", default = 0 },
    LightInfluence = { type = "number", default = 1 },
    TextureLength = { type = "number", default = 1 },
    Lifetime = { type = "number", default = 2 },
    MinLength = { type = "number", default = 0.1 },
    MaxLength = { type = "number", default = 0 },

    -- Emission timing (stored as attribute, supports "5,2" range string)
    Duration = { type = "string", default = "2", attribute = true, attrName = "EmitDuration" },

    -- Boolean properties
    Enabled = { type = "boolean", default = true },
    FaceCamera = { type = "boolean", default = false },

    -- Enum
    TextureMode = { type = "enum", enumType = "TextureMode", default = Enum.TextureMode.Stretch }
}

-- =========================================================
-- ATTACHMENT PROPERTIES
-- =========================================================

TypeData.AttachmentProperties = {
    -- Graph properties (NumberSequence)
    Speed = { type = "NumberSequence", default = NumberSequence.new(5) },
    RotSpeedX = { type = "NumberSequence", default = NumberSequence.new(0) },
    RotSpeedY = { type = "NumberSequence", default = NumberSequence.new(0) },
    RotSpeedZ = { type = "NumberSequence", default = NumberSequence.new(0) },

    -- Non-graph properties
    Lifetime = { type = "NumberRange", default = NumberRange.new(1) },
    Rate = { type = "number", default = 10 },
    Drag = { type = "number", default = 0 },
    Acceleration = { type = "Vector3", default = Vector3.new(0, 0, 0) },
    SpreadAngle = { type = "Vector2", default = Vector2.new(0, 0) },
    RotX = { type = "NumberRange", default = NumberRange.new(0) },
    RotY = { type = "NumberRange", default = NumberRange.new(0) },
    RotZ = { type = "NumberRange", default = NumberRange.new(0) },
    RotMode = { type = "string", default = "OverLife" },
    TotalKeyFrames = { type = "number", default = 100 },
    PartLife = { type = "number", default = 0 },
    VelocityVectored = { type = "boolean", default = false },
    InvertMotion = { type = "boolean", default = false },
    Enabled = { type = "boolean", default = false },

    -- Enum properties (stored as string Name)
    EmissionDirection = { type = "enum", enumType = "NormalId", default = Enum.NormalId.Top }
}

-- =========================================================
-- MODEL PROPERTIES
-- =========================================================

TypeData.ModelProperties = {
    -- Graph properties (NumberSequence)
    Speed = { type = "NumberSequence", default = NumberSequence.new(5) },
    RotSpeedX = { type = "NumberSequence", default = NumberSequence.new(0) },
    RotSpeedY = { type = "NumberSequence", default = NumberSequence.new(0) },
    RotSpeedZ = { type = "NumberSequence", default = NumberSequence.new(0) },
    Scale = { type = "NumberSequence", default = NumberSequence.new(1), nonNegative = true },

    -- Non-graph properties
    Lifetime = { type = "NumberRange", default = NumberRange.new(1) },
    Rate = { type = "number", default = 10 },
    Drag = { type = "number", default = 0 },
    Acceleration = { type = "Vector3", default = Vector3.new(0, 0, 0) },
    SpreadAngle = { type = "Vector2", default = Vector2.new(0, 0) },
    RotX = { type = "NumberRange", default = NumberRange.new(0) },
    RotY = { type = "NumberRange", default = NumberRange.new(0) },
    RotZ = { type = "NumberRange", default = NumberRange.new(0) },
    RotMode = { type = "string", default = "OverLife" },
    TotalKeyFrames = { type = "number", default = 100 },
    PartLife = { type = "number", default = 0 },
    VelocityVectored = { type = "boolean", default = false },
    InvertMotion = { type = "boolean", default = false },
    Enabled = { type = "boolean", default = false },

    -- Enum properties
    EmissionDirection = { type = "enum", enumType = "NormalId", default = Enum.NormalId.Top }
}

-- =========================================================
-- TYPE DEFINITIONS
-- =========================================================

TypeData.Types = {
    Part = {
        classCheck = function(item)
            return item:IsA("BasePart")
        end,
        pDataType = "Part",
        uiSection = "Meshes",
        properties = TypeData.PartProperties,

        resize = {
            scaleGraphs = { "SizeX", "SizeY", "SizeZ", "Speed" },
            scaleVectors = { "Acceleration" }
        },
        retime = {
            multiplyNumbers = { "Rate", "Drag" },
            divideRanges = { "Lifetime", "FlipbookFramerate" },
            multiplyGraphs = { "Speed", "RotSpeedX", "RotSpeedY", "RotSpeedZ" },
            scaleVectors = { "Acceleration" }
        },
        clipboard = {
            { name = "Spawning", props = { "Rate", "Lifetime", "SpreadAngle", "EmissionDirection" } },
            {
                name = "Appearance",
                props = { "Brightness", "Color", "SizeX", "SizeY", "SizeZ", "Transparency", "Material" }
            },
            {
                name = "Movement",
                props = {
                    "Speed",
                    "RotMode",
                    "RotSpeedX",
                    "RotSpeedY",
                    "RotSpeedZ",
                    "Acceleration",
                    "Drag",
                    "VelocityVectored",
                    "InvertMotion"
                }
            },
            { name = "Shape", props = { "Shape", "ShapeInOut", "ShapeStyle", "ShapePartial" } },
            { name = "Flipbook", props = { "FlipbookMode", "FlipbookFramerate", "FlipbookStartRandom" } },
            { name = "Advanced", props = { "TotalKeyFrames", "PartLife", "RotX", "RotY", "RotZ" } }
        }
    },

    Beam = {
        classCheck = function(item)
            return item:IsA("Beam")
        end,
        pDataType = "Beam",
        uiSection = "Beams",
        properties = TypeData.BeamProperties,

        resize = {
            scaleGraphs = { "Width0", "Width1" }
        },
        retime = {
            multiplyNumbers = { "Rate" },
            divideRanges = { "Lifetime", "FlipbookFramerate" },
            multiplyGraphs = { "TextureSpeed" }
        },
        clipboard = {
            { name = "Spawning", props = { "Rate", "Lifetime" } },
            { name = "Appearance", props = { "Brightness", "Width0", "Width1", "LightEmission" } },
            { name = "Geometry", props = { "CurveSize0", "CurveSize1", "Segments", "TextureLength", "TextureSpeed" } },
            { name = "Flipbook", props = { "FlipbookMode", "FlipbookFramerate", "FlipbookStartRandom" } },
            { name = "Advanced", props = { "TotalKeyFrames" } }
        }
    },

    PointLight = {
        classCheck = function(item)
            return item:IsA("PointLight")
        end,
        pDataType = "PointLight",
        uiSection = "PointLights",
        properties = TypeData.PointLightProperties,

        resize = {
            scaleGraphs = { "Range" }
        },
        retime = {
            multiplyNumbers = { "Rate" },
            divideRanges = { "Lifetime" }
        },
        clipboard = {
            { name = "Spawning", props = { "Rate", "Lifetime" } },
            { name = "Appearance", props = { "Range", "Brightness", "Color" } },
            { name = "Advanced", props = { "TotalKeyFrames" } }
        }
    },

    Trail = {
        classCheck = function(item)
            return item:IsA("Trail")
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
            { name = "Emission", props = { "Duration", "Lifetime" } },
            {
                name = "Appearance",
                props = { "Brightness", "Transparency", "Color", "WidthScale", "LightEmission", "LightInfluence" }
            },
            { name = "Geometry", props = { "MinLength", "MaxLength", "TextureLength", "TextureMode", "FaceCamera" } }
        }
    },

    Attachment = {
        classCheck = function(item)
            return item:IsA("Attachment")
        end,
        pDataType = "Attachment",
        uiSection = "Attachments",
        properties = TypeData.AttachmentProperties,

        resize = {
            scaleGraphs = { "Speed" },
            scaleVectors = { "Acceleration" }
        },
        retime = {
            multiplyNumbers = { "Rate", "Drag" },
            divideRanges = { "Lifetime" },
            multiplyGraphs = { "Speed", "RotSpeedX", "RotSpeedY", "RotSpeedZ" },
            scaleVectors = { "Acceleration" }
        },
        clipboard = {
            { name = "Spawning", props = { "Rate", "Lifetime", "SpreadAngle", "EmissionDirection" } },
            {
                name = "Movement",
                props = {
                    "Speed",
                    "RotMode",
                    "RotSpeedX",
                    "RotSpeedY",
                    "RotSpeedZ",
                    "Acceleration",
                    "Drag",
                    "VelocityVectored",
                    "InvertMotion"
                }
            },
            { name = "Advanced", props = { "TotalKeyFrames", "PartLife", "RotX", "RotY", "RotZ" } }
        }
    },

    Model = {
        classCheck = function(item)
            return item:IsA("Model")
        end,
        pDataType = "Model",
        uiSection = "Models",
        properties = TypeData.ModelProperties,

        resize = {
            scaleGraphs = { "Speed", "Scale" },
            scaleVectors = { "Acceleration" }
        },
        retime = {
            multiplyNumbers = { "Rate", "Drag" },
            divideRanges = { "Lifetime" },
            multiplyGraphs = { "Speed", "RotSpeedX", "RotSpeedY", "RotSpeedZ" },
            scaleVectors = { "Acceleration" }
        },
        clipboard = {
            { name = "Spawning", props = { "Rate", "Lifetime", "SpreadAngle", "EmissionDirection" } },
            { name = "Scale", props = { "Scale" } },
            {
                name = "Movement",
                props = {
                    "Speed",
                    "RotMode",
                    "RotSpeedX",
                    "RotSpeedY",
                    "RotSpeedZ",
                    "Acceleration",
                    "Drag",
                    "VelocityVectored",
                    "InvertMotion"
                }
            },
            { name = "Advanced", props = { "TotalKeyFrames", "PartLife", "RotX", "RotY", "RotZ" } }
        }
    }
}

return TypeData
