local FishingRanks = {}

FishingRanks.Ranks = {
    [1] = {
        DisplayName = "Beginner",
        Title = "FishingRank1Title"
    },
    [2] = {
        DisplayName = "Novice",
        Title = "FishingRank2Title",
        EventBoost = 40
    },
    [3] = {
        DisplayName = "Experienced",
        Title = "FishingRank3Title",
        EventBoost = 60
    },
    [4] = {
        DisplayName = "Veteran",
        Title = "FishingRank4Title",
        EventBoost = 80,
        AdditionalCurrency = 250,
        CurrencyCap = 5000
    },
    [5] = {
        DisplayName = "Master",
        Title = "FishingRank5Title",
        EventBoost = 90,
        AdditionalCurrency = 250,
        CurrencyCap = 7500
    },
    [6] = {
        DisplayName = "Grandmaster",
        Title = "FishingRank6Title",
        EventBoost = 100,
        AdditionalCurrency = 250,
        CurrencyCap = 10000
    }
}

FishingRanks.RarityToExp = {
    Rare = 6,
    Epic = 10,
    Legendary = 20,
    Mythic = 40,
    Secret = 100
}

FishingRanks.RankMaxExp = {
    [1] = 1000,
    [2] = 2500,
    [3] = 5000,
    [4] = 7500,
    [5] = 10000
}

function FishingRanks:GetMaxExpForRank(rank: number): number?
    return FishingRanks.RankMaxExp[rank]
end

function FishingRanks:GetRarityExperience(rarity: string): number
    return FishingRanks.RarityToExp[rarity] or 0
end

function FishingRanks:GetEventBoostFromRank(rank: number): number
    return rank and FishingRanks.Ranks[rank] and FishingRanks.Ranks[rank].EventBoost or 0
end

function FishingRanks:GetRankDisplayName(rank: number): string
    return rank and FishingRanks.Ranks[rank] and FishingRanks.Ranks[rank].DisplayName or "Beginner"
end

function FishingRanks:GetAdditionalCurrencyForRank(rank: number): number
    return rank and FishingRanks.Ranks[rank] and FishingRanks.Ranks[rank].AdditionalCurrency or 0
end

function FishingRanks:GetCurrencyCapForRank(rank: number): number?
    return rank and FishingRanks.Ranks[rank] and FishingRanks.Ranks[rank].CurrencyCap
end

return FishingRanks
