local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")

local Types = require(ReplicatedStorage.Shared.Types)
local TableUtils = require(ReplicatedStorage.Shared.Utils.Table)
local GameModifiers = require(script.Parent.GameModifiers)
local Maps = require(script.Parent.Maps)
local isClient = RunService:IsClient()

export type PortalInfo = {
    PossibleMaps: { string },

    ModifierCount: number,
    ElementCount: number,
    ArchetypeCount: number,

    PossibleElements: { string },
    PossibleArchetypes: { string },
    PossibleModifiers: { string },

    ForcedElements: { string },
    ForcedArchetypes: { string },
    ForcedModifiers: { string },

    PossibleElementValues: { { number } },
    PossibleArchetypeValues: { { number } }
}
export type PortalData = {
    Asset: string,
    Tier: number,
    Augment: number?,
    MaxAugment: number?,
    Losses: number?,

    MapIndex: number,
    Modifiers: { number },

    Elements: { number },
    ElementValues: { number },

    Archetypes: { number },
    ArchetypeValues: { number },

    ObtainedAt: number
}
export type PortalSettings = {
    AutoSelectionElements: { string }?,
    AutoSelectionArchetypes: { string }?,
    AutoSelectionModifiers: { string }?,

    AutoAugmentEnabled: boolean?,
    AutoAugmentTarget: number?,
    AutoAugmentMinGold: number?,
    AutoAugmentMinTier: number?,
    AutoAugmentMaxTier: number?
}
export type PortalQueueData = {
    PortalID: string,
    PortalData: PortalData,
    PortalOwnerUserId: number,

    MapName: string,
    ActName: string,
    Difficulty: string,
    Gamemode: string,
    Augment: number?,

    Modifiers: { [string]: number | boolean },
    Resistances: { [string]: number }
}

local Portals = {}
Portals.List = {} :: { [string]: PortalInfo }

Portals.MaxTier = 5
Portals.MaxAugments = 3
Portals.Lives = 3

Portals.TierRarities = {
    [1] = "Common",
    [2] = "Rare",
    [3] = "Epic",
    [4] = "Legendary",
    [5] = "Mythic"
}

Portals.AugmentPrices = {
    [1] = {
        { Asset = "Gold", Amount = 1_500 }
    },
    [2] = {
        { Asset = "Gold", Amount = 3_000 }
    },
    [3] = {
        { Asset = "Gold", Amount = 6_000 }
    }
}

Portals.SellRewards = {
    [1] = {
        { Asset = "Gold", Amount = 25 }
    },
    [2] = {
        { Asset = "Gold", Amount = 50 }
    },
    [3] = {
        { Asset = "Gold", Amount = 100 }
    },
    [4] = {
        { Asset = "Gold", Amount = 500 }
    },
    [5] = {
        { Asset = "Gold", Amount = 1000 }
    },
    Secret = {
        { Asset = "Gold", Amount = 1000 }
    }
}

Portals.AugmentChanceBoosts = {
    [1] = 20,
    [2] = 40,
    [3] = 60
}

Portals.ModifierDefaultValues = {
    UpgradeCap = 32,
    Shielded = 3
}

function Portals:GetSellRewards(portalData: PortalData): {}
    local portalAsset = portalData.Asset
    local portalInfo = Portals.List[portalAsset]
    if not portalInfo then
        return {}
    end

    local rarity = portalInfo.Rarity
    local rarityRewards = Portals.SellRewards[rarity]
    if rarityRewards then
        return rarityRewards
    end

    local tier = portalData.Tier
    local tierRewards = Portals.SellRewards[tier]
    if tierRewards then
        return tierRewards
    end
    return {}
end

