local FusionPackage = script:FindFirstAncestor("FusionPackage")
local Colors = require(FusionPackage.Colors)
local Images = require(FusionPackage.Images)

local Constants = {}

Constants.Size = {
    Menu = UDim2.fromOffset(1140, 680)
}
Constants.CornerRadius = {
    Menu = UDim.new(0, 12),
    Prompt = UDim.new(0, 8),
    Block = UDim.new(0, 6),
    Tooltip = UDim.new(0, 8),
    Slot = UDim.new(0.1, 0),
    PrimaryButton = UDim.new(0, 6)
}

Constants.Spring = {
    Speed = 35,
    Damping = 0.65,
    Velocity = 20
}

Constants.TextDefaults = {
    TextSize = 20,
    TextColor3 = Colors.White,
    TextTransparency = 0,
    StrokeTransparency = 0,
    StrokeThickness = 2.5
}

Constants.Yen = "¥"
Constants.Robux = ""

Constants.OrderedRarities = {
    Exalted = 60,
    Secret = 50,
    Unit = 50, -- Equipment
    Exclusive = 45,
    Mythic = 40,
    Legendary = 30,
    Epic = 20,
    Rare = 10
}
Constants.OrderedSubTypes = {
    Material = 50,
    Currency = 40,
    Food = 30
}

Constants.AssetTypeDisplayNames = {
    ProfileBanner = "Profile Banner",
    AOEColor = "AoE Color",
    Lootbox = "Reward Box",
    BattlepassEXP = "Battlepass EXP",
    ExpeditionPotion = "Expedition Potion",
    FishingRod = "Fishing Rod"
}
Constants.StatStyling = {
    Damage = {
        Label = "DMG",
        Color = Color3.fromRGB(226, 49, 49),
        Icon = "rbxassetid://70544185848708"
    },
    Cash = {
        Label = "CASH",
        Color = Color3.fromRGB(108, 226, 49),
        Icon = "rbxassetid://90860079875782"
    },
    Range = {
        Label = "RNG",
        Color = Color3.fromRGB(226, 202, 49),
        Icon = "rbxassetid://73192306685874"
    },
    SPA = {
        Color = Color3.fromRGB(49, 194, 226),
        Icon = "rbxassetid://81938328310936"
    },
    CritChance = {
        Color = Color3.fromRGB(226, 137, 49),
        Icon = "rbxassetid://73492486639363"
    },
    CritDamage = {
        Color = Color3.fromRGB(226, 76, 27),
        Icon = "rbxassetid://82731850715665"
    }
}

