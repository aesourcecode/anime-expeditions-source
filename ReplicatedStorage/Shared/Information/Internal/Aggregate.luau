--[[

Aggregate

Builds the Information registry using the public module's children and asset templates.
The public facade publishes its completed identity through the initialization resolver.

--]]

const Resolver = require("./Resolver")
Resolver.registerInitializer()
const publicModule = script.Parent.Parent
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local MarketplaceService = game:GetService("MarketplaceService")
local GroupService = game:GetService("GroupService")
local SocialService = game:GetService("SocialService")
local PolicyService = game:GetService("PolicyService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Assets = ReplicatedStorage:WaitForChild("Assets")
local TableUtils = require(Shared:WaitForChild("Utils"):WaitForChild("Table"))
local Utils = require(Shared:WaitForChild("Utils"))
local Colors = require(ReplicatedStorage:WaitForChild("FusionPackage"):WaitForChild("Colors"))
local Images = require(ReplicatedStorage:WaitForChild("FusionPackage"):WaitForChild("Images"))
local FusionConstants = require(ReplicatedStorage:WaitForChild("FusionPackage"):WaitForChild("Constants"))
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))

local Maps = require(publicModule:WaitForChild("Maps"))
local Gamemodes = require(publicModule:WaitForChild("Gamemodes"))
local Quests = require(publicModule:WaitForChild("Quests"))
local Events = require(publicModule:WaitForChild("Events"))
local Status = require(publicModule:WaitForChild("Status"))
local Units = require(publicModule:WaitForChild("Units"))
local Items = require(publicModule:WaitForChild("Items"))
local Skins = require(publicModule:WaitForChild("Skins"))
local Music = require(publicModule:WaitForChild("Music"))
local Products = require(publicModule:WaitForChild("Products"))
local ProductPolicy = require(publicModule.Products.Policy)
local RewardPolicy = require(publicModule.Products.RewardPolicy)
local Elements = require(publicModule:WaitForChild("Elements"))
local Traits = require(publicModule:WaitForChild("Traits"))
local Keybinds = require(publicModule:WaitForChild("Keybinds"))
local Enemies = require(publicModule:WaitForChild("Enemies"))
local EnemyModifiers = require(publicModule:WaitForChild("EnemyModifiers"))
local StatPotential = require(publicModule:WaitForChild("StatPotential"))
local StatusEffects = require(publicModule:WaitForChild("StatusEffects"))
local DamageTypes = require(publicModule:WaitForChild("DamageTypes"))
local EnemyTypes = require(publicModule:WaitForChild("EnemyTypes"))
local Settings = require(publicModule:WaitForChild("Settings"))
local BannerInfo = require(publicModule:WaitForChild("BannerInfo"))
local GuildInfo = require(publicModule:WaitForChild("GuildInfo"))
local MusicInfo = require(publicModule:WaitForChild("MusicInfo"))
local StageDrops = require(publicModule:WaitForChild("StageDrops"))
local Evolutions = require(publicModule:WaitForChild("Evolutions"))
local Equipment = require(publicModule:WaitForChild("Equipment"))
local Passives = require(publicModule:WaitForChild("Passives"))
local Tutorials = require(publicModule:WaitForChild("Tutorials"))
local UnitLevelInfo = require(publicModule:WaitForChild("UnitLevelInfo"))
local PlayerLevelInfo = require(publicModule:WaitForChild("PlayerLevelInfo"))
local Shops = require(publicModule:WaitForChild("Shops"))
local Calendars = require(publicModule:WaitForChild("Calendars"))
local Battlepass = require(publicModule:WaitForChild("Battlepass"))
local Crafting = require(publicModule:WaitForChild("Crafting"))
local LevelMilestones = require(publicModule:WaitForChild("LevelMilestones"))
local TimeInfo = require(publicModule:WaitForChild("TimeInfo"))
local Abilities = require(publicModule:WaitForChild("Abilities"))
local Codes = require(publicModule:WaitForChild("Codes"))
local GameModifiers = require(publicModule:WaitForChild("GameModifiers"))
local Archetypes = require(publicModule:WaitForChild("Archetypes"))
local Fusing = require(publicModule:WaitForChild("Fusing"))
local Emotes = require(publicModule:WaitForChild("Emotes"))
local ChallengeInfo = require(publicModule:WaitForChild("ChallengeInfo"))
const Tournaments = require("./TournamentsCore")
local Titles = require(publicModule:WaitForChild("Titles"))
local ProfileBanners = require(publicModule:WaitForChild("ProfileBanners"))
local Areas = require(publicModule:WaitForChild("Areas"))
local Mounts = require(publicModule:WaitForChild("Mounts"))
local Expeditions = require(publicModule:WaitForChild("Expeditions"))
local EnemyDrops = require(publicModule:WaitForChild("EnemyDrops"))
local Keywords = require(publicModule:WaitForChild("Keywords"))
local IndexRewards = require(publicModule:WaitForChild("IndexRewards"))
local Potions = require(publicModule:WaitForChild("Potions"))
const Ascensions = require("./AscensionsCore")
local UpdateLog = require(publicModule:WaitForChild("UpdateLog"))
const UnitTrials = require("./UnitTrialsCore")
local Payloads = require(publicModule:WaitForChild("Payloads"))
local Accessories = require(publicModule:WaitForChild("Accessories"))
local GameUpgradesInfo = require(publicModule:WaitForChild("GameUpgradesInfo"))
local Config = require(publicModule:WaitForChild("Config"))
local LoadingScreenTips = require(publicModule:WaitForChild("LoadingScreenTips"))
local Messages = require(publicModule:WaitForChild("Messages"))
local Badges = require(publicModule:WaitForChild("Badges"))
local TowerOfGod = require(publicModule:WaitForChild("TowerOfGod"))
local Leaderboards = require(publicModule:WaitForChild("Leaderboards"))
local GameMechanics = require(publicModule:WaitForChild("GameMechanics"))
local AutoPlayUtils = require(publicModule:WaitForChild("AutoPlayUtils"))
local DevHats = require(publicModule:WaitForChild("DevHats"))
local Portals = require(publicModule:WaitForChild("Portals"))
local Rifts = require(publicModule:WaitForChild("Rifts"))
local FishingRods = require(publicModule:WaitForChild("FishingRods"))
local FishingRodInfo = require(publicModule:WaitForChild("FishingRodInfo"))

local isServer = RunService:IsServer()
local isClient = RunService:IsClient()
local isRunning = RunService:IsRunning()
local isClientLiveSyncCompleted = isServer
local Cache = {
    PlayerRoles = {},
    PolicyInfo = {},
    LeaderboardUsersNotAllowed = {}
}

export type EnemyTag = EnemyModifiers.EnemyTag
export type UnitSkillInfo = {
    DelayBeforeAttack: number,
    DelayBetweenTicks: number,
    Ticks: number,

    DelayAfterAttack: number,
    AttackSpeed: number
}

