local Badges = {}

Badges.List = {
    ["OneTap"] = {
        Id = 2433022622814194,
        Title = "OneTapTitle"
    },
    ["DivineFortune"] = {
        Id = 891535335370845,
        Title = "DivineFortuneTitle"
    },
    ["Ztrifecta"] = {
        Id = 3834574805988592,
        Title = "ZtrifectaTitle"
    }
}

Badges.Conditions = {
    ["OneTap"] = {
        Trait = "Unbound",
        TraitRollAmount = 1
    },
    ["DivineFortune"] = {
        BannerID = "Standard",
        AssetRarity = "Secret",
        Shiny = true
    },
    ["Ztrifecta"] = {
        Locked = false,
        HighestGradeOrder = 1,
        RolledStatCount = 3 -- roll 3 stats with 1 roll
        -- StatRollAmount = 1, -- roll 1 stat with 1 roll, not necessary because locked ==
        -- false
    }
}

return Badges