function Portals:GetElementResistancesFromData(portalData: PortalData): { [string]: number }
    local portalAsset = portalData.Asset
    local portalInfo = Portals.List[portalAsset]
    if not portalInfo then
        return {}
    end

    local forcedElements, possibleElements = portalInfo.ForcedElements, portalInfo.PossibleElements
    local elementIndexes = portalData.Elements or {}
    local elementValues = portalData.ElementValues or {}
    local resistances = {}

    for index = 1, portalInfo.ElementCount do
        local elementIndex = elementIndexes[index]
        local element = forcedElements[index] or possibleElements[elementIndex] or possibleElements[1]
        if not element or resistances[element] then
            continue
        end

        local value = elementValues[index] or 0
        local possibleValues = portalInfo.PossibleElementValues[index]
        local min, max = possibleValues[1], possibleValues[2]
        local range = max - min
        resistances[element] = min + range * value
    end
    return resistances
end

function Portals:GetArchetypeResistancesFromData(portalData: PortalData): { [string]: number }
    local portalAsset = portalData.Asset
    local portalInfo = Portals.List[portalAsset]
    if not portalInfo then
        return {}
    end

    local forcedArchetypes, possibleArchetypes = portalInfo.ForcedArchetypes, portalInfo.PossibleArchetypes
    local archetypeIndexes = portalData.Archetypes or {}
    local archetypeValues = portalData.ArchetypeValues or {}
    local resistances = {}

    for index = 1, portalInfo.ArchetypeCount do
        local archetypeIndex = archetypeIndexes[index]
        local archetype = forcedArchetypes[index] or possibleArchetypes[archetypeIndex] or possibleArchetypes[1]
        if not archetype or resistances[archetype] then
            continue
        end

        local value = archetypeValues[index] or 0
        local possibleValues = portalInfo.PossibleArchetypeValues[index]
        local min, max = possibleValues[1], possibleValues[2]
        local range = max - min
        resistances[archetype] = min + range * value
    end
    return resistances
end

function Portals:GetModifiersFromData(portalData: PortalData): { [string]: number }
    local portalAsset = portalData.Asset
    local portalInfo = Portals.List[portalAsset]
    if not portalInfo then
        return {}
    end

    local forcedModifiers, possibleModifiers = portalInfo.ForcedModifiers, portalInfo.PossibleModifiers
    local modifierIndexes = portalData.Modifiers or {}
    local gameModifiers = {}

    for index = 1, portalInfo.ModifierCount do
        local modifierIndex = modifierIndexes[index]
        local modifier = forcedModifiers[index] or possibleModifiers[modifierIndex] or possibleModifiers[1]
        if not modifier or modifier == "" or gameModifiers[modifier] then
            continue
        end

        local modifierInfo: GameModifiers.GameModifierInfo = GameModifiers.List[modifier]
        if not modifierInfo then
            warn(`Unknown portal modifier {modifier} for portal {portalAsset}`)
            continue
        end

        local defaultValue = Portals.ModifierDefaultValues[modifier] or modifierInfo.DefaultValue or true
        gameModifiers[modifier] = defaultValue
    end
    return gameModifiers
end