local Information = {}
Information.Assets = {}
Information.SummonableAssets = {}
Information.Maps = Maps
Information.Gamemodes = Gamemodes
Information.Products = Products
Information.Keybinds = Keybinds
Information.Quests = Quests
Information.Events = Events
Information.Status = Status
Information.Units = Units
Information.Items = Items
Information.Skins = Skins
Information.Music = Music
Information.Elements = Elements
Information.Traits = Traits
Information.Enemies = Enemies
Information.EnemyModifiers = EnemyModifiers
Information.StatPotential = StatPotential
Information.StatusEffects = StatusEffects
Information.DamageTypes = DamageTypes
Information.EnemyTypes = EnemyTypes
Information.Settings = Settings
Information.BannerInfo = BannerInfo
Information.GuildInfo = GuildInfo
Information.MusicInfo = MusicInfo
Information.StageDrops = StageDrops
Information.Evolutions = Evolutions
Information.Tutorials = Tutorials
Information.UnitLevelInfo = UnitLevelInfo
Information.PlayerLevelInfo = PlayerLevelInfo
Information.Equipment = Equipment
Information.Passives = Passives
Information.Abilities = Abilities
Information.Expeditions = Expeditions
Information.Shops = Shops
Information.Calendars = Calendars
Information.Battlepass = Battlepass
Information.Crafting = Crafting
Information.Codes = Codes
Information.LevelMilestones = LevelMilestones
Information.TimeInfo = TimeInfo
Information.GameModifiers = GameModifiers
Information.Archetypes = Archetypes
Information.Fusing = Fusing
Information.Emotes = Emotes
Information.ChallengeInfo = ChallengeInfo
Information.Tournaments = Tournaments
Information.Titles = Titles
Information.ProfileBanners = ProfileBanners
Information.Areas = Areas
Information.Mounts = Mounts
Information.EnemyDrops = EnemyDrops
Information.Keywords = Keywords
Information.IndexRewards = IndexRewards
Information.Potions = Potions
Information.Ascensions = Ascensions
Information.UpdateLog = UpdateLog
Information.UnitTrials = UnitTrials
Information.Payloads = Payloads
Information.Accessories = Accessories
Information.GameUpgradesInfo = GameUpgradesInfo
Information.Gradients = Colors.Gradients
Information.Colors = Colors
Information.Images = Images
Information.FusionConstants = FusionConstants
Information.LoadingScreenTips = LoadingScreenTips
Information.Messages = Messages
Information.Badges = Badges
Information.TowerOfGod = TowerOfGod
Information.Leaderboards = Leaderboards
Information.GameMechanics = GameMechanics
Information.AutoPlayUtils = AutoPlayUtils
Information.DevHats = DevHats
Information.Portals = Portals
Information.Rifts = Rifts
Information.FishingRods = FishingRods
Information.FishingRodInfo = FishingRodInfo

Information.GuildDisabled = false
Information.Loaded = false
Information.Update = Config.Values.Update
Information.GroupId = 35929511
Information.TestGameId = 10044309547
Information.DevGameId = 10044309547 -- TODO

Information.PlayerDefaultSpeed = 18
Information.PlayerDefaultJumpPower = 50
Information.MVPMinPlayers = 3
Information.EstTimeOffset = (60 * 60 * 24 * 2) + (60 * 60 * 4)
Information.MaxHotbarCurrencies = 5
Information.MaxYen = 9999999
Information.SandboxUpdateOffset = 1
Information.MaxSafeNumber = 1e14

Information.OrderedDifficulties = {
    "Normal",
    "Hard",
    "Nightmare"
}

Information.PercentageStats = {
    YenGeneration = true,

    CritChance = true,
    CritDamage = true,

    DoTDamage = true,
    Magical = true,
    Physical = true,
    Psychic = true,
    Flame = true,
    Hydro = true,
    Gale = true,
    Terra = true,
    Light = true,
    Storm = true,
    Dark = true,
    Ice = true,
    Neutral = true,
    Buff = true
}

Information.PublicPlayerStats = {
    TotalPlaytime = true,
    TotalTakedowns = true,
    GamesPlayed = true,
    GamesWon = true,
    TraitsRerolled = true,
    GemsSpent = true,
    HighestInfWave = true
}

Information.EquipmentScrapRewards = {
    SpriteLegendary = 1,
    SpriteGrey = 1,
    EquipmentScrap = 3
}

Information.TrustedPlayers = {
    3574345462, -- Goose
    5054253580, -- Doorboy
    1502865070, -- FiveTwo
    107453277, -- Ain
    8716537754 -- FiveTwo ALT
}

Information.CmdrWhitelist = {
    1502865070, -- FiveTwo, need access to handle testers payments
    3574345462, -- Goose
    111573009 -- MrBee
}

Information.WatermarkBlacklist = {
    2770647486, -- Sebby
    1502865070, -- FiveTwo
    389402588, -- Auric
    111573009, -- MrBee
    499741558, -- Yori (goose requested)
    2613564521, -- siteztream (goose requested)
    4958781580, -- GloverIV (goose requested)

    16149503, -- abc123blaine
    1626417015, -- digomendespro
    164130195, -- oreender
    2860087918, -- Mitsuriist
    933127471, -- Vyronicle

    8716537754, -- FiveTwo ALT
    32117919, -- Mike | LeBronIsMySugarplum
    4986071707, -- RealCodeinCowboy, soulless BIL
    5800423592, -- Freckliled, soulless request idk who
    395918346, -- Strange's IRL best friend idk
    2434510042, -- Informaal (Requested by Soul)
    4643545592, -- Phoenix

    3640954481, -- pieriiv - wiki/trailer
    212866593, -- CCWWL - wiki/trailer
    3075727139, -- Holidae - balancer
    1767434453 -- ansphoria - planner
}

Information.RoleRanks = {
    ["Owner"] = 255,
    ["Engineer"] = 254,
    ["Developer"] = 252,
    ["Contributor"] = 251,
    ["Manager"] = 250,
    ["Admin"] = 245,
    ["Moderator"] = 243,
    ["Planner"] = 240,
    ["Trusted"] = 230,

    ["PreGameAccess"] = 210,
    ["Wiki"] = 210,
    ["Wiki Staff"] = 210,

    ["Staff"] = 150,

    ["SeniorTester"] = 120,
    ["Tester+"] = 117,
    ["Expedition"] = 115,
    ["Tester"] = 115,
    ["Bug Hunter"] = 110,

    ["Star Creator"] = 102,
    ["Content Creator"] = 101,

    ["Early Access+"] = 100,
    ["Early Access"] = 99,

    ["NoWatermarks"] = 252
}

Information.StarterRewards = {
    { Asset = "Gem", Amount = 500 },
    { Asset = "SittingEmote", Amount = 1 },
    { Asset = "WaveEmote", Amount = 1 },
    { Asset = "HighFiveEmote", Amount = 1 }
}

Information.PremiumEffects = {
    AFKChamberBoost = 25
}

-- // Inventories
Information.UnitInventoryLimit = 100
Information.MaxUnitInventoryLimit = 500
Information.UnitInventorySlotCostAmount = 1000
Information.UnitInventorySlotCostItem = "Gold"
Information.UnitTeamLimit = 8

Information.OrderedRarities = {
    "Rare",
    "Epic",
    "Legendary",
    "Mythic",
    "Exclusive",
    "Secret",
    "Exalted"
}

