local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Assets = ReplicatedStorage:WaitForChild("Assets")
local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Images = require(FusionPackage:WaitForChild("Images"))
local Maid = require("@packages/Maid")
local TimeManager = require(Shared:WaitForChild("TimeManager"))

local ItemInfo = require(Assets:WaitForChild("Items"):WaitForChild("Gem"))
local UnitInfo = require(Assets:WaitForChild("Units"):WaitForChild("GooseUnit"))

export type AssetInfo = {
    Asset: string,
    Type: string,
    SubType: string,
    DisplayName: string?,
    Description: string?,
    Gradient: ColorSequence?,
    Icon: string?,
    IconShine: string?,
    Tradable: boolean?,
    Unobtainable: boolean?,
    Unit: string?,
    Update: number?,
    Hidden: boolean?
}
export type AssetData = {
    Asset: UnitName
}

export type TraitID = string
export type TraitInfo = typeof(require(Shared.Information:WaitForChild("Traits"):WaitForChild("Aethereal")))
export type Traits = { [TraitID]: TraitInfo }

export type ElementInfo = typeof(require(Shared.Information:WaitForChild("Elements"):WaitForChild("Dark")))
export type Elements = { [string]: ElementInfo }

export type StatusEffectInfo = typeof(require(Shared.Information:WaitForChild("StatusEffects"):WaitForChild("Stun")))

export type UUID = string
export type AssetID = string
export type AssetName = string
export type SkinID = AssetID
export type PayloadID = AssetID
export type FishingRodID = AssetID
export type UnitID = AssetID
export type EquipmentID = AssetID
export type AccessoryID = AssetID

export type TargetPriority = "First" | "Last" | "Closest" | "Strongest" | "Weakest" | "None"
export type UnitInfo = typeof(UnitInfo)
export type UpgradeInfo = typeof(UnitInfo.UpgradeInfo)
export type UpgradeStats = typeof(UnitInfo.UpgradeInfo[0])
export type UnitName = string

export type UnitStat = "Cost" | "Damage" | "Range" | "SPA" | "HitboxSize" | "CritChance" | "CritDamage"
export type UnitStats = {
    [UnitStat]: number?
}

export type Units = { [UnitName]: UnitInfo }
export type PotionData = {
    RemainingTime: number?,
    Stacks: number?
}
export type StatName = string
export type StatPotentialInfo = {
    Chance: number,
    Multiplier: { number }
}
export type StatPotentialData = {
    Potential: "F" | "C-" | "C" | "C+" | "B-" | "B" | "B+" | "A-" | "A" | "A+" | "S" | "SS" | "SSS" | "Z",
    Range: number
}
export type Stats = {
    [StatName]: StatPotentialInfo
}
export type PlayerUnitData = {
    [UnitID]: UnitData
}
export type UnitData = {
    Asset: UnitName,
    Shiny: boolean,
    Level: number,
    EXP: number,

    Trait: TraitID?,
    SubTrait: TraitID?,

    Ascension: number?,
    FusionStar: number?,
    ForceLocked: boolean?,

    StatPotential: {
        Damage: StatPotentialData,
        SPA: StatPotentialData,
        Range: StatPotentialData
    },

    Equipment: {
        [string]: EquipmentID
    },

    Equipped: boolean?,
    HotbarSlot: number?,

    Skin: AssetID?,
    Accessory: AssetID?,

    ObtainedAt: number,
    OriginalOwner: number?,

    TotalTakedowns: number?,
    Worthiness: number?,
    TraitPity: {
        [string]: number
    }?
}
export type EquipmentStatData = {
    [number]: {
        Type: number,
        Value: number
    }
}
export type EquipmentPassiveData = {
    [number]: {
        Type: number,
        Value: number
    }
}
export type EquipmentAbilityData = {
    [number]: {
        Type: number,
        Value: number
    }
}
export type EquipmentData = {
    Asset: string,
    Equipped: UnitID?,

    Stats: EquipmentStatData,
    Passives: EquipmentPassiveData,
    Abilities: EquipmentAbilityData,

    Locked: boolean?,
    Favorited: number?
}
export type RewardEntry = {
    Asset: string, -- asset key ("Hinata")
    Amount: number? | { [number]: number }?, -- amount to give
    Chance: number?, -- percent
    DailyCap: number?,
    DailyCapReplacement: string?,
    DailyCapDisplay: {
        Asset: string,
        Limit: number,
        Progress: number,
        Replacement: string?,
        ResetAt: number
    }?,
    Data: {}?, -- extra data to pass e.g { Shiny = true }
    ChanceMultiplier: number?, -- percent
    AmountMultiplier: number? -- percent
}

