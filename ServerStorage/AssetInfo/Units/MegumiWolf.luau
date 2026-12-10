local Info = {}

Info.Summonable = {} -- banner index
Info.DisplayName = "Test"

Info.Type = "Unit"
Info.Rarity = "Legendary"

Info.UpgradeInfo = {}

Info.SkillInfo = {
    ["Skill1"] = {
        DelayBeforeAttack = 0.2 + 0.4 + 0.2 + 0.7,
        DelayBetweenTicks = 0,
        Ticks = 1,

        DelayAfterAttack = 0.5,
        AttackSpeed = 1
    }
}

return Info
