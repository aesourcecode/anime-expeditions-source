local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Images = require(ReplicatedStorage:WaitForChild("FusionPackage"):WaitForChild("Images"))

local Modifiers = {}
export type EnemyTag = typeof(Modifiers.List)

function Modifiers:GetAll(exclusion: { string }): { [number]: string }
    local output = {}
    for k in self.List do
        if exclusion and table.find(exclusion, k) then
            continue
        end
        table.insert(output, k)
    end
    return output
end

function Modifiers:GetRandomFromPool(amount: number?, modifierPool: { string }, seed: number?)
    local random = Random.new(seed)
    local modifierPool = table.clone(modifierPool)
    local modifiers = {}
    for i = 1, amount or 1 do
        local index = random:NextInteger(1, #modifierPool)
        table.insert(modifiers, modifierPool[index])
        table.remove(modifierPool, index)
    end
    return modifiers
end

function Modifiers:GetRandom(amount: number?, seed: number?): { [number]: string }
    local random = Random.new(seed)

    local modifiersArray = {}
    local output = {}

    for modifierName in self.List do
        if table.find(self.RandomBlacklist, modifierName) then
            continue
        end

        table.insert(modifiersArray, modifierName)
    end

    local limit = math.min(#modifiersArray, (amount or 1))
    for i = 1, limit do
        local index = random:NextInteger(1, #modifiersArray)
        table.insert(output, modifiersArray[index])
        table.remove(modifiersArray, index)
    end

    return output
end

function Modifiers:GetBlacklistedPool(blacklist: { string }?)
    local blacklist = blacklist or {}
    local output = {}

    for modifier in Modifiers.List do
        if table.find(blacklist, modifier) then
            continue
        end
        table.insert(output, modifier)
    end
    return output
end

Modifiers.RandomBlacklist = {}

-- Suppressible (default true): false for markers that aren't mechanics, which keep
-- applying while the enemy's modifiers are suppressed (Enemy.SuppressModifiers)
Modifiers.List = {
    ["Boss"] = {
        DisplayName = "Boss",
        Icon = Images.ModifierIcons.Boss,
        Hidden = true,

        HealthMulti = 20,
        SpeedMulti = -30,

        StatusEffectApplyCap = {
            ["Stun"] = 10,
            ["Rewind"] = 10
        }
    },
    ["Elite"] = {
        Icon = Images.ModifierIcons.Elite,
        Hidden = true,
        Suppressible = false
    },

    ["Sprinter"] = {
        Icon = Images.ModifierIcons.Sprinter,
        HealthMulti = -20,
        SpeedMulti = 45,
        MovespeedRelated = true
    },

    ["Tank"] = {
        Icon = Images.ModifierIcons.Tank,
        HealthMulti = 20,
        SpeedMulti = -20,
        MovespeedRelated = true
    },

    ["Summoner"] = {
        Icon = Images.ModifierIcons.Summoner,

        SpawnInterval = 5,
        SpawnCap = 5,

        SummonEnemies = {
            { Type = "Basic 1", Modifiers = {}, Amount = 2 },
            { Type = "Basic 1", Modifiers = { "Sprinter" }, Amount = 2 },
            { Type = "Basic 1", Modifiers = { "Tank" }, Amount = 1 }
        },
        RemoveOnDeath = true
    },

    ["Splitter"] = {
        Icon = Images.ModifierIcons.Splitter,
        SummonHealthPercent = 33,

        SummonEnemies = {
            { Type = "Basic 1", Modifiers = {}, Amount = 3 }
        }
    },

    ["Armored"] = {
        Icon = Images.ModifierIcons.Armored,
        DamageReduction = {
            HitboxType = "Full",
            Value = 33
        }
    },

    ["Reinforced"] = {
        Icon = Images.ModifierIcons.Reinforced,
        DamageReduction = 30
    },

    ["Explosive"] = {
        Icon = Images.ModifierIcons.Explosive,
        ExplosionRange = 10,
        StunDuration = 2
    },

    ["Regen1"] = {
        DisplayName = "Regen I",
        Icon = Images.ModifierIcons["Regen1"],
        RegenPerTick = 1
    },
    ["Regen2"] = {
        DisplayName = "Regen II",
        Icon = Images.ModifierIcons["Regen2"],
        RegenPerTick = 3
    },
    ["Regen3"] = {
        DisplayName = "Regen III",
        Icon = Images.ModifierIcons["Regen3"],
        RegenPerTick = 5
    },
    ["Regen4"] = {
        DisplayName = "Regen IV",
        Icon = Images.ModifierIcons["Regen3"],
        RegenPerTick = 8
    },

    ["Shield"] = {
        Icon = Images.ModifierIcons.Shield,
        Shield = 10
    },

    ["Stationary"] = {
        Hidden = true,
        Suppressible = false
    },

    ["Immunity"] = {
        Icon = Images.ModifierIcons.Immunity,
        IgnoreEffectTags = { "SoftCrowdControl", "HardCrowdControl" }
    },

    ["Momentum"] = {
        Icon = Images.ModifierIcons.Momentum,
        MaxBuff = 50,
        BuffPerSec = 2,
        MovespeedRelated = true
    },

    ["Burrowing"] = {
        Icon = Images.ModifierIcons.Burrowing,
        BurrowDuration = 2,
        BurrowInterval = 8
    },

    ["Zombie"] = {
        Icon = Images.ModifierIcons.Zombie,
        HealthPercent = 50,
        YenDropMulti = -50,
        RemoveOnDeath = true
        -- Hidden = true,
    },

    ["Zombify"] = {
        Icon = Images.ModifierIcons.Zombify,

        HealthMulti = 100,
        HealthPercent = 50,

        Range = 10,
        RemoveOnDeath = true,
        BlacklistTags = {
            "Zombified",
            "Zombie"
        }
    },

    -- Enemies created by Zombify
    ["Zombified"] = {
        Icon = Images.ModifierIcons.Zombified,
        YenDropDisabled = true,
        Hidden = true,
        Suppressible = false
    },

    ["Commander"] = {
        Icon = Images.ModifierIcons.Commander,
        -- HealthMulti = 20, SpeedMulti = 20,

        BuffRange = 5,
        RemoveOnDeath = true
    },
    ["ExpeditionProject"] = {
        DisplayName = "Expedition Project",
        Icon = Images.ModifierIcons.ExpeditionProject,
        Hidden = true,
        Suppressible = false
    },

    ["Soldier"] = {
        Icon = Images.ModifierIcons.Soldier,
        HealthMulti = 20,
        SpeedMulti = 20,
        MovespeedRelated = true,
        RemoveOnDeath = true
        -- Hidden = true,
    },

    ["Invisible"] = {
        Suppressible = false
    },

    ["Veil"] = {
        OverhealthPercent = 200,
        Range = 5,
        Icon = Images.ModifierIcons.Veil
    },

    ["Tartaros"] = {
        Icon = Images.ModifierIcons.Tartaros,
        Interval = 10,
        RegenDuration = 5,
        ChompRange = 3
    },
    ["Death"] = {
        Icon = Images.ModifierIcons.Death,
        BuffRange = 10,
        SpeedBuff = 5
    },
    ["Sword"] = {
        RespawnCapacity = 2,
        Icon = Images.ModifierIcons.Sword
    },
    ["Dawn"] = {
        Icon = Images.ModifierIcons.Dawn,
        Suppressible = false
    },

    -- Every 15 seconds, stuns the 3 nearest units.
    ["Stunner"] = {
        Icon = Images.ModifierIcons.Stunner,
        Interval = 15,
        StunDuration = 5,
        StunCount = 3
    },
    -- Applies a debuff within a specific area.
    ["ZoneDebuff"] = {
        DisplayName = "Zone Debuff",
        Icon = Images.ModifierIcons.ZoneDebuff,
        Radius = 15,
        Debuffs = {
            [1] = {
                Stat = "SPA",
                Type = "Multiply",
                Value = 0.1,
                Duration = 5,
                SourceText = `$ZoneDebuff`
            }
        }
    },
    -- At 50% health, transforms into a second phase at full health.
    ["Transformer"] = {
        Icon = Images.ModifierIcons.Transformer,
        HealthThreshold = 50,
        TransformationName = "Aura (Boss)"
    },
    -- Every 10 seconds, becomes immune to damage for 3 seconds.
    ["Bulwark"] = {
        Icon = Images.ModifierIcons.Bulwark,
        Interval = 10,
        Duration = 3
    },
    -- Every 10 seconds, removes all crowd control effects from enemies.
    ["StatusCleanse"] = {
        DisplayName = "Status Cleanse",
        Icon = Images.ModifierIcons.Cleanser,
        Interval = 10
    },
    -- After every 20 hits, stuns all units for 2 seconds.
    ["RetaliationCounter"] = {
        DisplayName = "Retaliation Counter",
        Icon = Images.ModifierIcons.Retaliation,
        HitThreshold = 20,
        StunDuration = 2
    },

    -- Every 5 seconds, steal 10% HP of all nearby enemies
    ["Greed"] = {
        Icon = Images.ModifierIcons.Greed,
        Radius = 5,
        Interval = 10,
        HealthStealPercent = 10
    },

    -- Pick a random unit on the field, and cage them, disabling their attacks and
    -- passives.
    ["Cage"] = {
        Icon = Images.ModifierIcons.Shielded,
        MaxCages = 1
    },

    -- Every x seconds, instill Fear onto surrounding units for x seconds, decreasing
    -- their stats by x%.
    ["Fear"] = {
        Icon = Images.ModifierIcons.Fear,
        Interval = 15,
        Debuffs = {
            [1] = {
                Stat = "Damage",
                Type = "Multiply",
                Value = -0.1,
                Duration = 5,
                SourceText = `$Fear`
            },
            [2] = {
                Stat = "Range",
                Type = "Multiply",
                Value = -0.1,
                Duration = 5,
                SourceText = `$Fear`
            },
            [3] = {
                Stat = "SPA",
                Type = "Multiply",
                Value = 0.1,
                Duration = 5,
                SourceText = `$Fear`
            }
        },
        Radius = 30
    },

    -- Grants x Shield and x% Speed increase to surrounding enemies every x seconds.
    ["Warlock"] = {
        Icon = Images.ModifierIcons.Warlock,
        Interval = 5,
        ShieldBuff = 1,
        SpeedBuff = 10,
        Radius = 10
    },

    ["WetAura"] = {
        Hidden = true,
        Icon = Images.ModifierIcons.WetAura,
        Interval = 5,
        Radius = 10
    },

    ["HealAndCleanseOnWet"] = {
        Hidden = true,
        Icon = Images.ModifierIcons.HealAndCleanseOnWet
    },

    ["Standby"] = {
        Icon = Images.ModifierIcons.Standby,
        Hidden = true,
        FishRequired = 5,
        Suppressible = false
    },
    ["Inker"] = {
        Hidden = true,
        DisplayName = "Inker",
        Icon = Images.ModifierIcons.WetAura -- placeholder until a dedicated icon exists
    },

    ["WetGrenadier"] = {
        DisplayName = "Wet Grenadier",
        Icon = Images.ModifierIcons.WetAura, -- placeholder
        ThrowInterval = 8,
        SplashRadius = 8,
        DeathRadius = 10,
        StacksPerStunThrow = 3,
        UnitThrowRange = 100,
        UnitStunDuration = 2,
        ThrowReleaseTime = 0.35,
        Hidden = true
    }

    -- SCRAPPED When spawned, creates a count-down link to player. Player has to defeat
    -- the boss within the count down, match will result in a loss when count-down reaches
    -- 0 ["DeathLink"] = { DisplayName = "Death Link", Icon =
    -- Images.ModifierIcons.DeathLink, }, Every X Second, corrupts a random allied unit,
    -- causing them to attack other allied units and stunning them ["Corruption"] = { Icon =
    -- Images.ModifierIcons.Corruption, Interval = 20 },
}

return Modifiers