export type RewardSource = {
    SourceType: string?,
    SourceSku: string?
}
export type ItemName = string
export type ItemInfo = typeof(ItemInfo)
export type Items = { [ItemName]: ItemInfo }

export type EnemyDebuffType = "Speed" | "Damage"
export type BuffType = "Add" | "Multiply"

export type BracketData = {
    [string]: { -- Season number but as a string
        BracketName: string,
        HighestScore: number
    }
}

export type ItemData = {
    Amount: number
}
export type PlayerItemData = {
    [ItemName]: ItemData
}

export type PlayerData = {
    LastLogin: number,
    UnitData: PlayerUnitData,
    ItemData: PlayerItemData
}

export type ProductName = string
export type Products = { [ProductName]: {} }

-- Obtainments
export type ShopObtainment = {
    Type: "Shop",
    Shop: string,
    Currency: string,
    Price: number?
}

export type GameDropObtainment = {
    Type: "GameDrop",
    Chance: number,
    Amount: number?,
    Pity: number?,

    Gamemode: string,
    ActName: string?,
    MapName: string?,
    ChallengeType: string?
}
export type EnemyDropObtainment = {
    Type: "EnemyDrop",
    EnemyName: string,

    Chance: number,
    Amount: number?,
    Pity: number?,

    Gamemode: string,
    ActName: string?,
    MapName: string?,
    ChallengeType: string?
}

export type BannerObtainment = {
    Type: "Banner",
    Banner: string,
    Chance: number
}

export type EvolutionObtainment = {
    Type: "Evolution",
    UnitName: string
}

export type CraftingObtainment = {
    Type: "Crafting",
    Recipe: {
        [number]: {
            Asset: string,
            Amount: number
        }
    }
}

export type TournamentObtainment = {
    Type: "Tournament",
    Tournament: string,
    Season: number
}

export type IndexObtainment = {
    Type: "Index"
}

export type QuestObtainment = {
    Type: "Quest",
    Category: string,
    QuestName: string,
    Amount: number
}

export type EventQuestObtainment = {
    Type: "EventQuest",
    Event: string
}

-- this is useless, maybe & them all
export type AssetObtainments = {
    [number]: ShopObtainment
        & GameDropObtainment
        & BannerObtainment
        & EvolutionObtainment
        & CraftingObtainment
        & TournamentObtainment
        & IndexObtainment
        & EnemyDropObtainment
}

export type Rarity = string
export type BannerID = string
export type BannerRates = {
    [Rarity]: {
        Chance: number,
        Amount: number
    }
}
export type BannerInfo = {
    Currency: string,
    Cost: number,
    RefreshTime: number,
    LayoutOrder: number,

    Rates: BannerRates,
    Pity: {
        [Rarity]: number
    },
    FeaturedRarity: {
        [Rarity]: true
    }
}
export type BannerUnits = {
    [Rarity]: {
        [number]: {
            Unit: UnitName,
            Chance: number
        }
    }
}

export type CategoryData = {
    Completed: boolean,
    Claimed: boolean,
    ResetKey: number,

    Quests: {
        [string]: QuestData
    }
}
export type QuestData = {
    Completed: boolean,
    Claimed: boolean?,
    ClaimedAt: number?,
    Pinned: number?,
    LayoutOrder: number?,

    ObjectiveProgress: {
        [string]: ObjectiveData
    }
}
export type ObjectiveData = {
    [string]: number
}

--[[
DailyQuest1 = { DisplayName = "Quest Name 3", Repeatable = false,

        Objectives = {
            Random1 = {
                Type = "FinishMap",
                Description = "Complete Act 1 of Dressrosa (Story)",

                Goal = 1,
                Conditions = {
                    {CheckType = "Equals", Value = "Story", ValueName = "Gamemode"},
                    {CheckType = "Equals", Value = "Dressrosa", ValueName = "MapName"},

                    --{CheckType = "Equals", Value = "Act 1", ValueName = "ActName"},
                    {CheckType = "Equals", Value = 1, ValueName = "ActNum"},

                    {CheckType = "AtMost", Value = 5, ValueName = "Players"},
                    {CheckType = "AtLeast", Value = 2, ValueName = "Players"},
                }
            },
        },

        Rewards = {
            { Asset = "Gold", Amount = 100 },
            { Asset = "Luffy" },
        },
    },
]]

