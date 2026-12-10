local FusionInfo = {
    MaxStar = 3,
    RequiredDuplicates = 2,
    EligibleRarities = { Mythic = true, Secret = true, Exclusive = true },
    StarStatBonuses = {
        [1] = { Damage = 0, SPAReduction = 0, Range = 0 },
        [2] = { Damage = 2.0, SPAReduction = 0.10, Range = 0.10 },
        [3] = { Damage = 8.0, SPAReduction = 0.25, Range = 0.30 }
    },
    BuffSourceText = "SummerFishingFusion"
}
return FusionInfo
