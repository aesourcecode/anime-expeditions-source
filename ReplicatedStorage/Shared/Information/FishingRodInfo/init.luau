local FishingRodInfo = {}

FishingRodInfo.FishingRanks = require(script.FishingRanks)
FishingRodInfo.FishLootPool = require(script.FishLootPool)

FishingRodInfo.DEFAULT_PARAMETERS = {
    Length = { 5, 10 },
    Acceleration = 0.5,
    Speed = 1,
    MovementFrequency = { 1, 2.2 },
    Tracking = { 1, 1 }
}

-- Fallback rarity to milestone experience from fishing up loot
FishingRodInfo.MilestoneExpPerRarity = {
    Rare = 10,
    Epic = 20,
    Legendary = 30,
    Mythic = 50,
    Exclusive = 75,
    Secret = 150
}

-- Selling Info
FishingRodInfo.SellRarityValue = {
    Rare = 1,
    Epic = 1.5,
    Legendary = 2,
    Mythic = 2.5,
    Exclusive = 3,
    Secret = 3.5
}

const SELL_MULTIPLIER = 1.1
const SELL_BASE_REWARDS = {
    { Asset = "SummerCurrency", Amount = 5 }
}

function FishingRodInfo:GetSellRewards(fishData: {}, fishInfo: {}): {}
    local rarity = fishInfo.Rarity or "Rare"
    local quality: number = fishData.Quality
    local length: number = fishData.Length

    local rarityValue = FishingRodInfo.SellRarityValue[rarity]
    local multiplier = rarityValue * (1 + quality) * (1 + length * SELL_MULTIPLIER)

    local rewards = {}
    for _, rewardEntry in SELL_BASE_REWARDS do
        local entry = table.clone(rewardEntry)
        entry.Amount = math.floor(entry.Amount * multiplier)
        table.insert(rewards, entry)
    end
    return rewards
end

return FishingRodInfo