Constants.ExtraStats = {
    "DoTDamage",
    "Magical",
    "Physical",
    "Psychic",
    "Flame",
    "Hydro",
    "Gale",
    "Terra",
    "Light",
    "Storm",
    "Dark",
    "Ice",
    "Neutral",
    "Plasma",
    "Buff",

    "MagicalPenetration",
    "PhysicalPenetration",
    "PsychicPenetration",
    "FlamePenetration",
    "HydroPenetration",
    "GalePenetration",
    "TerraPenetration",
    "LightPenetration",
    "StormPenetration",
    "DarkPenetration",
    "IcePenetration",
    "NeutralPenetration",
    "PlasmaPenetration",

    "DoTDuration",
    "DoTCrit",
    "DOTSpread",

    "BaseYenGain",
    "YenOnHit",
    "BountyMark",
    "StatAnvilBonus",
    "AbilityCooldown",

    "SummonHealth",
    "SummonHealthToDamage",
    "SummonDeathExplosion",
    "SummonCritChance",
    "SummonCritDamage",

    "BuffBonusDamage",
    "BuffBonusRange",
    "BuffBonusCritChance",

    "FollowUpDamage",
    "VoltraakFollowUp",
    "FollowUpBatSummon",
    "FollowUpSelfBuff",

    "PayloadHealth",
    "PayloadSpeed",
    "PayloadEXP",
    "TurretMissile"
}
Constants.StatDisplayNames = {
    Damage = "Damage",
    AttackSpeed = "Attack Speed",

    SPA = "SPA",
    Range = "Range",
    CritChance = "Critical Chance",
    CritDamage = "Critical Damage",

    TotalTakedowns = "Total Takedowns",
    TotalTime = "Clear Time",
    TotalKills = "Total Kills",
    TotalDamage = "Total Damage",
    TotalYen = "Total Yen",
    TotalFarmYen = "Yen Generated",
    TotalCost = "Total Cost",
    TotalTeamCost = "Total Cost",

    UpgradeCost = "Upgrade Cost",
    PlacementCost = "Placement Cost",
    CostEfficiency = "Cost Efficiency",
    UpgradeCostEfficiency = "Upgrade Cost Efficiency",
    PlacementCostEfficiency = "Placement Cost Efficiency",
    TotalCostEfficiency = "Total Cost Efficiency",
    TeamCostEfficiency = "Cost Efficiency",
    TeamDPS = "Team DPS",

    SkillDisplayName = "Attack",
    SkillDuration = "Attack Time",
    SkillTicks = "Hit Count",
    PlacementLimit = "Max Placements",
    HitboxType = "AoE Type",
    HitboxSize = "AoE Size",
    GameDPS = "Live DPS",
    DPS = "Attack DPS",

    Magical = "Magical DMG Dealt",
    Physical = "Physical DMG Dealt",
    Psychic = "Psychic DMG Dealt",

    FollowUpDamage = "Follow-Up Damage",
    VoltraakFollowUp = "Extra Follow-Up",
    FollowUpBatSummon = "Follow-Up Bat Summon",
    FollowUpSelfBuff = "Follow-Up Self Buff",

    SummonHealth = "Summon Health",
    SummonDamage = "Summon Damage",
    SummonHealthToDamage = "Summon Health to Damage",
    SummonDeathExplosion = "Summon Death Explosion",
    SummonCritChance = "Summon Crit Chance",
    SummonCritDamage = "Summon Crit Damage",

    DoTDamage = "DoT DMG Dealt",
    DoTDuration = "DoT Duration",
    DoTCrit = "DoT Crit Chance",
    DOTSpread = "DoT Spread Chance",

    ElementDamage = "Element Damage",
    ArchetypeDamage = "Archetype Damage",
    Flame = "Flame DMG Dealt",
    Hydro = "Hydro DMG Dealt",
    Gale = "Gale DMG Dealt",
    Terra = "Terra DMG Dealt",
    Light = "Light DMG Dealt",
    Storm = "Storm DMG Dealt",
    Dark = "Dark DMG Dealt",
    Ice = "Ice DMG Dealt",
    Neutral = "Neutral DMG Dealt",
    Plasma = "Plasma DMG Dealt",
    Farm = "Yen Generated",
    Buff = "Buff Strength",
    BuffBonusDamage = "Buff Bonus Damage",
    BuffBonusRange = "Buff Bonus Range",
    BuffBonusCritChance = "Buff Bonus Crit Chance",

    MagicalPenetration = "Magical Penetration",
    PhysicalPenetration = "Physical Penetration",
    PsychicPenetration = "Psychic Penetration",
    FlamePenetration = "Flame Penetration",
    HydroPenetration = "Hydro Penetration",
    GalePenetration = "Gale Penetration",
    TerraPenetration = "Terra Penetration",
    LightPenetration = "Light Penetration",
    StormPenetration = "Storm Penetration",
    DarkPenetration = "Dark Penetration",
    IcePenetration = "Ice Penetration",
    NeutralPenetration = "Neutral Penetration",
    PlasmaPenetration = "Plasma Penetration",

    BaseYenGain = "Base Yen Gain",
    YenOnHit = "Yen On Hit",
    BountyMark = "Bounty Mark",
    StatAnvilBonus = "Stat Anvil Bonus",
    AbilityCooldown = "Ability Cooldown",

    ClearCount = "Total Clears",
    ClearTime = "Fastest Clear",
    FastestTime = "Fastest Clear",
    HighestWave = "Highest Wave",
    ObtainedAt = "Obtained At",

    TotalPlaytime = "Total Playtime",
    TotalEliminations = "Total Eliminations",
    GamesPlayed = "Games Played",
    GamesWon = "Games Won",
    TraitsRerolled = "Traits Rerolled",
    GemsSpent = "Gems Spent",
    HighestInfWave = "Highest Infinite Wave",

    -- Stage Info
    MatchesPlayed = "Matches Played",
    MatchesWon = "Matches Won",
    MatchesLost = "Matches Lost",
    SessionTime = "Session Time",
    GameTime = "Game Time",
    TimeMultiplier = "TimeMultiplier",

    StageDropChance = "Reward Chance",

    -- Expeditions
    SecondsPerFuel = "Seconds Per Fuel",
    RewardsPerFuel = "Rewards Per Fuel",
    ExpRate = "Exp Rate",
    TimePerTick = "Time per Tick",
    WorthinessRate = "Worthiness Rate",
    MaxUnits = "Max Units",
    ExtraBrokenEquipmentChance = "Chance for Random Sprite on Scrap",

    YenGeneration = "Yen Generation",
    BonusMatchRewards = "Bonus Match Rewards",
    EXPMultiplier = "EXP Multiplier",
    PayloadHealth = "Payload Health",
    PayloadSpeed = "Payload Speed",
    PayloadEXP = "Payload EXP",
    TurretMissile = "Turret Missile",

    -- Fishing
    LureSpeed = "Lure Time",
    ControlZoneSize = "Control Zone",
    MovementFrequency = "Movement Frequency",

    -- Eclipse
    HalfDamageFinalBoss = "Half Damage during Final Boss"
}
Constants.StatSuffixes = {
    SPA = "s",
    CritChance = "%",
    CritDamage = "%",
    DoTDamage = "%",
    SummonDamage = "%",
    Worthiness = "%",
    DPS = "/s",
    GameDPS = "/s",

    TotalYen = Constants.Yen,
    TotalFarmYen = Constants.Yen,

    Scaling = "x",
    Duration = "s",
    AttackTime = "s",

    TimeMultiplier = "x",

    -- Expeditions
    SecondsPerFuel = "s",
    TimePerTick = "s",
    WorthinessRate = "%",
    ExtraBrokenEquipmentChance = "%",

    BaseYenGain = "%",
    AbilityCooldown = "%",
    DoTCrit = "%",
    DOTSpread = "%",
    SummonHealth = "%",
    SummonHealthToDamage = "%",
    SummonDeathExplosion = "%",
    SummonCritChance = "%",
    SummonCritDamage = "%",
    BuffBonusDamage = "%",
    BuffBonusRange = "%",
    BuffBonusCritChance = "%",
    FollowUpDamage = "%",
    VoltraakFollowUp = "%",
    FollowUpSelfBuff = "%",
    Neutral = "%",
    NeutralPenetration = "%",
    Plasma = "%",
    PlasmaPenetration = "%",
    Dark = "%",
    DarkPenetration = "%",
    Storm = "%",
    StormPenetration = "%",
    Light = "%",
    LightPenetration = "%",
    Terra = "%",
    TerraPenetration = "%",
    Gale = "%",
    GalePenetration = "%",
    Hydro = "%",
    HydroPenetration = "%",
    Flame = "%",
    FlamePenetration = "%",
    PayloadSpeed = "%",
    TurretDamage = "%",
    PayloadEXP = "%"
}
Constants.StatPrefixes = {
    Farm = Constants.Yen,
    TotalCost = Constants.Yen,
    TotalTeamCost = Constants.Yen,
    UpgradeCost = Constants.Yen,
    PlacementCost = Constants.Yen
}
Constants.StatFormatters = {
    Default = "formatNumber",
    TotalPlaytime = "formatTimeHMS",
    FastestTime = "formatTimeHMS",
    SessionTime = "formatTimeHMS",
    GameTime = "formatTimeHMS",
    PlayerPlaytime = "formatTimeHMS"
}
Constants.StatLayoutOrders = {
    Damage = -100,
    Range = -90,
    SPA = -80,
    Farm = -70,
    CritChance = -60,
    CritDamage = -50
}