Information.ValidIndexTypes = {
    "Unit",
    "Equipment",
    "Enemy",
    "Fish"
}

Information.UsableSubTypes = {
    Potion = true,
    Lootbox = true,
    Consumable = true
}
Information.EquipableSubTypes = {
    AOEColor = true
}

-- // Asset Info
Information.AssetTypes = {
    ["Unit"] = {
        DataKey = "UnitData",
        Directory = Assets:FindFirstChild("Units"),
        Info = Units,
        LockAllowed = true,
        FavoriteAllowed = true,

        InventoryLimit = {
            Limit = 100,
            MaxLimit = 500,
            SlotCost = 1000,
            SlotCurrency = "Gold",
            CanBypassLimit = true
        },
        SellValues = {
            Rare = 25,
            Epic = 50,
            Legendary = 100,
            Mythic = 500,
            Exclusive = 1000,
            Secret = 1000,
            Godly = 1
        },
        SellRewards = function(assetName, assetData)
            if assetData.Shiny then
                local assetRarity = Information:GetAssetRarity(assetName)
                return { Information.ShinyNormalizeRewards[assetRarity] }
            end
            return
        end
    },
    ["Skin"] = {
        DataKey = "SkinData",
        Directory = Assets:FindFirstChild("Skins"),
        Info = Skins,
        RequiredAssetType = "Unit",

        LockAllowed = true,
        FavoriteAllowed = true,

        InventoryLimit = {
            Limit = 100,
            MaxLimit = 500,
            SlotCost = 1000,
            SlotCurrency = "Gold",
            CanBypassLimit = true
        },

        SellValues = {
            Rare = 25,
            Epic = 50,
            Legendary = 100,
            Mythic = 500,
            Exclusive = 1000,
            Secret = 1000
        }
    },
    ["Payload"] = {
        DataKey = "PayloadData",
        Directory = Assets:FindFirstChild("Payloads"),
        Info = Payloads
    },
    ["Accessory"] = {
        DataKey = "AccessoryData",
        Directory = Assets:FindFirstChild("Accessories"),
        Info = Accessories,
        RequiredAssetType = "Unit",

        LockAllowed = true,
        FavoriteAllowed = true,

        InventoryLimit = {
            Limit = 100,
            MaxLimit = 200,
            SlotCost = 2500,
            SlotCurrency = "Gold"
        }
    },
    ["Equipment"] = {
        DataKey = "EquipmentData",
        Directory = Assets:FindFirstChild("Equipment"),
        Info = Equipment.Info,
        RequiredAssetType = "Unit",

        LockAllowed = true,
        FavoriteAllowed = true,

        InventoryLimit = {
            Limit = 100,
            MaxLimit = 500,
            SlotCost = 1000,
            SlotCurrency = "Gold"
        },

        SellValues = {
            Rare = 25,
            Exalted = 1000,
            Unit = 1000,
            Secret = 1000,
            Exclusive = 1000
        }
    },
    ["FishingRod"] = {
        DataKey = "FishingRodData",
        Directory = Assets:FindFirstChild("FishingRods"),
        Info = FishingRods,

        LockAllowed = true,
        FavoriteAllowed = true,

        InventoryLimit = {
            Limit = 20,
            MaxLimit = 20
        }
    },
    ["Portal"] = {
        DataKey = "PortalData",
        Directory = Assets:FindFirstChild("Portals"),
        Info = Portals.List,

        InventoryLimit = {
            Limit = 100,
            MaxLimit = 200,
            SlotCost = 2500,
            SlotCurrency = "Gold"
        },

        SellValues = {},
        SellRewards = function(assetName, assetData)
            return Information.Portals:GetSellRewards(assetData)
        end
    },
    ["Rift"] = {
        Directory = Assets:FindFirstChild("Rifts"),
        Info = Rifts.List
    },
    ["Mount"] = {
        DataKey = "MountData",
        Directory = Assets:FindFirstChild("Mounts"),
        Info = Mounts,
        LockAllowed = true,
        FavoriteAllowed = true
    },
    ["Emote"] = {
        DataKey = "EmoteData",
        Directory = Assets:FindFirstChild("Emotes"),
        Info = Emotes,
        Stackable = true
    },
    ["Item"] = {
        DataKey = "ItemData",
        Directory = Assets:FindFirstChild("Items"),
        Info = Items,
        Stackable = true
    },
    ["ProfileBanner"] = {
        DataKey = "ProfileBannerData",
        Directory = Assets:FindFirstChild("ProfileBanners"),
        Info = ProfileBanners,
        Stackable = true
    },
    ["Music"] = {
        DataKey = "MusicData",
        Directory = Assets:FindFirstChild("Music"),
        Info = Music,
        Stackable = true
    },
    ["Title"] = {
        DataKey = "TitleData",
        Directory = Assets:FindFirstChild("Titles"),
        Info = Titles
    },
    ["Product"] = {
        Info = Products.List,
        Directory = Assets:FindFirstChild("Products")
    },
    ["Enemy"] = {
        Info = Enemies.List
    },
    ["Other"] = {
        DataKey = "ItemData"
    }
}
Information.AssetSubTypes = {
    ["AOEColor"] = {
        RequiredAssetType = "Unit"
    }
}

Information.DesiredPolicyRules = {
    AreAdsAllowed = true,
    IsContentSharingAllowed = true,
    ArePaidRandomItemsRestricted = false,
    IsEligibleToPurchaseCommerceProduct = true,
    IsEligibleToPurchaseSubscription = true,
    IsPaidItemTradingAllowed = true,
    IsPhotoToAvatarAllowed = true,
    IsSubjectToChinaPolicies = false,
    IsEndlessContentLoadAllowed = true,
    IsEndlessContentAutoplayAllowed = true
}

Information.OrderedAssetTypes = {
    Mount = 200,
    Payload = 195,
    Unit = 190,
    Skin = 180,
    Accessory = 175,
    Emote = 170,
    Equipment = 160,
    ProfileBanner = 150,
    Title = 140,
    Music = 135,
    Portal = 130,
    Item = 100
}
Information.AllowedEconomyItems = {
    "TraitReroll",

    "StatReroll",
    "StatLock",

    "EquipmentReroll",
    "EquipmentLock",

    "ExpeditionCoin",
    "EventCoin",
    "CandyCorn",
    "WinterSnowflake",

    "Gem",
    "Gold",

    "SpriteGrey",
    "SpriteRed",
    "SpriteBlue",
    "SpriteGreen",
    "SpritePurple",
    "SpriteYellow",
    "SpritePink",
    "SpriteRainbow"
}

Information.LegendarySprites = {
    "SpriteRed",
    "SpriteBlue",
    "SpriteGreen",
    "SpritePurple",
    "SpriteYellow",
    "SpritePink"
}

-- // Unit Info
Information.BaseShinyChance = 1
Information.ShinyTransferCost = 20000
Information.MaxHotbarSlots = 6
Information.MaxShowcaseSlots = 6
Information.MaxProfileTitleBadges = 6

