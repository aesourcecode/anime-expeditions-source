--[[
    TypeDataForce  -  Force type definition: a transformed Part or Attachment that draws nothing
    and pushes Reactor pieces while it lives (runtime in Modules/Part/Force/). Merged into
    TypeData.Types at the bottom of TypeData.luau (TypeDataCameraShake pattern).

    An Impulse lasts as long as its front needs to cross the shape (Travel Time, or one instant
    at 0); Lifetime is the length of a Continuous force, and of an Impulse that travels (one
    with a Link or any Motion).

    Spawn, Motion and Link are a mesh's: the same properties under the same names, placed and
    moved by the mesh's own code (Modules/Part/Force/Path). Link is item-level, as on a mesh.
]]

local Force = {}

-- Stored as the panel's dropdowns show them; Force/Fields and Force/init compare these
-- strings.
Force.SHAPES = { "Sphere", "Cone", "Linear", "Vortex" }
Force.KINDS = { "Impulse", "Continuous" }
Force.CUTS = { "Off", "Halves", "Pieces", "Band" }

-- The Spawn and Motion properties a Force shares with a mesh. TypeData.luau copies each
-- definition from PartProperties at the merge, so there is one definition of each.
Force.FROM_PART = {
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
    "PosXLinkedTo",
    "PosYLinkedTo",
    "PosZLinkedTo",
    "RotXLinkedTo",
    "RotYLinkedTo",
    "RotZLinkedTo",
    "SpreadAngle",
    "DirMode",
    "VelocityVectored",
    "Speed",
    "Acceleration",
    "Drag",
    "InvertMotion",
    "DisplacementMode",
    "PosOffsetX",
    "PosOffsetY",
    "PosOffsetZ",
    "TurbulenceFrequency",
    "PosOffsetXLinkedTo",
    "PosOffsetYLinkedTo",
    "PosOffsetZLinkedTo",
    "RotMode",
    "RotSpeedX",
    "RotSpeedY",
    "RotSpeedZ",
    "RotSpeedXLinkedTo",
    "RotSpeedYLinkedTo",
    "RotSpeedZLinkedTo",
    "AccelerationTowardsInstance",
    "AccelStrength"
}

Force.ForceProperties = {
    Shape = { type = "string", default = "Sphere" },
    -- Impulse: one kick as the front passes. Continuous: a flow that carries pieces while
    -- it lasts.
    ActsAs = { type = "string", default = "Impulse" },
    -- Over the force's life. Impulse: how far, in studs, a piece at the origin is thrown
    -- (Force/Fields.throwSpeed). Continuous: the speed, in studs per second, pieces are
    -- carried at (Reactor/Driven). Negative pulls.
    Strength = { type = "NumberSequence", default = NumberSequence.new(12) },
    -- How much of the Strength is lost by the edge of the shape, 0 to 1: 1 fades to
    -- nothing there, 0 pushes as hard at the edge as at the origin. The runtime keeps it
    -- in that range.
    Falloff = { type = "number", default = 1, nonNegative = true },

    -- Reach in studs: a Sphere's or Cone's radius, a Linear's length, a Vortex's radius.
    Range = { type = "number", default = 30, nonNegative = true },
    -- Nothing closer than this is pushed.
    Inner = { type = "number", default = 0, nonNegative = true },
    -- Linear: the box's cross-section. Vortex: Height is its length along the axis.
    Width = { type = "number", default = 20, nonNegative = true },
    Height = { type = "number", default = 20, nonNegative = true },
    -- Cone: the full opening angle in degrees.
    Angle = { type = "number", default = 60, nonNegative = true },
    -- The face of the item the shape points along.
    EmissionDirection = { type = "enum", enumType = "NormalId", default = Enum.NormalId.Front },
    -- Motion's Direction: the face of the item the Force travels along. A mesh keeps this
    -- in EmissionDirection, which a Force already uses for its shape.
    MoveDirection = { type = "enum", enumType = "NormalId", default = Enum.NormalId.Front },
    -- Motion's Turbulence: wander of the Force's own path, in studs over its life. A mesh
    -- keeps this in Turbulence, which a Force already uses for gusts.
    MotionTurbulence = { type = "NumberSequence", default = NumberSequence.new(0) },

    -- Seconds the push takes to travel from the origin to the edge of the shape, so far
    -- pieces react after near ones; 0 reaches everything at once.
    TravelTime = { type = "number", default = 0, nonNegative = true },
    -- Impulse: an upward share added to the kick. Vortex: the share along its axis. A
    -- Continuous Sphere, Cone or Linear goes where its shape points and ignores it.
    Lift = { type = "number", default = 0.7 },
    -- Vortex: the shares of Strength around the axis and toward it.
    Spin = { type = "number", default = 1 },
    Pull = { type = "number", default = 0.5 },

    -- Random spread of the strength each piece feels, 0 to 1.
    Variation = { type = "number", default = 0.2, nonNegative = true },
    -- Continuous: gusts, as a share of Strength each piece's speed swings by over time.
    Turbulence = { type = "number", default = 0, nonNegative = true },
    -- 0: every piece is thrown alike. 1: a piece twice the reference size is thrown half
    -- as far. A small piece is never thrown farther than Strength.
    SizeResponse = { type = "number", default = 0.5, nonNegative = true },
    -- Reactors with this Group react; empty reaches every Reactor.
    Group = { type = "string", default = "" },
    -- What a ground does once this Force's crack has come to rest (Reactor/Wounds), in
    -- place of the Reactor's own After and Delay: "Reactor's" leaves both to the Reactor,
    -- and the Delay here counts only with one of the others (Stay, Fade, Return, as the
    -- panel lists them).
    After = { type = "string", default = "Reactor's" },
    AfterDelay = { type = "number", default = 2, nonNegative = true },
    -- The pieces of the crack this Force makes in a ground, in place of the Reactor's
    -- Pieces. Under 2, the default, leaves it to the Reactor.
    Pieces = { type = "number", default = 0, nonNegative = true },
    -- A Linear Impulse may cut what it strikes with its own shape as the blade
    -- (Reactor/Carve): "Off", or what becomes of the part: Halves (its two sides stay
    -- whole), Pieces (they break into the part's own pieces), Band (the sides stay whole
    -- and what the blade took out flies off as debris). The thinner of Width and Height
    -- is the cut's width.
    Cut = { type = "string", default = "Off" },
    -- How far, in studs, a cut throws its sides: along the way the Force heads, and
    -- apart, each to its own side of the cut. With both near 0 the side that lies on the
    -- cut slides off under its own weight.
    PushAlong = { type = "number", default = 0, nonNegative = true },
    PushApart = { type = "number", default = 0, nonNegative = true },
    -- A jagged cut: how far, in studs, the cut strays to either side of its line (0 is a
    -- clean cut), and how long one jag is, along the cut and across it (Reactor/Blade).
    CutNoise = { type = "number", default = 0, nonNegative = true },
    CutNoiseScale = { type = "number", default = 4, nonNegative = true },

    Lifetime = { type = "NumberRange", default = NumberRange.new(1), nonNegative = true },
    -- A graph over the Lifetime, read in real time as a mesh's Timescale is. It runs the
    -- Force's own clock (front, strength, path) and the Reactors whose pieces the Force
    -- moves: 0.25 is quarter speed, 0 holds the debris in the air. A Force with one lasts
    -- its Lifetime. When the Lifetime is over time runs normally again, so a graph that
    -- eases out ends at 1. Nothing rewinds: a value below 0 is 0. Flat at 1, the default,
    -- is no Timescale at all.
    Timescale = { type = "NumberSequence", default = NumberSequence.new(1) },
    Rate = { type = "number", default = 2 },
    Enabled = { type = "boolean", default = false }
}

