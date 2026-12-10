local ReplicatedStorage = game:GetService("ReplicatedStorage")

local LootPlan = require(ReplicatedStorage.Shared.LootPlan)
local GameUpgradesInfo = require(ReplicatedStorage.Shared.Information.GameUpgradesInfo)

local GameUpgrades = {}

GameUpgrades.RarityWeights = {
    Rare = 50,
    Epic = 25,
    Legendary = 15,
    Mythic = 10
}

GameUpgrades.AllowedCards = {
    -- Economy
    "Economy1",
    "Economy2",
    "Economy3",
    "Economy4",
    -- DOT
    "DOT1",
    "DOT2",
    "DOT3",
    "DOT4",
    -- Summon
    "Summon1",
    "Summon2",
    "Summon3",
    "Summon4",
    -- Buff
    "Buff1",
    "Buff2",
    "Buff3",
    -- FollowUp
    "FollowUp1",
    "FollowUp2",
    "FollowUp3",
    "FollowUp4",
    -- Elemental
    "ElementNeutral1",
    "ElementNeutral2",
    "ElementDark1",
    "ElementDark2",
    "ElementStorm1",
    "ElementStorm2",
    "ElementLight1",
    "ElementLight2",
    "ElementTerra1",
    "ElementTerra2",
    "ElementGale1",
    "ElementGale2",
    "ElementHydro1",
    "ElementHydro2",
    "ElementFlame1",
    "ElementFlame2",
    -- Payload
    "Payload1",
    "Payload2",
    "Payload3",
    "Payload4",
    "Payload5"
}

GameUpgrades.AllowedBonuses = {
    "Economy1",
    "Economy2",
    "Dot1",
    "Dot2",
    "Summon1",
    "Summon2",
    "Buff1",
    "FollowUp1",
    "FollowUp2",
    "Elemental1",
    "Elemental2",
    "Elemental3",
    "ElementalNeutral",
    "ElementalDark",
    "ElementalStorm",
    "ElementalLight",
    "ElementalTerra",
    "ElementalGale",
    "ElementalHydro",
    "ElementalFlame",
    "Payload1",
    "Payload2"
}

function GameUpgrades:GetBoostedWeights(luckBonus: number): { [string]: number }
    local weights = table.clone(GameUpgrades.RarityWeights)
    if luckBonus <= 0 then
        return weights
    end
    local boost = luckBonus / 100
    weights.Epic = math.floor(weights.Epic * (1 + boost))
    weights.Legendary = math.floor(weights.Legendary * (1 + boost * 2))
    weights.Mythic = math.floor(weights.Mythic * (1 + boost * 3))
    return weights
end

function GameUpgrades:RollOptions(
    count: number?,
    excludeKeys: { [string]: true }?,
    sameRarity: boolean?,
    forcedRarity: string?,
    overrideWeights: {}?,
    totalElements: { [string]: number }?,
    setWeightBoosts: { [string]: number }
): { {} }
    local weights = overrideWeights or GameUpgrades.RarityWeights
    local totalElements = totalElements or {}
    count = count or 2
    excludeKeys = excludeKeys or {}

    local allCards = GameUpgradesInfo.Cards
    local lockedRarity = forcedRarity

    if sameRarity and not lockedRarity then
        local availableRarities = {}
        for key, info in allCards do
            if GameUpgrades.AllowedCards and not table.find(GameUpgrades.AllowedCards, key) then
                continue
            end
            if excludeKeys[key] then
                continue
            end
            availableRarities[info.Rarity] = true
        end

        local rarityPlan = LootPlan.newSingle()
        for rarity in availableRarities do
            rarityPlan:AddLoot(rarity, weights[rarity] or 1)
        end

        if rarityPlan.LootCount > 0 then
            lockedRarity = rarityPlan:GetRandomLoot()
        end
    end

    -- Pre-select one element card to insert into the pool separately.
    local preSelectedElementCard
    local elementalPlan = LootPlan.newSingle()
    for key, info in allCards do
        if GameUpgrades.AllowedCards and not table.find(GameUpgrades.AllowedCards, key) then
            continue
        end
        if excludeKeys[key] then
            continue
        end
        if lockedRarity and info.Rarity ~= lockedRarity then
            continue
        end
        if not string.match(key, "^Element") then
            continue
        end

        local element = string.match(key, "^Element(%a+)")
        local elementCount = element and totalElements[element] or 0
        local weight = weights[info.Rarity] or 1
        weight = weight * (1 + elementCount)
        elementalPlan:AddLoot(key, weight)
    end
    if elementalPlan.LootCount > 0 then
        preSelectedElementCard = elementalPlan:GetRandomLoot()
    end

    local plan = LootPlan.newSingle()
    for key, info in allCards do
        if GameUpgrades.AllowedCards and not table.find(GameUpgrades.AllowedCards, key) then
            continue
        end
        if excludeKeys[key] then
            continue
        end
        if lockedRarity and info.Rarity ~= lockedRarity then
            continue
        end
        if string.match(key, "^Element") and key ~= preSelectedElementCard then
            continue
        end

        local weight = weights[info.Rarity] or 1

        if setWeightBoosts and info.Sets then
            for _, setName in info.Sets do
                local boost = setWeightBoosts[setName]

                if not boost then
                    continue
                end

                weight *= (1 + boost / 100)
            end
        end

        plan:AddLoot(key, weight)
        -- plan:AddLoot(key, weights[info.Rarity] or 1)
    end

    if plan.LootCount == 0 then
        return {}
    end

    local chosen = {}
    local usedKeys = {}
    local attempts = 0
    local maxAttempts = math.max(plan.LootCount * 3, count * 10)
    while #chosen < count and attempts < maxAttempts do
        attempts += 1
        local key = plan:GetRandomLoot()
        if not key or usedKeys[key] then
            continue
        end

        usedKeys[key] = true
        table.insert(chosen, key)
    end

    return chosen
end

return GameUpgrades