Information.ShinyNormalizeRewards = {
    Rare = { Asset = "Gold", Amount = 250 },
    Epic = { Asset = "Gold", Amount = 500 },
    Legendary = { Asset = "TraitReroll", Amount = 3 },
    Mythic = { Asset = "TraitReroll", Amount = 5 },
    Exclusive = { Asset = "TraitReroll", Amount = 10 },
    Secret = { Asset = "TraitReroll", Amount = 10 }
}

Information.ORDERED_DATASTORE_KEY = "1.0"

Information.AFKChamber = {
    BaseClearRate = 175,
    MinimumClearTime = 150,
    DefaultQueueData = {
        Gamemode = "Story",
        MapName = Maps:GetOrderedMaps("Story")[1],
        ActName = "Act 1",
        Difficulty = "Normal"
    },
    DefaultCompletionData = {
        FastestTime = 4 * 60
    },
    RewardBlacklist = {
        UnitEXP = true,
        PlayerEXP = true
    },

    Multipliers = {
        Premium = 25,
        VIP = 25
    }
}

type TutorialState = {
    Status: "Active" | "Skipped" | "Completed",
    Step: number
}

function Information:IsTutorialStepUnlocked(tutorial: TutorialState?, requiredStep: number): boolean
    if not tutorial then
        return false
    end

    if tutorial.Status == "Skipped" or tutorial.Status == "Completed" then
        return true
    end

    return tutorial.Step >= requiredStep
end

type AssetType = keyof<typeof(Information.AssetTypes)>

function Information:GetAsset(assetName: string): {}?
    if not self.Assets[assetName] then
        return
    end
    return self.Assets[assetName]
end

function Information:GetAssetsByType(assetType: AssetType): {}?
    local result = {}

    if Information[assetType] and typeof(Information[assetType] == "table") then
        return Information[assetType].Info or Information[assetType].List or Information[assetType].Entries
    end

    for key, value in Information.Assets do
        if value.Type ~= assetType then
            continue
        end
        result[key] = value
    end
    return result
end

function Information:GetUpcomingExperienceEvents(): typeof(SocialService:GetUpcomingExperienceEventsAsync())
    local success, result = pcall(function()
        return SocialService:GetUpcomingExperienceEventsAsync()
    end)

    if not success then
        warn(result)
    end

    print(success, result)
    return success and result or {}
end

function Information:GetUpcomingExperienceEvent(): index<typeof(SocialService:GetUpcomingExperienceEventsAsync()), number>?
    local upcomingEvents = Information:GetUpcomingExperienceEvents()
    local eventToPrompts = nil

    for _, event in upcomingEvents do
        if not event.HasStarted and not event.HasEnded then
            eventToPrompts = event
            break
        end
    end

    return eventToPrompts
end

function Information:GetLastUpdateTime(): number
    local success, productInfo = pcall(function()
        return MarketplaceService:GetProductInfoAsync(game.PlaceId)
    end)

    if success and productInfo then
        local isoDateString = productInfo.Updated
        local dateTimeObject = DateTime.fromIsoDate(isoDateString)
        return dateTimeObject.UnixTimestamp
    end

    return 0
end

function Information:IsTestPlace(): boolean
    return game.GameId == Information.TestGameId or game.GameId == Information.DevGameId
end

function Information:GetAssetType(assetName: string): string?
    local assetInfo = Information:GetAsset(assetName) or {}
    return assetInfo.Type
end

function Information:IsAssetStackable(assetName: string): boolean
    local assetInfo = Information:GetAsset(assetName) or {}
    local assetType = assetInfo.Type

    -- if assetInfo.NotStackable == true then return false end

    local typeInfo = Information.AssetTypes[assetType] or {}
    return typeInfo.Stackable == true
end

function Information:GetAssetInventoryKey(assetName: string): string
    local assetType = Information:GetAssetType(assetName)
    local typeInfo = Information.AssetTypes[assetType] or {}
    return typeInfo.DataKey
end

function Information:GetAssetRarity(assetName: string)
    local assetInfo = self:GetAsset(assetName) or {}
    return assetInfo.Rarity or "Rare"
end

function Information:GetAssetDisplayName(assetName: string)
    local assetInfo = self:GetAsset(assetName) or {}
    local isInternalAllowed = RunService:IsStudio() or Information:IsTestPlace()
    local backup = if isInternalAllowed then assetName else ""
    return assetInfo.DisplayName or assetInfo.Name or backup
end

function Information:GetPlayerPolicyInfo(player: Player): { [string]: boolean? }
    if Cache.PolicyInfo[player] then
        return Cache.PolicyInfo[player]
    end

    local success, result = pcall(function()
        return PolicyService:GetPolicyInfoForPlayerAsync(player)
    end)

    if not success then
        warn(result)
        return
    end

    Cache.PolicyInfo[player] = result
    return result
end

function Information:GetProductOffer(player: Player, productKey: string, forceRestricted: boolean?): ({}?, string?)
    local productInfo = self.Products.List[productKey]
    if not productInfo then
        return nil, "Could not find product."
    end

    local offer = RewardPolicy.Resolve(self.Products.List, productKey, false, self.Assets)
    local checks = {}
    local function collectChecks(node)
        for _, check in ProductPolicy.GetChecks(node.ProductKey, self.Products.List[node.ProductKey]) do
            if check == "ArePaidRandomItemsRestricted" and node.ContainsRestricted then
                continue
            end
            if not table.find(checks, check) then
                table.insert(checks, check)
            end
        end
        for _, child in node.GivenProducts do
            collectChecks(child)
        end
    end
    collectChecks(offer)
    local policyInfo
    if offer.ContainsRestricted or #checks > 0 then
        policyInfo = self:GetPlayerPolicyInfo(player)
    end
    if offer.ContainsRestricted then
        if typeof(policyInfo) ~= "table" or typeof(policyInfo.ArePaidRandomItemsRestricted) ~= "boolean" then
            return nil, "Unable to verify purchase eligibility. Please try again."
        end
        local restricted = forceRestricted == true or policyInfo.ArePaidRandomItemsRestricted
        offer = RewardPolicy.Resolve(self.Products.List, productKey, restricted, self.Assets)
        offer.Restricted = restricted
    end
    local allowed, message = ProductPolicy.Evaluate(policyInfo, checks, self.DesiredPolicyRules)
    if not allowed then
        return nil, message
    end
    if not offer.HasContents then
        return nil, "This product is unavailable for your account."
    end
    return offer
end

function Information:GetProductDisplayInfo(productKey: string, offer: {}?): {}
    return RewardPolicy.GetDisplayInfo(self.Products.List[productKey] or {}, offer)
end

function Information:CanPurchaseProduct(player: Player, productKey: string): (boolean, string?)
    local productInfo = self.Products.List[productKey]
    if not productInfo or not productInfo.ProductId then
        return false, "Could not find product."
    end
    local offer, message = self:GetProductOffer(player, productKey)
    return offer ~= nil, message
end

