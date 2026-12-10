local Info = {}

Info.Summonable = {} -- banner index
Info.DisplayName = "Test"

Info.Type = "Unit"
Info.Rarity = "Legendary"

Info.UpgradeInfo = {}

Info.SkillInfo = {
    ["Skill1"] = {
        DelayBeforeAttack = 0.5 + 0.15 + 0.23,
        DelayBetweenTicks = 0.23,
        Ticks = 2,

        DelayAfterAttack = 0.5,
        AttackSpeed = 1
    }
}

return Info