Constants.MenuDisplayNames = {
    UnitInventory = "Units",
    ItemInventory = "Items",

    StatTransfer = "Stat Transfer",
    StatReroll = "Stat Reroll",
    TraitReroll = "Trait Reroll",
    Crafting = "Crafting",
    Evolve = "Evolve",

    LevelMilestones = "Level Milestones",
    ShinyTransfer = "Shiny Transfer",
    UnitAscension = "Unit Ascension",
    FishingRod = "Toggle Fishing Rod"
}

Constants.Plural = {
    Equipment = "Equipment"
}
Constants.QuestGradients = {
    Daily = Colors.Gradients.BrightBlue,
    Weekly = Colors.Gradients.BrightPurple,
    Story = Colors.Gradients.BrightYellow,
    Infinite = Colors.Gradients.Cyan,
    Expedition = Colors.Gradients.Green,
    Expedition_Weekly = Colors.Gradients.Green,
    Default = Colors.Gradients.Quests
}
Constants.GamemodeGradients = {
    FourthGate = Colors.Gradients.FourthGate,
    SoulFurnace = Colors.Gradients.SoulFurnace,
    HalloweenTrick = Colors.Gradients.HalloweenTrick,
    Story = Colors.Gradients.Story,
    Infinite = Colors.Gradients.Green,
    Mastery = Colors.Gradients.Purple,
    Raid = Colors.Gradients.Raid,
    Challenge = Colors.Gradients.BrightYellow,
    Tournament = Colors.Gradients.Legendary,
    GlobalTournament = Colors.Gradients.FireGradient,
    CreatorSpotlight = Colors.Gradients.Pink,
    Sandbox = Colors.Gradients.Purple,
    VillainInvasion = Colors.Gradients.BrightRed,
    Trial = Colors.Gradients.Quests,
    TowerOfGod = Colors.Gradients.Godly,
    Expedition = Colors.Gradients.Cyan,
    Portal = Colors.Gradients.Portal,
    EclipseEvent = Colors.Gradients.EclipseOrange,
    GoldenHourEvent = Colors.Gradients.BrightYellow,
    InfernalCult = Colors.Gradients.SolidWhite,
    BossRush = Colors.Gradients.EclipseCorruption,
    CthulhuEvent = Colors.Gradients.Cthulhu,
    Default = Colors.Gradients.Story
}
Constants.GamemodeDisplayNames = {
    FourthGate = "4th Gate",
    SoulFurnace = "Soul Furnace",
    HalloweenTrick = "Halloween Trick",
    Trial = "Unit Trial",
    GlobalTournament = "Global Tournament",
    VillainInvasion = "Villain Invasion",
    CreatorSpotlight = "Creator Spotlight",
    TowerOfGod = "Tower",
    EclipseEvent = "Eclipsed Infinite",
    GoldenHourEvent = "Golden Hour",
    InfernalCult = "Infernal Cult",
    BossRush = "Boss Rush",
    CthulhuEvent = "World Boss"
}
Constants.ModifierGradients = {
    -- Game Modifiers
    Resistance = Colors.Gradients.Blue,
    NoFarms = Colors.Gradients.BrightRed,
    Mirror = Colors.Gradients.Cyan,
    UpgradeCap = Colors.Gradients.BrightYellow,
    ShortRange = Colors.Gradients.BrightPurple,
    Speedy = Colors.Gradients.BrightBlue,
    BossWaves = Colors.Gradients.Nightmare,
    Traitless = Colors.Gradients.Celestial,
    Shielded = ColorSequence.new(Colors.ShieldBrightBlue, Colors.ShieldBlue),
    Default = Colors.Gradients.White
}