function Information:GetSummonableAssets(bannerName: string?, bannerInfo: {}?): {}
    local summonableAssetsInfo = Information.SummonableAssets[bannerName]
    if not summonableAssetsInfo then
        local bannerInfo = bannerInfo or Information.BannerInfo.Banners[bannerName]
        if not bannerInfo then
            return {}
        end

        summonableAssetsInfo = {
            Sorted = false,
            Assets = {}
        }
        Information.SummonableAssets[bannerName] = summonableAssetsInfo

        local assetTypes = bannerInfo.AssetTypes or { "Unit" }
        for assetName, assetInfo in Information.Assets do
            if not table.find(assetTypes, assetInfo.Type) then
                continue
            end

            if assetInfo.Type == "Unit" then
                local summonable = assetInfo.Summonable or {}

                if table.find(summonable, "None") then
                    continue
                end

                if table.find(summonable, bannerName) or table.find(summonable, "any") then
                    table.insert(summonableAssetsInfo.Assets, assetName)
                    continue
                end
            end

            if bannerInfo.Filter and bannerInfo.Filter(assetName, assetInfo) then
                table.insert(summonableAssetsInfo.Assets, assetName)
                continue
            end
        end
    end

    local isSorted = summonableAssetsInfo.Sorted
    local unitList = summonableAssetsInfo.Assets

    if not isSorted then
        local sortedUnitList = Utils:SortAlphabetically(unitList)
        summonableAssetsInfo.Sorted = true
        summonableAssetsInfo.Assets = sortedUnitList
    end

    if not table.isfrozen(summonableAssetsInfo.Assets) then
        table.freeze(summonableAssetsInfo.Assets)
    end

    return summonableAssetsInfo.Assets
end

function Information:IsCosmeticAvaliable(unitName: string): boolean
    -- local unitInfo = Information:GetAsset(unitName) or {}

    -- if Information.Evolutions:GetRecipe(unitName) then return true

    -- elseif not Information.Evolutions:GetEvolvedRecipe(unitName) then return true end

    -- return false
    return true
end

function Information:GetDefaultUnitData(unitName: string?): {}
    return {
        -- Basic
        Asset = unitName,

        -- Level
        Level = 1,
        EXP = 0,
        Worthiness = 0,

        -- Stats
        StatPotential = Information.StatPotential:RollAllPotentials(12, 8),
        TotalTakedowns = 0,

        -- Misc
        ObtainedAt = os.time()
    }
end

function Information:GetUnitSkillInfo(unitName: string, skillName: string): UnitSkillInfo
    local defaultInfo = {
        DelayBeforeAttack = 0.5,
        DelayBetweenTicks = 0,
        Ticks = 1,
        DelayAfterAttack = 0,
        CastHitboxAfterAttack = false,
        AttackSpeed = 1
    }

    local unitInfo = Information.Units[unitName]
    local allSkillInfo = unitInfo and unitInfo.SkillInfo
    local skillInfo = allSkillInfo and allSkillInfo[skillName]

    return TableUtils.Reconcile(skillInfo or {}, defaultInfo)
end

function Information:GetUnitVFXName(unitName: string): string
    const unitInfo = Information.Units[unitName]
    return unitInfo and unitInfo.VFXName or (string.gsub(unitName, "EVO", ""))
end

function Information:GetInventoryLimitInfo(assetType: AssetType)
    local typeInfo = Information.AssetTypes[assetType] or {}
    return typeInfo.InventoryLimit :: {
        Limit: number,
        MaxLimit: number,
        SlotCost: number,
        SlotCurrency: string
    }?
end

function Information:GetAssetTypeDirectory(assetType: AssetType): Folder?
    local typeInfo = Information.AssetTypes[assetType] or {}
    return typeInfo.Directory
end

function Information:GetAssetInventoryLimit(assetName: string, ignoreInventoryLimit: boolean?): number
    local assetInfo = Information:GetAsset(assetName) or {}
    if assetInfo.Unobtainable then
        return 0
    end
    if ignoreInventoryLimit then
        return math.huge
    end
    return assetInfo.InventoryLimit or math.huge
end

function Information:GetAssetSellRewards(assetName: string, assetData: {})
    local assetRarity = Information:GetAssetRarity(assetName)
    local assetType = Information:GetAssetType(assetName)
    local typeInfo = Information.AssetTypes[assetType] or {}
    local sellValues = typeInfo.SellValues or {}

    local sellValue = sellValues[assetRarity]
    local rewards = {}

    if typeInfo.SellRewards and typeInfo.SellRewards(assetName, assetData) then
        local sellRewards = typeInfo.SellRewards(assetName, assetData)
        TableUtils.MutExtend(rewards, sellRewards)
    end

    if sellValue and sellValue > 0 then
        table.insert(rewards, { Asset = "Gold", Amount = sellValue })
    end

    if #rewards <= 0 then
        warn(`Unable to find sell value for {assetName}`)
    end
    return rewards
end

function Information:CanSellAsset(assetData: {}?): boolean
    if not assetData then
        return false
    end
    if assetData.Locked or assetData.Equipped or assetData.InTrainingGrounds then
        return false
    end
    local sellRewards = Information:GetAssetSellRewards(assetData.Asset, assetData)
    if next(sellRewards) == nil then
        return false
    end
    return true
end

function Information:GetCategoryAssets(category: string, assetType: string?): { string }
    local typeInfo = Information.AssetTypes[assetType]
    local assetList = typeInfo and typeInfo.Info or Information.Assets
    local output = {}

    for assetName, assetInfo in assetList do
        local tags = assetInfo.Tags

        if assetInfo.Type == "Unit" then
            local upgradeInfo = assetInfo.UpgradeInfo
            local placementStats = upgradeInfo and upgradeInfo[0]
            tags = placementStats and placementStats.Tags or tags
        end
        if not tags then
            continue
        end

        if table.find(tags, category) then
            table.insert(output, assetName)
        end
    end
    return output
end

function Information:GetAssetBuffs(rawBuffs: { [string]: any }): { [string]: any }
    local output = {}

    for buffedAsset, buffData in rawBuffs do
        local keywordInfo = Information.Keywords.Keywords[buffedAsset]
        if keywordInfo then
            local categoryUnits = Information:GetCategoryAssets(buffedAsset, "Unit")
            for _, unitName in categoryUnits do
                output[unitName] = buffData
            end
        else
            output[buffedAsset] = buffData
        end
    end
    return output
end

function Information:GenerateAssetId(assetName: string)
    return if not Information:IsAssetStackable(assetName)
        then `{assetName}#{HttpService:GenerateGUID(false)}`
        else assetName
end

-- Documentation says it is cached, but we do NOT trust roblox!!!!!!!!!!!!!!!!!
type PlayerGroupData = {
    IsMember: boolean,
    Roles: {
        {
            Id: number,
            Name: string,
            Rank: number
        }
    }
}

function Information:GetRolesInGroupAsync(player: Player, groupId: number?): (boolean, PlayerGroupData?)
    local groupId = groupId or Information.GroupId

    if Cache.PlayerRoles[player] and Cache.PlayerRoles[player][groupId] then
        return true, Cache.PlayerRoles[player][groupId]
    end

    local success, result = pcall(function()
        return GroupService:GetRolesInGroupAsync(player.UserId, groupId)
    end)

    if not Cache.PlayerRoles[player] then
        Cache.PlayerRoles[player] = {}
    end

    if success then
        Cache.PlayerRoles[player][groupId] = result
    end
    return success, result
end

