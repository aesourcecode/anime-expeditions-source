local BannerMilestones = {}

BannerMilestones.BeniBossRushBanner = {
    [1] = {
        [40] = {
            { Asset = "TraitReroll", Amount = 5 },
            { Asset = "StatReroll", Amount = 5 },
            { Asset = "StatLock", Amount = 5 }
        },
        [90] = {
            { Asset = "StatReroll", Amount = 5 },
            { Asset = "EquipmentReroll", Amount = 5 }
        },
        [170] = {
            { Asset = "TraitReroll", Amount = 5 },
            { Asset = "EquipmentLock", Amount = 5 },
            { Asset = "EquipmentReroll", Amount = 5 }
        },
        [250] = {
            { Asset = "StatReroll", Amount = 10 },
            { Asset = "EquipmentReroll", Amount = 10 },
            { Asset = "StatLock", Amount = 5 },
            { Asset = "EquipmentLock", Amount = 5 }
        }
    }
}

return BannerMilestones