Constants.StatColors = {
    Default = Colors.White,
    Level = Colors.LevelStat,
    Power = Colors.PowerStat,
    DPS = Colors.DamageStat,
    GameDPS = Colors.DamageStat,
    Damage = Colors.DamageStat,
    Range = Colors.RangeStat,
    SPA = Colors.SPAStat,
    AttackSpeed = Colors.SPAStat,
    CritChance = Colors.PowerStat,
    CritDamage = Colors.PowerStat,
    Farm = Colors.FarmStat
}
Constants.StatIcons = {
    Level = Images.StatIcons.Level,
    Power = Images.StatIcons.Power,
    DPS = Images.StatIcons.Damage,
    GameDPS = Images.StatIcons.Damage,
    DIR = Images.StatIcons.Damage,
    Damage = Images.StatIcons.Damage,
    Farm = Images.StatIcons.Yen,
    Range = Images.StatIcons.Range,
    CritChance = Images.StatIcons.CritChance,
    CritDamage = Images.StatIcons.CritDamage,
    SPA = Images.StatIcons.SPA,
    AttackSpeed = Images.StatIcons.SPA
}
Constants.StatAbbreviations = {
    Level = "LVL",
    Power = "PWR",
    DPS = "DPS",
    Damage = "DMG",
    Range = "RNG",
    SPA = "SPA",
    CritChance = "CRT",
    CritDamage = "CDMG",
    Farm = "YEN"
}
Constants.NegativeStats = {
    SPA = true
}

Constants.CategoryDisplayNames = {}

