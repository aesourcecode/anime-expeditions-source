local Potions = {}

export type PotionInfo = {
    BannerLuck: number?,
    Duration: number?,
    CanStack: boolean?
}

Potions.List = {
    ["LuckPotion"] = {
        Duration = 60 * 60,
        BannerLuck = 25,
        CanStack = true
    },
    ["SuperLuckPotion"] = {
        Duration = 60 * 60,
        BannerLuck = 50,
        CanStack = true
    }
}

function Potions:GetInfo(potionName: string): PotionInfo?
    return self.List[potionName]
end

return Potions