export type QuestCheckType = "Equals" | "NotEquals" | "AtLeast" | "AtMost" | "AnyOf" | "AllOf" | "KeyEquals"
export type QuestCondition = {
    CheckType: QuestCheckType,
    Value: any,
    ValueName: string
}
export type QuestConditionArray = { QuestCondition }

export type ObjectiveId = string
export type QuestId = string

export type ObjectiveInfo = {
    Type: string,
    Description: string,
    Goal: number,
    Conditions: QuestConditionArray?
}

export type ObjectivesInfo = {
    [ObjectiveId]: ObjectiveInfo
}

export type QuestsReward = {
    Asset: string,
    Amount: number?
}

export type RequiredData = { [string]: any }
export type RequirementInfo = {
    Asset: string,
    Amount: number?,
    RequiredData: RequiredData?,
    [string]: any
}
export type Recipe = { Amount: number?, Requirements: { RequirementInfo }? }

export type QuestInfo = {
    DisplayName: string,
    Description: string?,
    Repeatable: boolean,
    Objectives: ObjectivesInfo,
    Rewards: { QuestsReward }
}

export type BannerModelParams = {
    ViewportPosition: UDim2?,
    LabelPosition: UDim2?,
    CameraDistance: number,
    CameraRotation: number?,
    CameraOffset: Vector3,
    ZIndex: number,
    Index: number,
    Hidden: boolean?
}
export type BannerStyling = {
    Name: string,
    Description: string,
    Gradient: ColorSequence,
    Models: {
        [Rarity]: {
            [number]: BannerModelParams
        }
    }
}
export type BannerDataState = {
    [BannerID]: {
        BannerKey: BannerID,
        Seed: number,
        BannerInfo: BannerInfo,
        CurrentPool: BannerUnits
    }
}

export type QueueData = {
    MapName: string, -- selected Map
    ActName: string | number, -- selected Act
    Difficulty: string, -- selected Difficulty
    Gamemode: string,
    ChallengeType: string?,
    ChallengeIndex: number?,
    TournamentId: string?,
    PortalID: string?,
    PortalData: {}?,
    PortalOwnerUserId: number?,
    PortalMapName: string?,
    PortalActName: string?,
    PortalGamemode: string?,
    Modifiers: { [string]: any }?,
    Resistances: { [string]: number }?,
    ExtraData: {},

    -- Optional:
    QueueId: string, -- if you want to create a global queue, can force a queueId to easily reference
    QueueDurationBeforeDestroy: number,
    StartDuration: number
}

export type GameClass = {
    Replica: any,
    Settings: any,
    ActData: any,
    MapClass: any,
    TimeManager: TimeManager.Class,

    GameID: string?,
    GlobalGameStartTime: number, -- os.time
    LocalGameStartTime: number, -- time manager time

    LastWaveStartTime: number,
    Result: boolean?,

    Waves: { [number]: any },
    Enemies: { any },
    PlayerGroup: any,
    GamePlayers: { [Player]: any },

    GameStarted: any,
    GameEnded: any,
    WaveStarted: any,
    WaveEnded: any,
    WaveCleared: any,
    WaveSkipAllowed: any,
    BaseHealthChanged: any,
    GamePlayerAdded: any,
    GamePlayerRemoved: any,

    UnitAdded: any,
    UnitRemoved: any,
    EnemyAdded: any,
    EnemyRemoved: any,

    GameMaid: Maid.Class,
    Maid: Maid.Class
}

export type MapScaling = {
    Act: {},
    Map: {},
    Difficulty: {},
    Multiplayer: {},
    WaveJump: {},
    WaveScaling: {},
    BaseHealth: {},
    ModifiersScaling: {}?
}

export type PartyData = {
    Type: string?,
    Leader: Player,
    Players: { Player },
    QueueData: QueueData?
}
export type TeleportData = {
    QueueData: QueueData,
    HostUserId: number,
    AwaitingPlayers: number,
    SessionStats: {}?,
    SessionTime: number?,
    AutoRejoinData: {}?
}

export type MessageProperties = {
    Type: "Default" | "Warning" | "Error" | "Cash",
    Lifetime: number,
    Icon: string?
}