function Information:GetHighestRankInGroupAsync(player: Player, groupId: number?): (boolean, number?)
    local success, result = Information:GetRolesInGroupAsync(player, groupId)
    if not success or not result then
        return false, result
    end

    local max = 0
    for _, roleInfo in result.Roles do
        local rank = roleInfo.Rank or 0
        max = math.max(max, rank)
    end
    return true, max
end

function Information:IsInGroup(player: Player?, groupId: number?): boolean
    local player = player or Players.LocalPlayer
    if not player then
        return false
    end

    if RunService:IsStudio() then
        return true
    end

    local success, result = Information:GetRolesInGroupAsync(player, groupId)
    if not success or not result then
        warn(result)
        return false
    end
    return result.IsMember == true
end

function Information:HasGroupRank(player: Player?, requiredRank: number): boolean
    local player = player or Players.LocalPlayer
    if not player then
        return false
    end

    if RunService:IsStudio() then
        return true
    end

    local success, result = Information:GetRolesInGroupAsync(player)
    if not success or not result then
        warn(result)
        return false
    end

    for _, roleInfo in result.Roles do
        if roleInfo.Rank == requiredRank then
            return true
        end
    end
    return false
end

function Information:HasGroupRole(player: Player?, requiredRole: keyof<typeof(Information.RoleRanks)>): boolean
    local player = player or Players.LocalPlayer
    if not player then
        return false
    end

    if RunService:IsStudio() then
        return true
    end

    local success, result = Information:GetRolesInGroupAsync(player)
    if not success or not result then
        warn(result)
        return false
    end

    for _, roleInfo in result.Roles do
        if roleInfo.Name == requiredRole then
            return true
        end
    end
    return false
end

function Information:HasMinimumGroupRank(player: Player?, minimumRank: number, strict: boolean?): boolean
    local player = player or Players.LocalPlayer
    if not player then
        return false
    end

    if RunService:IsStudio() and not strict then
        return true
    end

    local success, result = Information:GetHighestRankInGroupAsync(player)
    if not success then
        warn(result)
        return false
    end

    if strict then
        return result == minimumRank
    end
    return result >= minimumRank
end

function Information:HasMinimumGroupRole(
    player: Player?,
    minimumRole: keyof<typeof(Information.RoleRanks)>,
    strict: boolean?
): boolean
    local minimumRank = Information.RoleRanks[minimumRole]
    assert(minimumRank, `Undefined group role {minimumRole}!`)
    return Information:HasMinimumGroupRank(player, minimumRank, strict)
end

function Information:IsTrusted(player: Player?): boolean
    local player = player or Players.LocalPlayer
    if not player then
        return false
    end
    if Information:HasMinimumGroupRole(player, "Engineer") then
        return true
    end
    if Config.Values.DisableFutureContent then
        return false
    end
    if table.find(Information.TrustedPlayers, player.UserId) then
        return true
    end
    return Information:HasMinimumGroupRank(player, Information.RoleRanks.Trusted)
end

function Information:HasFutureAccess(player: Player?): boolean
    if Config.Values.DisableFutureContent then
        return false
    end
    if Information:IsTestPlace() then
        if Information:IsWikiTrusted(player) then
            return true
        end
    end
    return Information:IsTrusted(player)
end

function Information:HasFreecam(player: Player): boolean
    if RunService:IsStudio() or Information:IsTrusted(player) then
        return true
    end
    if
        Information:HasGroupRank(player, Information.RoleRanks["Content Creator"])
        or Information:HasGroupRank(player, Information.RoleRanks["Star Creator"])
    then
        return true
    end
    return Information:HasMinimumGroupRole(player, "Tester")
end

function Information:HasWatermarks(player: Player): boolean
    if RunService:IsStudio() or Information:IsTrusted(player) then
        return false
    end

    if table.find(Information.WatermarkBlacklist, player.UserId) then
        return false
    end

    -- if Information:HasGroupRole(player, "Content Creator") or
    -- Information:HasGroupRole(player, "Star Creator") then return false end

    return Information:IsTestPlace()
end

function Information:IsWikiTrusted(player: Player?): boolean
    return Information:HasGroupRank(player, Information.RoleRanks.Wiki)
        or Information:HasMinimumGroupRole(player, "Engineer")
end

function Information:HasWikiTool(player: Player): boolean
    if Information:IsWikiTrusted(Players.LocalPlayer) then
        return true
    end

    if Information:HasGroupRole(player, "Content Creator") then
        return true
    end

    if Information:HasGroupRole(player, "Star Creator") then
        return true
    end

    return false
end

function Information:IsUserAllowedToLeaderboard(userId: number): boolean
    if not userId then
        return false
    end
    if Information:IsTestPlace() then
        return true
    end

    local player = Players:GetPlayerByUserId(userId)

    if player then
        return not Information:HasCommandAccess(player)
    end

    if table.find(Information.TrustedPlayers, userId) or table.find(Information.CmdrWhitelist, userId) then
        return false
    end

    local cached = Cache.LeaderboardUsersNotAllowed[userId]

    if cached ~= nil then
        return not cached
    end

    Cache.LeaderboardUsersNotAllowed[userId] = false

    -- task.spawn(function() local success, result = pcall(function() return
    -- GroupService:GetRolesInGroupAsync(userId, Information.GroupId) end)

    --  if not success or not result then return end

    --  local minimumRank = Information.RoleRanks.Admin for _, roleInfo in result.Roles do
    --  if roleInfo.Rank >= minimumRank then Cache.LeaderboardUsersNotAllowed[userId] =
    --  true return end end end)

    local success, result = pcall(function()
        return GroupService:GetRolesInGroupAsync(userId, Information.GroupId)
    end)

    if not success or not result then
        Cache.LeaderboardUsersNotAllowed[userId] = false
        return true
    end

    local minimumRank = Information.RoleRanks.Admin
    for _, roleInfo in result.Roles do
        if roleInfo.Rank >= minimumRank then
            Cache.LeaderboardUsersNotAllowed[userId] = true
        end
    end

    return not Cache.LeaderboardUsersNotAllowed[userId]
end

function Information:HasCommandAccess(player: Player?): boolean
    local player = player or Players.LocalPlayer

    if RunService:IsStudio() then
        return true
    end

    if Information:HasGroupRole(player, "Manager") then
        return true
    end

    if Information:HasMinimumGroupRole(player, "Engineer") then
        return true
    end

    if Information:IsTrusted(player) then
        return true
    end

    if table.find(Information.CmdrWhitelist, player.UserId) then
        return true
    end

    if Information:IsTestPlace() then
        if Information:HasMinimumGroupRole(player, "Tester") then
            return true
        end
        if Information:IsWikiTrusted(player) then
            return true
        end
    end
    return false
end

function Information:MultiplyRewardEntries<T>(rewards: { T }, multiplier: number?): { T }
    local multiplier = multiplier or 1
    if multiplier == 1 then
        return rewards
    end

    local stackableEntries = {}
    local output = {}

    for index, rewardEntry in rewards do
        local modifiedEntry = table.clone(rewardEntry)
        local amount = modifiedEntry.Amount or 1

        if type(amount) == "table" then
            local min, max = amount[1] or 1, amount[2] or 1
            modifiedEntry.Amount = { min * multiplier, max * multiplier }
        else
            modifiedEntry.Amount *= multiplier
        end
    end
    return output
