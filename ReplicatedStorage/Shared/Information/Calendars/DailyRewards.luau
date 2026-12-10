return {
    DisplayName = "Daily",
    Description = "Unlock FREE Rewards just by logging in every day!",
    RewardInterval = 24 * 60 * 60,
    Repeatable = true,

    Rewards = {
        [1] = { { Asset = "Gem", Amount = 1000 } },
        [2] = { { Asset = "Gem", Amount = 1250 } },
        [3] = { { Asset = "Gem", Amount = 1500 } },
        [4] = { { Asset = "Gem", Amount = 1750 } },
        [5] = { { Asset = "Gem", Amount = 2000 } },
        [6] = { { Asset = "Gem", Amount = 2500 } },
        [7] = { { Asset = "TraitReroll", Amount = 25 } }
    }
}
