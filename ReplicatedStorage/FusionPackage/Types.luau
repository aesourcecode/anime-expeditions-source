local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Package = script:FindFirstAncestor("FusionPackage")
local Fusion = require("@packages/Fusion")

local MockItemInfo = require(Package.Dependencies.Mock.MockItems.Gem)
local MockUnitInfo = require(Package.Dependencies.Mock.MockUnits.Hinata)

-- Imports
local Types = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Types"))
export type PlayerData = Types.PlayerData
export type UnitData = Types.UnitData
export type QuestInfo = Types.QuestInfo
export type QuestData = Types.QuestData
export type ObjectiveInfo = Types.ObjectiveInfo

export type Traits = typeof(require(Package.Dependencies.Mock.MockTraits))
export type Elements = { [string]: typeof(require(Package.Dependencies.Mock.MockElements.Dark)) }

export type UnitID = string
export type UnitName = string
export type UnitStat = "Damage" | "Range" | "SPA" | "Farm"
export type TargetPriority = "First" | "Last" | "Closest" | "Strongest" | "Weakest" | "None"
export type UnitInfo = typeof(MockUnitInfo)
export type UpgradeInfo = typeof(MockUnitInfo.UpgradeInfo)
export type UpgradeStats = typeof(MockUnitInfo.UpgradeInfo[0])
export type Units = { [UnitName]: UnitInfo }

export type PlayerUnitData = {
    [UnitID]: UnitData
}

export type ItemName = string
export type ItemInfo = typeof(MockItemInfo)
export type Items = { [ItemName]: ItemInfo }

-- Quests
export type QuestArrayEntry = {
    Category: string,
    Quest: string,
    Claimable: boolean,
    Completed: boolean,
    Claimed: boolean,
    Info: QuestInfo
}
export type CategoryData = {
    Completed: boolean,
    Claimed: boolean,

    Quests: {
        [string]: QuestData
    }
}
export type ObjectiveData = {
    [string]: number
}

export type ItemData = {
    Amount: number
}
export type PlayerItemData = {
    [ItemName]: ItemData
}

export type ProductName = string
export type Products = { [ProductName]: {} }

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

export type StatPotential = string
export type StatPotentialInfo = {
    Chance: number,
    Multiplier: { number }
}
export type Stats = {
    [StatPotential]: StatPotentialInfo
}

export type MapName = string
export type MapInfo = {
    DisplayName: string,
    MapType: string,
    ProgressionIndex: number,
    PreviewImage: string,

    Difficulties: { string },

    Acts: { [string]: {} },
    ActProgression: { [number]: string }
}
export type Maps = {
    MapData: {
        [string]: {
            [MapName]: MapInfo
        }
    }
}
export type RewardEntry = {
    Asset: string, -- asset key ("Hinata")
    Amount: number?, -- amount to give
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
    Extra: {}?, -- extra data to pass e.g { Shiny = true }
    ChanceMultiplier: number?, -- percent
    AmountMultiplier: number?, -- percent
    IsSpecial: boolean? -- bypasses inv limit
}
export type RequirementInfo = {
    Asset: string,
    Amount: number?,
    RequiredData: Types.RequiredData?,
    [string]: any
}

export type StatusEffect = string
export type StatusEffectInfo = {
    DisplayName: string,
    Icon: string,
    Gradient: ColorSequence,

    Scaling: number,
    Ticks: number,
    Duration: number
}
export type StatusEffects = {
    [StatusEffect]: StatusEffectInfo
}

export type DamageType = {
    Gradient: ColorSequence
}
export type DamageTypes = {}

export type QueueData = {
    MapName: string,
    ActName: string,
    Difficulty: string,
    Gamemode: string,
    ExtraData: {}
}
export type PartyData = {
    Type: string?,
    Leader: Player,
    Players: { Player },
    QueueData: QueueData?
}

export type StageDrop = {
    Gamemode: string?,
    Map: string?,
    Act: string?,
    Difficulty: string?,

    Asset: string,
    Amount: number?,
    Chance: number?
}
export type StageDrops = {
    Entries: { StageDrop },

    GetDrops: (
        self: StageDrops,
        gamemode: string,
        mapName: string?,
        actName: string?,
        difficulty: string?
    ) -> { StageDrop }
}

export type AFKMilestone = {
    Playtime: number,
    Milestones: {
        [string]: {
            Completed: boolean
        }
    }
}

export type AFKData = {
    SelectedMap: string?,
    SelectedAct: string?,
    MilestoneData: {
        [string]: AFKMilestone?
    }
}

export type Dependencies = {
    PlayerData: Fusion.Value<PlayerData>,
    BannerData: Fusion.Value<BannerDataState>,
    GameUnits: Fusion.Value<{}>,
    GameState: Fusion.Value<{}>,
    GamePlayerState: Fusion.Value<{
        Yen: number,
        PlacementCounts: {
            [UnitName]: number
        }
    }>,

    HoveringInstance: Fusion.Value<Instance?>,
    SelectedInstance: Fusion.Value<Instance?>,
    PartyData: Fusion.Value<PartyData?>,

    Items: Fusion.Value<Items>,
    Units: Fusion.Value<Units>,
    Traits: Fusion.Value<Traits>,
    Elements: Fusion.Value<Elements>,
    StatusEffects: Fusion.Value<StatusEffects>,
    Stats: {},
    Maps: Maps,
    StageDrops: Fusion.Value<StageDrops>,
    Products: Products
}

export type DialogueBlockContent = {
    Name: string?,
    Unit: string?,
    Username: string?,
    Dialogue: (string | DialogueBlock | { string | DialogueBlock })?,
    Actions: { string | () -> () }?,
    Choices: { ChoiceBlock }?,
    Back: number?,
    Auto: number?
}
export type DialogueBlock = DialogueBlockContent | (() -> DialogueBlockContent)
export type ChoiceBlock = DialogueBlock & { Choice: string, Color: (Color3 | ColorSequence)? }

export type MeterData = {
    Value: number?,
    MaxValue: number,
    MinValue: number?,
    DisplayName: string?,
    Formatting: ("Format" | "Convert")?,
    Suffix: string?,
    Hidden: boolean?,

    -- Styling
    FillColor: (string | Color3)?,
    FillGradient: (string | ColorSequence)?,
    NegativeFillGradient: (string | ColorSequence)?,
    Theme: string?,
    TooltipTitle: string?,
    TooltipDescription: string?
}

return true