end

function Information:MergeRewardEntries<T>(rewards: { T }, ignoreChance: boolean?): { T }
    local stackableEntries = {}
    local output = {}

    for _, rewardEntry in rewards do
        local assetName = rewardEntry.Asset
        local stackedEntry = stackableEntries[assetName]

        if not stackedEntry then
            local newEntry = table.clone(rewardEntry)
            table.insert(output, newEntry)

            if not Information:IsAssetStackable(assetName) then
                continue
            end
            if not ignoreChance and newEntry.Chance and newEntry.Chance < 100 then
                continue
            end

            stackableEntries[assetName] = newEntry
            stackedEntry = newEntry
        else
            local currentAmount = stackedEntry.Amount or 1
            local toAdd = rewardEntry.Amount or 1
            stackedEntry.Amount = currentAmount + toAdd
        end

        if rewardEntry.FirstTimeReward then
            stackedEntry.FirstTimeReward = true
        end
    end
    return output
end

-- Display only: stacks skin rewards by asset, keeping shiny and auto-sold copies
-- separate.
function Information:StackSkinRewards<T>(rewards: { T }): { T }
    local stackedSkins = {}
    local output = {}

    for _, rewardEntry in rewards do
        if Information:GetAssetType(rewardEntry.Asset) ~= "Skin" then
            table.insert(output, rewardEntry)
            continue
        end

        local assetData = rewardEntry.Data or rewardEntry
        local isShiny = assetData.Shiny == true
        local stackKey = `{rewardEntry.Asset}|{isShiny}|{rewardEntry.Sold == true}`
        local stackedEntry = stackedSkins[stackKey]

        if stackedEntry then
            stackedEntry.Amount = (stackedEntry.Amount or 1) + (rewardEntry.Amount or 1)
        else
            stackedEntry = table.clone(rewardEntry)
            stackedSkins[stackKey] = stackedEntry
            table.insert(output, stackedEntry)
        end
    end
    return output
end

function Information:MergeAssetRequirements<T>(requirements: { T }): { T }
    local stackableEntries = {}
    local output = {}

    for _, requirement in requirements do
        local assetName = requirement.Asset
        local stackedEntry = stackableEntries[assetName]

        if not stackedEntry then
            local newEntry = table.clone(requirement)
            table.insert(output, newEntry)

            if not Information:IsAssetStackable(assetName) then
                continue
            end

            stackableEntries[assetName] = newEntry
        else
            local currentAmount = stackedEntry.Amount or 1
            local toAdd = requirement.Amount or 1
            stackedEntry.Amount = currentAmount + toAdd
        end
    end
    return output
end

-- Parses gradient from sheet value.
function Information:ParseSheetGradient(value: string | { string }): ColorSequence
    if Colors.Gradients[value] then
        value = Colors.Gradients[value]
    else
        if type(value) == "table" then
            value = table.concat(value, ",")
        end

        local tokens = string.split(value, ",")
        local keypoints = {}

        local hasAnyTime = false
        for _, token in tokens do
            if string.find(token, "@", 1, true) then
                hasAnyTime = true
                break
            end
        end

        local parsed = {} :: { { c: Color3, t: number? } }

        for _, token in tokens do
            token = string.gsub(token, "%s+", "")

            if token ~= "" then
                local hex, tStr = string.match(token, "^([^@]+)@(.+)$")

                if hex then
                    hex = string.gsub(hex, "^#", "")
                    local t = tonumber(tStr)
                    if t then
                        t = math.clamp(t, 0, 1)
                        table.insert(parsed, { c = Color3.fromHex(hex), t = t })
                        hasAnyTime = true
                    else
                        table.insert(parsed, { c = Color3.fromHex(hex), t = nil })
                    end
                else
                    token = string.gsub(token, "^#", "")
                    table.insert(parsed, { c = Color3.fromHex(token), t = nil })
                end
            end
        end

        if #parsed <= 1 then
            value = ColorSequence.new(parsed[1] and parsed[1].c or Color3.new(1, 1, 1))
        else
            local n = #parsed
            for i, item in ipairs(parsed) do
                local t
                if hasAnyTime then
                    t = item.t
                    if t == nil then
                        t = (n == 1) and 0 or ((i - 1) / (n - 1))
                    end
                else
                    t = (n == 1) and 0 or ((i - 1) / (n - 1))
                end

                table.insert(keypoints, ColorSequenceKeypoint.new(t, item.c))
            end

            value = ColorSequence.new(keypoints)
        end
    end
    return value
end

function Information:ParseSheetKey(
    info: { [string]: any },
    key: string,
    expectedValue: ("number" | "array" | "range")?
): any
    local value = info[key]

    if value then
        if key == "Icon Asset ID" then
            if not string.find(value, "rbxassetid://") then
                value = `rbxassetid://{value}`
            end
        elseif key == "Description" or key == "Display Name" then
            if type(value) == "table" then
                local concat = table.concat(value, ", ")
                value = string.gsub(concat, "(%d), (%d)", "%1,%2")
            end
        elseif key == "Gradient Output" then
            value = Information:ParseSheetGradient(value)
        elseif key == "Tags" then
            expectedValue = "array"
        end
    end

    -- expectedValue
    if expectedValue == "number" then
        local numberValue = tonumber(value)

        if numberValue then
            value = numberValue
        else
            warn(`Invalid number value {value}`)
            value = 0
        end
    elseif expectedValue == "array" and type(value) ~= "table" then
        value = { value }
    elseif expectedValue == "range" then
        local isTable = type(value) == "table"
        local min = if isTable then tonumber(value[1]) else tonumber(value)
        local max = isTable and tonumber(value[2]) or min

        if min then
            value = { min, max }
        else
            warn(`Invalid range value {value} for key {key}!`)
            value = { 0, 0 }
        end
    end
    return value
end

function Information:WaitForSync()
    if not workspace:GetAttribute("SheetCacheLoaded") then
        workspace:GetAttributeChangedSignal("SheetCacheLoaded"):Wait()
    end
    if not isClientLiveSyncCompleted then
        local thread = coroutine.running()
        local connection
        connection = Nodes.LIVE_SYNC_COMPLETED:Connect(function()
            isClientLiveSyncCompleted = true
            task.spawn(thread)
            connection:Disconnect()
        end)
        coroutine.yield(thread)
    end
    return true
end

function Information:GetAssetModule(assetName: string, assetType: AssetType): ModuleScript?
    local typeDirectory = Information:GetAssetTypeDirectory(assetType)
    if not typeDirectory then
        warn(`No directory defined for assetType {assetType} assetName {assetName}`)
        return
    end

    local assetModule = typeDirectory:FindFirstChild(assetName)
    if not assetModule then
        if isServer then
            local templateModule = publicModule.AssetTemplates:FindFirstChild(assetType)
            if not templateModule then
                warn(`No asset template module set up for assetType {assetType} assetName {assetName}`)
                return
            end

            assetModule = templateModule:Clone()
            assetModule.Name = assetName
            assetModule.Parent = typeDirectory
        end
    end
    return assetModule