Constants.KeybindShortNames = {
    PlaceGameUnit = "Place",
    PlaceGamePhantom = "Queue",
    CancelUnitPlacement = "Cancel",
    RotateUnit = "Rotate",
    QuickPlacement = "Quick Place"
}
Constants.KeybindDisplayNames = {
    -- Changeable
    PlaceGameUnit = "Place Unit",
    PlaceGamePhantom = "Place Phantom Unit",
    QuickPlacement = "Quick Placement",
    CancelUnitPlacement = "Cancel Unit Placement",
    ChangeGameUnitPriority = "Change Unit Targeting",
    RotateUnit = "Rotate Unit",
    SellGameUnit = "Sell Unit",
    TogglePlay = "Toggle Play Menu",
    ToggleQuests = "Toggle Quests Menu",
    ToggleAreas = "Toggle Areas Menu",
    ToggleItemInventory = "Toggle Item Inventory",
    ToggleUnitInventory = "Toggle Unit Inventory",
    ToggleUnitManager = "Toggle Unit Manager",
    ToggleStageInfo = "Toggle Stage Info",
    UpgradeGameUnit = "Upgrade Unit",
    AutoUpgradeGameUnit = "Auto Upgrade Unit",
    ToggleAutoSkipWaves = "Toggle Auto Skip Waves",
    ToggleAutoUpgradeOnPlacement = "Toggle Auto-Upgrade Placed Units",
    InteractPrompt = "Interact Prompt",
    ToggleShiftLock = "Toggle Shift Lock",
    ToggleEmoteWheel = "Toggle Emote Wheel",
    ToggleMountWheel = "Toggle Mount Wheel",

    -- Unchangeable
    DisplayUnitRotateLeft = "Rotate Left",
    DisplayUnitRotateRight = "Rotate Right",
    DisplayUnitSettings = "Display Settings"
}
Constants.InputDisplayNames = {
    MouseLeftButton = "Left Mouse Button",
    LeftShift = "Left Shift",
    RightShift = "Right Shift",
    LeftControl = "Left Control",
    RightControl = "Right Control",
    Unknown = "?",

    -- Console
    ButtonX = "X",
    ButtonY = "Y",
    ButtonA = "A",
    ButtonB = "B",
    ButtonR1 = "R1",
    ButtonL1 = "L1",
    ButtonR2 = "R2",
    ButtonL2 = "L2",
    ButtonR3 = "R Stick ⇩",
    ButtonL3 = "L Stick ⇩",

    ButtonStart = "Start",
    ButtonSelect = "Select",
    DPadLeft = "D-Pad ←",
    DPadRight = "D-Pad →",
    DPadUp = "D-Pad ↑",
    DPadDown = "D-Pad ↓",

    Thumbstick1 = "L Stick",
    Thumbstick2 = "R Stick",
    Thumbstick1Up = "L Stick ↑",
    Thumbstick1Down = "L Stick ↓",
    Thumbstick1Left = "L Stick ←",
    Thumbstick1Right = "L Stick →",
    Thumbstick2Up = "R Stick ↑",
    Thumbstick2Down = "R Stick ↓",
    Thumbstick2Left = "R Stick ←",
    Thumbstick2Right = "R Stick →"
}
Constants.InputShortNames = {
    LeftShift = "L Shift",
    RightShift = "R Shift",
    LeftControl = "L Control",
    RightControl = "R Control",
    Unknown = "?",

    -- Console
    ButtonX = "X",
    ButtonY = "Y",
    ButtonA = "A",
    ButtonB = "B",
    ButtonR1 = "R1",
    ButtonL1 = "L1",
    ButtonR2 = "R2",
    ButtonL2 = "L2",
    ButtonR3 = "RS⇩",
    ButtonL3 = "LS⇩",

    ButtonStart = "STRT",
    ButtonSelect = "SEL",
    DPadLeft = "DP←",
    DPadRight = "DP→",
    DPadUp = "DP↑",
    DPadDown = "DP↓",

    Thumbstick1 = "LS",
    Thumbstick2 = "RS",
    Thumbstick1Up = "LS↑",
    Thumbstick1Down = "LS↓",
    Thumbstick1Left = "LS←",
    Thumbstick1Right = "LS→",
    Thumbstick2Up = "RS↑",
    Thumbstick2Down = "RS↓",
    Thumbstick2Left = "RS←",
    Thumbstick2Right = "RS→"
}

return Constants