function Portals:GetQueueData(portalId: string?, portalData: PortalData, userId: number?): PortalQueueData?
    local portalAsset = portalData.Asset
    local portalInfo = Portals.List[portalAsset]
    if not portalInfo then
        return
    end

    -- MapName
    local mapIndex = portalData.MapIndex or 1
    local mapName = portalInfo.PossibleMaps[mapIndex] or portalInfo.PossibleMaps[1]

    -- ActName
    local mapData, mapGamemode = Maps:GetMapDataFallback(mapName, "Portal")
    if not mapData then
        return
    end

    local orderedActs = mapData.ActProgression or {}
    local lastActName = orderedActs[#orderedActs]

    -- Modifiers, Resistances
    local gameModifiers = Portals:GetModifiersFromData(portalData)
    local elementResistances = Portals:GetElementResistancesFromData(portalData)
    local archetypeResistances = Portals:GetArchetypeResistancesFromData(portalData)
    local resistances = TableUtils.Merge(elementResistances, archetypeResistances)

    -- Owner
    if isClient and not userId then
        userId = Players.LocalPlayer.UserId
    end

    return {
        PortalID = portalId,
        PortalData = portalData,
        PortalOwnerUserId = userId,

        MapName = mapName,
        ActName = lastActName,
        Difficulty = "Hard",
        Gamemode = "Portal",
        Augment = portalData.Augment,

        Modifiers = gameModifiers,
        Resistances = resistances
    }
end

function Portals:GetPortalDisplayTier(portalData: PortalData): number
    local portalName = portalData.Asset
    local portalInfo = Portals.List[portalName]
    if not portalInfo then
        return 1
    end

    local rarity = portalInfo.Rarity
    if rarity == "Secret" then
        return rarity
    end
    return portalData.Tier or 1
end

function Portals:GetPortalBaseTier(portalName: string): number
    local portalInfo = Portals.List[portalName]
    if not portalInfo then
        return 1
    end

    local rarity = portalInfo.Rarity
    if rarity == "Secret" then
        return 6
    end
    return 1
end

function Portals:HasAugmentableRewards(rewardEntries: { Types.RewardEntry }): boolean
    for _, rewardEntry in rewardEntries do
        if rewardEntry.AugmentBoosted then
            return true
        end
    end
    return false
end

function Portals:GetAugmentedRewards(
    portalData: PortalData,
    rewardEntries: { Types.RewardEntry },
    mutate: boolean?
): { Types.RewardEntry }
    local augment = portalData.Augment
    local chanceBoost = Portals.AugmentChanceBoosts[augment]
    if not chanceBoost then
        return rewardEntries
    end

    local augmentedRewards = if mutate then rewardEntries else TableUtils.Copy(rewardEntries, true)
    local chanceMultiplier = 1 + (chanceBoost / 100)

    for _, rewardEntry in augmentedRewards do
        if not rewardEntry.AugmentBoosted then
            continue
        end
        rewardEntry.Chance = math.min(rewardEntry.Chance * chanceMultiplier, 100)
        rewardEntry.RewardAugment = augment
    end
    return augmentedRewards
end

function Portals:GetAugmentCost(portalData: PortalData, targetAugment: number): { Types.RewardEntry }
    local Information = require(ReplicatedStorage.Shared.Information :: any)
    local maxAugment = portalData.MaxAugment or 0
    if targetAugment <= maxAugment then
        return {}
    end

    local totalCost = {}
    for upgrade = maxAugment, targetAugment do
        local requirements = Portals.AugmentPrices[upgrade]
        if not requirements then
            continue
        end

        TableUtils.MutExtend(totalCost, requirements)
    end
    return Information:MergeAssetRequirements(totalCost)
end

function Portals:GetAugmentPityMultiplier(augment: number?): number
    local augment = augment or 0
    local chanceBoost = Portals.AugmentChanceBoosts[augment] or 0
    return 1 + (chanceBoost / 100)
end

function Portals:GetDisplayRewards(
    portalData: PortalData,
    rewardEntries: { Types.RewardEntry },
    mutate: boolean?
): { Types.RewardEntry }
    local modifiedRewards = if mutate then rewardEntries else TableUtils.Copy(rewardEntries, true)
    local portalName, portalTier = portalData.Asset, portalData.Tier

    for _, rewardEntry in modifiedRewards do
        if rewardEntry.Asset ~= portalName then
            continue
        end

        rewardEntry.Tier = math.min(portalTier + 1, Portals.MaxTier)
    end
    return modifiedRewards
end

local function loadChild(child: Instance)
    if child:IsA("ModuleScript") then
        local success, result = pcall(require, child)
        if success and result then
            result.Object = child
            Portals.List[child.Name] = result
        else
            warn(child.Name, result)
        end
    else
        Portals.List[child.Name] = child
    end
end
for _, child in script:GetChildren() do
    loadChild(child)
end
script.ChildAdded:Connect(loadChild)

return Portals