export type UnitDialogueLine = {
    Unit: string?,
    Text: string,
    Mode: ("Timed" | "Action" | "Continue")?,
    Lifetime: number?,
    Ack: string?,
    -- Stacked puts the card above the unit, clear of an open lobby menu.
    Placement: "Stacked"?
}

export type UnitStatusEffectInfo = {
    Scaling: number?,
    Duration: number?,
    Ticks: number?,
    Cooldown: number?,
    Tags: { [number]: string? }
}

export type UnitAttackType = "Default" | "Nuke" | "FollowUp" | "Zone" | "Extra" | "StatusEffect" | "Ability"

export type ExtraElement = {
    Element: string,
    IgnoresResistanceModifier: boolean?
}

export type DamageInfo = {
    Damage: number,
    DecayedDamage: number?,
    InitialDamage: number,
    IsCrit: boolean?,
    Tick: number?,
    TotalTicks: number?,
    HitboxType: string?,
    HitboxTypes: { [string]: string }?, -- [enemyId] = hitbox type that caught it, from ExtraHitboxes
    SkillName: string,

    AttackId: string,
    AttackType: UnitAttackType,

    ShieldDamage: number?,
    ShieldBypass: number?,
    IgnoreShield: boolean?, -- damages health even while the enemy has a shield, which stays intact
    DamageType: string?,
    TrueDamage: boolean?,
    IgnoreResistanceModifier: boolean?,
    -- goes past enemy modifiers: Bulwark, damage reductions, overhealth (left intact) and
    -- untargetability from Veil/Burrowing
    IgnoreModifiers: boolean?,
    Enemy: any,

    Unit: any,
    Element: string?,
    ExtraElements: { ExtraElement }?,
    Archetype: string?,

    Source: UnitID?,
    Owner: Player?
}
export type TakenDamageInfo = {
    TakenDamage: number,
    TakenShieldDamage: number,
    TakenOverhealthDamage: number,
    RemainingHealth: number,

    Source: {}?
}

export type StunInfo = {
    StunId: string?,
    Duration: number?,
    Source: any?,
    Reflected: boolean?,
    -- Ignores stun immunity and BeforeStunApplied hooks, and no unit can cleanse it
    Uncleansable: boolean?
}
export type Stunnable = {
    Stun: (self: Stunnable, stunInfo: StunInfo) -> (),
    [any]: any
}

export type UnitVFXInfo = {
    VFXName: string?,
    SkillName: string?,
    UnitAttackCFrame: CFrame?,
    TargetCFrame: CFrame?,
    ExtraTargetCFrames: { CFrame }?,
    TargetId: string?,
    AlwaysPlay: boolean?,
    PlaySeparate: boolean?,
    -- Runs on its own client maid, so later attacks/stuns don't cut it. Stop early with
    -- StopVFX(SkillName)
    Persistent: boolean?,
    Duration: number?,
    -- An AllowOverlap attack: plays on its own client maid so the next attack doesn't cut
    -- its effects. A newer attack's VFX stops its animations, so only the latest body
    -- animation shows
    Overlap: boolean?,
    -- This attack's hitbox over the unit's own, when its AttackParams.Buffs grow it (e.g.
    -- 1.5 for +50%)
    HitboxScale: number?
}
export type SkillParameters = UnitVFXInfo & {
    VFXMaid: Maid.Class,
    TimeManager: TimeManager.Class,
    UnitStats: {
        Damage: number?,
        Range: number?,
        SPA: number?
    }
}

export type TutorialPages = {
    [number]: {
        Image: string,
        Text: string
    }
}

export type ExpeditionUnitData = {
    UnitID: UnitID,
    Position: { number }
}
export type ExpeditionBuilding = {
    Upgrade: number,

    Fuel: number?,
    LastCollectionTime: number?,
    Rewards: { RewardEntry }?
}

export type ExpeditionUpgrades = {
    [string]: true
}
export type ExpeditionPurchaseHistory = {
    [ItemName]: number?
}
export type ExpeditionProjects = {
    [string]: {
        Progress: number,
        Active: boolean?,
        Completed: boolean?,
        Pinned: boolean?
    }
}
export type ExpeditionData = {
    Buildings: { ExpeditionBuilding },

    Upgrades: ExpeditionUpgrades,
    Projects: ExpeditionProjects,

    PurchaseHistory: ExpeditionPurchaseHistory,
    ResetKey: number
}

