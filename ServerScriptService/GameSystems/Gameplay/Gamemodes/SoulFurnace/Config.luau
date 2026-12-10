-- Spec values (forge times and breakthroughs) are fixed. All other balance values below
-- are provisional for local development, not approved production tuning.
return {
    InitialHeatRequirement = 100,
    HeatRequirementGrowth = 1.35,
    HealthGrowthPerHeat = 1.12,
    CandyGrowthPerHeat = 1.16,
    -- Numeric safety ceiling, not a gameplay heat-level cap.
    MaxSafeInteger = 9_007_199_254_740_991,
    SoulCollectionRadius = 30,
    BasePathCount = 3,
    MaxAdditionalPaths = 3,

    -- For holidae: this only scales basic enemy spawning for elites/bosses, they spawn in
    -- full for all lanes
    PathSpawnPercent = { [3] = 70, [4] = 80, [5] = 90, [6] = 100 },
    PathSpawnScaling = true,

    ElementalResistance = 35,
    ArchetypalResistance = 25,
    BoostAmount = 0.01,
    -- Per-stat forge multiply total; stacks across purchases and future placements.
    BoostCap = 0.5,
    FinalBossCandyMultiplier = 1.2,
    FinalBossCandyBonus = 100,
    MonsterMashCount = 10,
    SpeedyWaveCount = 20,
    SpeedyPercent = 25,
    -- Phoenix/Creator Spotlight relative weights, restricted to Legendary and above.
    MonsterMashRarityChances = {
        Legendary = 0.2,
        Mythic = 0.15,
        Exclusive = 0.125,
        Secret = 0.05
    },
    -- Base path-summon health by rarity, before current game/wave and heat scaling.
    MonsterMashHealthByRarity = {
        Legendary = 1_000,
        Mythic = 2_500,
        Exclusive = 5_000,
        Secret = 10_000
    },
    MonsterMashSpeed = 8,
    ConcertDuration = 5,
    -- The animation used by the existing ThrillerEmote asset.
    ConcertAnimationId = "rbxassetid://131066584256933",
    TemporaryUnitMinimumUpdate = 2.5,
    TemporaryUnitLevel = 50,
    TemporaryUnitPotentialGrade = "Z",
    TemporaryUnitPotentialRange = 1,
    -- Chance of one random standard equipment; the unit's own equipment is always added.
    -- Stays attached to the temporary unit.
    TemporaryUnitEquipmentChance = 1,
    EarlyWaveCount = 10,
    EarlyWaveSpawnDelayMultiplier = 0.5,
    EarlyWaveIntermissionTime = 1,
    ForgeHotbarSlots = 4,
    ForgeQueueSize = 5,
    -- Auto-forge priority picker (1..Max). Duplicates allowed up to
    -- MaxAutoForgeDuplicates per number.
    MaxAutoForgePriority = 6,
    MaxAutoForgeDuplicates = 1,
    CandyCurrency = "CandyCorn",
    -- Share of each kill's candy that every other player earns (everyone, if no one
    -- landed the kill). Fractions carry over.
    SharedCandyRate = 0.75,
    -- Equipment identities from Equipment Data; no substitute equipment grants.
    EquipmentAssets = {
        PeronaEquipment = "PeronaEquipment",
        BrookEquipment = "BrookEquipment",
        UnohanaEquipment = "UnohanaEquipment",
        CidEquipment = "CidEquipment",
        AlucardEquipment = "AlucardEquipment"
    },
    -- Sheet assets provide presentation; effects still execute through the `forge`.
    RecipeAssets = {
        DamageBoost = "DMGBoost",
        RangeBoost = "RNGBoost",
        SpeedBoost = "SPABoost",
        OpenPath = "UnlockPath"
    },
    -- Provisional trait-tome tuning: matches equipment recipe cost/time for review.
    MythicTraitRecipe = { Cost = 100, Duration = 1, RequiredHeat = 0 },
    UnboundTraitCost = 250,
    RecipeOrder = {
        "DamageBoost",
        "RangeBoost",
        "SpeedBoost",
        "RandomUnit",
        "PumpkinArmor",
        "FinalBoss",
        "OpenPath",
        "ClosePath",
        "Concert",
        "MonsterMash",
        "PeronaEquipment",
        "BrookEquipment",
        "UnohanaEquipment",
        "CidEquipment",
        "AlucardEquipment"
    },
    SoulDrops = { Basic = 1, Elite = 5, Miniboss = 15, Boss = 30 },
    -- Souls refunded to the player for trashing a forged Random Unit from the hotbar.
    TrashUnitSouls = 50,
    CandyDrops = {
        Basic = { Chance = 0.18, Min = 1, Max = 2 },
        Elite = { Chance = 0.45, Min = 2, Max = 4 },
        Miniboss = { Chance = 1, Min = 9, Max = 18 },
        Boss = { Chance = 1, Min = 18, Max = 36 }
    },
    Breakthroughs = {
        Minibosses = 2,
        ForgeTierII = 4,
        ElementalResistances = 6,
        ForgeTierIII = 8,
        ArchetypalResistances = 10
    },
    -- Costs are provisional. Availability is decided by server-side effect handlers.
    Recipes = {
        DamageBoost = { Name = "DMG boost", Cost = 20, Duration = 3, RequiredHeat = 0 },
        RangeBoost = { Name = "RNG boost", Cost = 20, Duration = 3, RequiredHeat = 0 },
        SpeedBoost = { Name = "SPA boost", Cost = 20, Duration = 3, RequiredHeat = 0 },
        RandomUnit = { Name = "Random Unit", Cost = 100, Duration = 25, RequiredHeat = 0 },
        PumpkinArmor = { Name = "Pumpkin armor", Cost = 75, Duration = 30, RequiredHeat = 0 },
        FinalBoss = { Name = "Final boss", Cost = 500, Duration = 30, RequiredHeat = 5 },
        OpenPath = { Name = "Unlock additional path", Cost = 50, Duration = 15, RequiredHeat = 4 },
        ClosePath = { Name = "Close additional path", Cost = 50, Duration = 15, RequiredHeat = 4 },
        Concert = { Name = "Concert", Cost = 100, Duration = 30, RequiredHeat = 8 },
        MonsterMash = { Name = "Monster mash", Cost = 150, Duration = 30, RequiredHeat = 8 },
        PeronaEquipment = { Name = "Princess Equipment", Cost = 500, Duration = 1, RequiredHeat = 0 },
        BrookEquipment = { Name = "Dead Melody Equipment", Cost = 500, Duration = 1, RequiredHeat = 0 },
        UnohanaEquipment = { Name = "First Blade Equipment", Cost = 500, Duration = 1, RequiredHeat = 0 },
        CidEquipment = { Name = "Atom Equipment", Cost = 750, Duration = 1, RequiredHeat = 0 },
        AlucardEquipment = { Name = "Impaler Equipment", Cost = 750, Duration = 1, RequiredHeat = 0 }
    }
}
