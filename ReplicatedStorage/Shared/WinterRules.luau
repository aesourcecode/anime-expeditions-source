-- Winter gamemode tuning. Values not in the Linear spec are placeholders until
-- playtested.
local Rules = {
    MapName = "WinterGamemode",
    MarkerFolder = "Winter",

    CaptiveTag = "Captive", -- matches TargetingFunctions
    CaptainTag = "WinterCaptain",
    TargetPriority = "Frozen",

    RelocateCooldown = 5,
    InteractDistance = 40,
    RequestCooldown = 0.25,

    Cinders = {
        Shared = true, -- one team pool; false gives each player their own balance
        Starting = 50,
        Drops = { Default = 1, Elite = 3, Miniboss = 10, Boss = 25 },
        WaveBonus = 0
    },

    -- Saved currency for the Winter shop, kept even if the match is lost. Each player
    -- rolls for every wave enemy killed: Chance is a percent, then Min to Max drop. Keyed
    -- by enemy type (Basic, Elite, Miniboss, Boss); Default covers any other type
    Snowflakes = {
        Currency = "WinterSnowflake",
        Drops = {
            Default = { Chance = 5, Min = 1, Max = 1 },
            Elite = { Chance = 20, Min = 1, Max = 2 },
            Miniboss = { Chance = 50, Min = 2, Max = 4 },
            Boss = { Chance = 100, Min = 5, Max = 10 }
        }
    },

    -- Each value can be overridden by an attribute of the same name on a lantern model
    Lanterns = {
        Folder = "Lanterns",
        TickRate = 0.25,
        Color = Color3.fromRGB(255, 170, 80),

        MaxRadius = 30,
        MaxFuel = 100,
        StartingFuel = 0,
        BurnRate = 1,

        -- The lantern by the enemy spawn has Permanent = true: it dims but never goes out
        Permanent = false,
        PermanentMinFuel = 25,
        PermanentStartingFuel = 100,

        FuelPerUse = 20,
        CinderCost = 10,

        MinFlameScale = 0.2,
        Fire = "Lantern",

        -- Range multiplier inside or outside every lit radius. SPA gets the opposite sign
        Light = {
            Default = { Inside = 0, Outside = -0.9 },
            Elements = {
                Light = { Inside = 0.25, Outside = -0.5 },
                Flame = { Inside = 0.25, Outside = -0.5 },
                Hydro = { Inside = 0, Outside = 0 },
                Dark = { Inside = -0.5, Outside = -0.9 }
            }
        }
    },

    -- Each value can be overridden by an attribute of the same name on the map's
    -- BlizzardCenter
    Blizzard = {
        Enabled = true,
        Color = Color3.fromRGB(90, 170, 255),
        WarningColor = Color3.fromRGB(255, 220, 120),
        TickRate = 0.1,

        CalmDuration = 60,
        WarningDuration = 10,
        SweepDuration = 30,

        -- MapRadius is BlizzardCenter to the farthest corner. Width 0 means 2 *
        -- MapRadius, so the band covers the whole map halfway through its sweep
        MapRadius = 120,
        Width = 0,
        Height = 60,
        Headings = {}, -- degrees; empty picks any angle
        WarningInset = 10,

        -- Built from the ice units' snowflakes and the storm clouds until VFX. Snow and
        -- Mist fill the band, Wall is the storm front. Rates are for a band as wide as
        -- the map; ParticleEmitter properties otherwise
        Look = {
            WarningRateScale = 0.2,
            WallDepth = 6,
            EdgeWidth = 3,
            EdgeTransparency = 0.35,
            Snow = {
                Rate = 3000,
                Texture = "rbxassetid://14637075489",
                FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4,
                FlipbookMode = Enum.ParticleFlipbookMode.Random,
                Color = ColorSequence.new(Color3.fromRGB(235, 245, 255)),
                LightEmission = 0.6,
                Size = NumberSequence.new(1.4),
                Transparency = NumberSequence.new({
                    NumberSequenceKeypoint.new(0, 1),
                    NumberSequenceKeypoint.new(0.15, 0.1),
                    NumberSequenceKeypoint.new(0.85, 0.1),
                    NumberSequenceKeypoint.new(1, 1)
                }),
                Lifetime = NumberRange.new(2, 3),
                Speed = NumberRange.new(35, 55),
                Acceleration = Vector3.new(0, -12, 0),
                SpreadAngle = Vector2.new(10, 10),
                Rotation = NumberRange.new(0, 360),
                RotSpeed = NumberRange.new(-180, 180)
            },
            Mist = {
                Rate = 70,
                Texture = "rbxassetid://98580424348252",
                Color = ColorSequence.new(Color3.fromRGB(235, 242, 255)),
                LightEmission = 0.4,
                Size = NumberSequence.new(25, 40),
                Transparency = NumberSequence.new({
                    NumberSequenceKeypoint.new(0, 1),
                    NumberSequenceKeypoint.new(0.3, 0.55),
                    NumberSequenceKeypoint.new(0.7, 0.55),
                    NumberSequenceKeypoint.new(1, 1)
                }),
                Lifetime = NumberRange.new(4, 6),
                Speed = NumberRange.new(15, 25),
                Rotation = NumberRange.new(0, 360),
                RotSpeed = NumberRange.new(-15, 15)
            },
            Wall = {
                Rate = 60,
                Texture = "rbxassetid://98580424348252",
                Color = ColorSequence.new(Color3.fromRGB(240, 246, 255)),
                LightEmission = 0.4,
                Size = NumberSequence.new(30, 50),
                Transparency = NumberSequence.new({
                    NumberSequenceKeypoint.new(0, 1),
                    NumberSequenceKeypoint.new(0.25, 0.25),
                    NumberSequenceKeypoint.new(0.75, 0.25),
                    NumberSequenceKeypoint.new(1, 1)
                }),
                Lifetime = NumberRange.new(2, 3),
                Speed = NumberRange.new(8, 14),
                Rotation = NumberRange.new(0, 360),
                RotSpeed = NumberRange.new(-15, 15)
            }
        },

        CalmLanternRange = 1.15,
        LanternRange = 0.5,
        LanternBurnRate = 2,

        RangePenalty = -0.45,
        FreezesUnits = true,
        FreezeDelay = 10,
        ElementFreezeDelay = { Flame = 15 },

        EnemySlow = 0.45,
        DamageTaken = 0.45,
        ElementDamageTaken = { Flame = 0.65 },
        DotDamageTaken = 0.25,
        PushbackBonus = 0.5
    },

    Captives = {
        HealthType = "Boss",
        HealthMultiplier = 15,
        TargetRadius = 25,
        -- Fraction of max health lost every ThawInterval while the linked lantern is lit
        ThawRate = 0.01,
        ThawInterval = 1,

        -- Ice around captives and frozen units, sized to each model (client CaptiveIce)
        Ice = {
            Padding = 0.5, -- studs of ice around the model
            Sink = 0.3, -- how far the base sinks into the ground
            -- How much of the mesh's width and height the pillar fills, without its base
            PillarWidth = 0.6,
            PillarHeight = 0.95,
            MaxWidth = 1.5, -- times the ice's height
            MinDepth = 0.6 -- times its widest side
        },

        -- ModelNames are placeholders until the frozen unit models exist
        Pool = {
            {
                Name = "Frozen Goku",
                ModelName = "Hollow",
                Bonus = { Stat = "Damage", Value = 0.1 },
                Text = "+10% Damage"
            },
            { Name = "Frozen Ichigo", ModelName = "Hollow", Bonus = { Stat = "SPA", Value = -0.08 }, Text = "-8% SPA" },
            {
                Name = "Frozen Rukia",
                ModelName = "Hollow",
                Bonus = { Stat = "Range", Value = 0.1 },
                Text = "+10% Range"
            },
            {
                Name = "Frozen Guts",
                ModelName = "Hollow",
                Bonus = { Stat = "Damage", Value = 0.15 },
                Text = "+15% Damage"
            },
            {
                Name = "Frozen Hinata",
                ModelName = "Hollow",
                Bonus = { Stat = "Range", Value = 0.15 },
                Text = "+15% Range"
            },
            { Name = "Frozen Luffy", ModelName = "Hollow", Bonus = { Stat = "SPA", Value = -0.12 }, Text = "-12% SPA" }
        }
    },

    Captain = {
        Name = "Expedition Captain",
        ModelName = "Starrk (Boss)", -- placeholder
        Type = "Boss",
        PathIndex = 1,
        ReleaseWave = 20,
        IceHealthMultiplier = 60,
        HealthMultiplier = 150,
        SpeedMultiplier = 0.35,
        HeadStart = 10
    },

    Finale = {
        HealthMultiplier = 8,
        SpeedMultiplier = 1.5
    },

    -- Each value can be overridden by an attribute of the same name on the shrine model
    Shrine = {
        Model = "Shrine",
        Lanterns = { "LeftLantern", "RightLantern" },
        Fire = "Shrine",
        Required = 10_000,
        MinFlameScale = 0.1,

        VotePercentage = 0.5,
        VoteDuration = 20,
        SoloConfirm = false,

        BeamColor = Color3.fromRGB(255, 240, 200),
        BeamWidth = 6,
        BeamHeight = 400,
        ClearDelay = 6,
        ClearTweenTime = 4,
        ClearLighting = { ClockTime = 14, Brightness = 2, ExposureCompensation = 0 }
    },

    -- Added to lantern models that have no emitters or lights of their own. Sizes are for
    -- a model ReferenceHeight studs tall and scale with the real height
    Fire = {
        Lantern = {
            Height = 0.72,
            ReferenceHeight = 5.8,
            Glow = { Color = Color3.fromRGB(255, 170, 80), Size = 0.42 },
            Core = {
                Texture = "rbxasset://textures/particles/fire_main.dds",
                Color = ColorSequence.new(Color3.fromRGB(255, 236, 170), Color3.fromRGB(255, 120, 40)),
                LightEmission = 1,
                Rate = 18,
                Lifetime = NumberRange.new(0.35, 0.6),
                Speed = NumberRange.new(1.5, 2.5),
                Size = NumberSequence.new({
                    NumberSequenceKeypoint.new(0, 0.55),
                    NumberSequenceKeypoint.new(0.6, 0.35),
                    NumberSequenceKeypoint.new(1, 0)
                }),
                Transparency = NumberSequence.new(0.2, 1),
                SpreadAngle = Vector2.new(8, 8)
            },
            Embers = {
                Texture = "rbxasset://textures/particles/sparkles_main.dds",
                Color = ColorSequence.new(Color3.fromRGB(255, 170, 70)),
                LightEmission = 1,
                Rate = 3,
                Lifetime = NumberRange.new(1.2, 2),
                Speed = NumberRange.new(2, 4),
                Size = NumberSequence.new(0.12),
                Transparency = NumberSequence.new(0, 1),
                SpreadAngle = Vector2.new(25, 25),
                Acceleration = Vector3.new(0, 1.5, 0)
            },
            Light = {
                Color = Color3.fromRGB(255, 160, 80),
                Brightness = 6,
                Range = 28,
                Shadows = false
            }
        },
        Shrine = {
            Height = 0.72,
            ReferenceHeight = 5.8,
            Glow = "Lantern",
            Core = "Lantern",
            Embers = "Lantern",
            Light = {
                Color = Color3.fromRGB(255, 210, 150),
                Brightness = 7,
                Range = 32,
                Shadows = false
            }
        }
    },

    -- Rolled only when the shrine completes. Chance is a percent from the highest
    -- milestone reached, split between the units by Weight
    Drops = {
        Units = {
            { Name = "PlaceholderUnit", Weight = 1 }
        },
        Milestones = {
            { Wave = 25, Chance = 1 },
            { Wave = 50, Chance = 2 }
        }
    }
}

return Rules