export type DialogueBlockContent = {
    Name: string?,
    Unit: string?,
    Username: string?,
    Dialogue: (string | DialogueBlock | { string | DialogueBlock })?,
    Actions: { string | { Action: string, Arguments: { any }? } | () -> () }?,
    Choices: { ChoiceBlock }?,
    Back: number?,
    Auto: number?
}
export type DialogueBlock = DialogueBlockContent | (() -> DialogueBlockContent)
export type ChoiceBlock = DialogueBlock & { Choice: string, Color: (Color3 | ColorSequence)? }

-- Pseudo types
export type PossibleDifficulty = "Normal" | "Hard" | "Nightmare"
export type PossibleAssetType = "Unit" | "Item"

export type ApplyStatusEffect = {
    StatusEffectName: string,

    AssetName: string,

    MapName: string,
    ActName: string,
    Gamemode: string,
    Difficulty: PossibleDifficulty,

    EnemyModelName: string,
    EnemyName: string,

    EnemyType: string,
    EnemyModifiers: {},
    IsBoss: boolean
}

export type SpendAsset = {
    AssetName: string,
    AssetType: PossibleAssetType
}

export type ObtainAsset = {
    AssetName: string,
    AssetType: PossibleAssetType
}

export type UpgradeUnit = {
    AssetName: string,
    Upgrade: number,
    IsMaxUpgrade: boolean
}

export type FinishMap = {
    MapName: string,
    ActName: string,
    Gamemode: string,
    Difficulty: PossibleDifficulty,

    TotalTime: number,
    IsVictory: boolean,
    PlayerCount: number,

    UnitsEquipment: {
        [string]: {
            [number]: string
        }
    },

    EquippedUnits: {
        [number]: string
    }
}

export type DealDamage = {
    AssetName: string,

    MapName: string,
    ActName: string,
    Gamemode: string,
    Difficulty: PossibleDifficulty,

    EnemyModelName: string,
    EnemyName: string,
    EnemyType: string,
    EnemyModifiers: { string },
    IsBoss: boolean
}

export type Takedowns = {
    AssetName: string,

    MapName: string,
    ActName: string,
    Gamemode: string,
    Difficulty: PossibleDifficulty,

    EnemyModelName: string,
    EnemyName: string,
    EnemyType: string,
    EnemyModifiers: { string },
    IsBoss: boolean
}

export type ClearWave = {
    MapName: string,
    ActName: string,
    Gamemode: string,
    Difficulty: PossibleDifficulty,

    Wave: number,
    IsMaxWave: boolean,
    PlayerCount: number,

    UnitsEquipment: {
        [string]: {
            [number]: string
        }
    },
    EquippedUnits: {
        [number]: string
    }
}

export type Summon = {
    AssetRarity: string,
    AssetName: string,
    AssetType: PossibleAssetType,
    Shiny: boolean
}

export type RollTrait = {
    AssetName: string,
    Trait: string
}

export type RollStat = {
    AssetName: string,
    Stat: string
}

export type DataMessageParams = {
    Type: "SetPlayerData" | string,
    Paths: {}?
}

export type GameRewardPickup = {
    Asset: string?,
    Position: Vector3,
    Range: number?,
    Duration: number?,
    DragSpeed: number?
}

export type GameWarningParameters = {
    Text: string?,
    SubText: string?,
    Label: string?,
    Color: Color3?,
    Icon: keyof<typeof(Images.WarningIcons)>?,
    Duration: number?,
    ShowTimer: boolean?,
    UseOsTime: boolean?,
    PersistAfterGameEnd: boolean?
}

export type ScreenTransitionParameters = {
    Style: ("Default" | "Black")?,
    Duration: number?,
    QueueData: QueueData?,
    Gradient: ColorSequence?
}

export type CardSet = string

export type CardInfo = {
    Id: string,
    Name: string,
    Description: string,
    Rarity: Rarity,
    Stat: string?,
    Type: BuffType?,
    Value: any?,
    Sets: { CardSet }?
}

export type RewardParameters = {
    IgnoreInventoryLimit: boolean?,
    Source: RewardSource?,
    ShinyDisabled: boolean?,
    RollShiny: boolean?
}

export type FishingParameters = {
    Length: number,
    Acceleration: number,
    Speed: number,
    MovementFrequency: number,
    Tracking: number
}

export type FishingState = {
    EquippedRodId: FishingRodID?,
    Stage: "Idle" | "Waiting" | "Reeling" | "Success" | "Fail",
    TimeCasted: number?,
    Parameters: FishingParameters
}

return true