end

function Information:GetAssetTemplate(assetType: AssetType): {}
    local templateModule = publicModule.AssetTemplates:FindFirstChild(assetType)
    if not templateModule then
        warn(`No asset template module set up for assetType {assetType}`)
        return
    end
    return TableUtils.Copy(require(templateModule), true)
end

function Information:SyncAssetInfo(assetName: string, assetType: AssetType, newInfo: { any }): (boolean, {})
    local assetInfo, hasChanged = Information.Assets[assetName], false

    if not assetInfo then
        local expectedAssetType = assetType
        assetInfo = Information:GetAssetTemplate(assetType) or {}
        Information.Assets[assetName] = assetInfo
        hasChanged = true
        local currentAssetType = assetInfo.Type

        if expectedAssetType ~= currentAssetType and isRunning then
            warn(
                `Asset type mismatch for {assetName}/{assetType}: expected {expectedAssetType}, got {currentAssetType}`
            )
        end

        local typeInfo = Information.AssetTypes[assetType] or {}
        if typeInfo.Info then
            typeInfo.Info[assetName] = assetInfo
        end
    end

    -- Sheet policy lists replace the previous list, including an empty cell.
    if newInfo.PolicyChecks ~= nil and not TableUtils.DeepCompare(assetInfo.PolicyChecks, newInfo.PolicyChecks) then
        assetInfo.PolicyChecks = if type(newInfo.PolicyChecks) == "table"
            then table.clone(newInfo.PolicyChecks)
            else newInfo.PolicyChecks
        hasChanged = true
    end
    hasChanged = TableUtils.DeepSync(assetInfo, newInfo) or hasChanged

    if hasChanged then
        Nodes.ASSET_INFO_LOADED:FireSelf(assetName, assetType, assetInfo)
    end

    return hasChanged, assetInfo
end

function Information:GetAllowedUnits(allowedUnits: any): { string }
    if type(allowedUnits) == "string" then
        return { allowedUnits }
    end
    if type(allowedUnits) == "table" then
        return allowedUnits
    end
    return {}
end

function Information:IsUnitAllowed(allowedUnits: any, unitName: string): boolean
    if allowedUnits == nil then
        return true
    end
    return table.find(Information:GetAllowedUnits(allowedUnits), unitName) ~= nil
end

function Information:GetCommandAssetList(
    assetType: AssetType,
    filter: ((assetName: string, assetInfo: {}) -> boolean?)?
): { string }
    local typeInfo = Information.AssetTypes[assetType]
    assert(typeInfo and typeInfo.Info, `Invalid assetType {assetType}`)

    local output = { "All" }
    local isTrusted = isServer or Information:IsTrusted(Players.LocalPlayer)
    local hasFutureAccess = isServer or Information:HasFutureAccess(Players.LocalPlayer)
    if isTrusted then
        table.insert(output, "AllHidden")
    end

    for assetName: string, assetInfo in typeInfo.Info do
        if not isTrusted and assetInfo.Hidden then
            continue
        end
        if not hasFutureAccess and assetInfo.Update and assetInfo.Update > Information.Update then
            continue
        end
        if filter and not filter(assetName, assetInfo) then
            continue
        end

        table.insert(output, assetName)
    end
    Nodes.ASSET_INFO_LOADED:Connect(function(assetName: string, newType: AssetType, assetInfo)
        if newType ~= assetType then
            return
        end
        if not isTrusted and assetInfo.Hidden then
            return
        end
        if not hasFutureAccess and assetInfo.Update and assetInfo.Update > Information.Update then
            return
        end
        if filter and not filter(assetName, assetInfo) then
            return
        end

        if not table.find(output, assetName) then
            table.insert(output, assetName)
        end
    end)
    return output
end

function Information:GetAllowedAssets(player: Player, assetType: AssetType, includeHidden: boolean?): { [string]: true }
    local typeInfo = Information.AssetTypes[assetType]
    assert(typeInfo and typeInfo.Info, `Invalid assetType {assetType}`)

    local output = {}
    local isTrusted = Information:IsTrusted(player)
    local hasFutureAccess = Information:HasFutureAccess(player)

    for assetName: string, assetInfo in typeInfo.Info do
        if (not isTrusted or not includeHidden) and assetInfo.Hidden then
            continue
        end
        if (not hasFutureAccess and assetInfo.Update) and assetInfo.Update > Information.Update then
            continue
        end

        output[assetName] = true
    end
    return output
end

local function addAssetModule(child: Instance, assetType: AssetType)
    if not child:IsA("ModuleScript") then
        return
    end
    if child:HasTag("Mock") then
        return
    end
    if Information.Assets[child.Name] then
        warn(`ASSET NAME DUPLICATE FOUND!! {child.Name} - FIX NOW!`)
        return
    end

    local assetInfo = require(child)
    local assetName = child.Name
    assetInfo.Object = child
    assetInfo.Asset = assetName
    assetInfo.Type = assetType
    Information.Assets[assetName] = assetInfo
    Nodes.ASSET_INFO_LOADED:FireSelf(assetName, assetType, assetInfo)
end

local function processAssetInfo(assetName: string, assetType: AssetType, assetInfo: { any })
    if Information.Assets[assetName] then
        warn("ASSET NAME DUPLICATE FOUND!! - " .. assetName .. " - FIX NOW!")
        return
    end
    assetInfo.Asset = assetName
    assetInfo.Type = assetType
    Information.Assets[assetName] = assetInfo
end

-- store all asset data
for assetType, assetTypeInfo in Information.AssetTypes do
    local directory = assetTypeInfo.Directory
    if directory then
        for _, child in directory:GetChildren() do
            addAssetModule(child, assetType)
        end
        directory.ChildAdded:Connect(function(child)
            addAssetModule(child, assetType)
        end)
    elseif assetTypeInfo.Info then
        for assetName, assetInfo in assetTypeInfo.Info do
            processAssetInfo(assetName, assetType, assetInfo)
        end
    end
end

Information.Loaded = true

-- Nodes
Nodes.ASSET_INFO_LOADED:IgnoreClient()
Nodes.INFORMATION_LOADED:IgnoreClient()
Nodes.INFORMATION_LOADED:FireSelf()

Nodes.LIVE_SYNC_COMPLETED:IgnoreClient()
Nodes.LIVE_SYNC_COMPLETED:Connect(function()
    isClientLiveSyncCompleted = true
end)

-- Methods
Nodes.MERGE_REWARD_ENTRIES:IgnoreClient()
Nodes.MERGE_REWARD_ENTRIES:Connect(function(...)
    return Information:MergeRewardEntries(...)
end)
Nodes.MERGE_ASSET_REQUIREMENTS:IgnoreClient()
Nodes.MERGE_ASSET_REQUIREMENTS:Connect(function(...)
    return Information:MergeAssetRequirements(...)
end)

game.Players.PlayerRemoving:Connect(function(player)
    for _, cacheEntry in Cache do
        if cacheEntry[player] then
            table.clear(cacheEntry[player])
        end
    end
end)

export type GroupRole = keyof<typeof(Information.RoleRanks)>

return Information