Force.Types = {
    Force = {
        -- IsForce is stamped by Actions.TransformSelectionAsForce BEFORE Transform; the
        -- config-child requirement keeps this disjoint from the Part and Attachment
        -- classChecks, which exclude IsForce, during the transform window.
        classCheck = function(item)
            return (item:IsA("BasePart") or item:IsA("Attachment"))
                and item:GetAttribute("IsForce") == true
                and item:FindFirstChild("PartIcleProperties") ~= nil
        end,
        pDataType = "Force",
        uiSection = "Forces",
        properties = Force.ForceProperties,

        resize = {
            scaleGraphs = {
                "Strength",
                "Speed",
                "AccelStrength",
                "PosOffsetX",
                "PosOffsetY",
                "PosOffsetZ",
                "MotionTurbulence"
            },
            scaleNumbers = {
                "Range",
                "Inner",
                "Width",
                "Height",
                "PushAlong",
                "PushApart",
                "CutNoise",
                "CutNoiseScale"
            },
            scaleVectors = { "Acceleration" },
            scaleRanges = { "PosX", "PosY", "PosZ" }
        },
        -- Strength is a distance: a faster effect throws as far, under the Reactor's own
        -- gravity. The Motion entries are the mesh's.
        retime = {
            multiplyNumbers = { "Rate", "Drag", "TurbulenceFrequency" },
            divideNumbers = { "TravelTime", "AfterDelay" },
            divideRanges = { "Lifetime" },
            multiplyGraphs = { "Speed" },
            rotSpeedGraphs = { "RotSpeedX", "RotSpeedY", "RotSpeedZ" },
            squareVectors = { "Acceleration" },
            squareGraphs = { "AccelStrength" }
        },
        clipboard = {
            {
                name = "Emission",
                props = { "Rate", "Lifetime", "Timescale", "EmitCount", "EmitDelay", "EmitDuration" }
            },
            {
                name = "Spawn",
                props = {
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
                    "RotationEvenCycle"
                }
            },
            {
                name = "Motion",
                props = {
                    "MoveDirection",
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
                    "MotionTurbulence",
                    "TurbulenceFrequency",
                    "RotMode",
                    "RotSpeedX",
                    "RotSpeedY",
                    "RotSpeedZ",
                    "AccelerationTowardsInstance",
                    "AccelStrength"
                }
            },
            { name = "Shape", props = { "Shape", "Range", "Inner", "Width", "Height", "Angle", "EmissionDirection" } },
            { name = "Strength", props = { "ActsAs", "Strength", "Falloff", "TravelTime", "Lift", "Spin", "Pull" } },
            { name = "Variation", props = { "Variation", "Turbulence", "SizeResponse", "Group" } },
            { name = "Ground", props = { "After", "AfterDelay", "Pieces" } },
            { name = "Cut", props = { "Cut", "PushAlong", "PushApart", "CutNoise", "CutNoiseScale" } }
        }
    }
}

return Force
