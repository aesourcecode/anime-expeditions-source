local Info = {}

Info.Summonable = { "Standard", "Mini" }
Info.DisplayName = "Gray"

Info.PlacementType = "Ground"

Info.Type = "Unit"
Info.Rarity = "Legendary"

--
Info.Archetype = "Physical"
Info.Element = "Terra"
Info.PlacementLimit = 4

Info.UpgradeInfo = {}

Info.SkillInfo = {
    ["Skill1"] = {
        DelayBeforeAttack = 0.9,
        DelayBetweenTicks = 0.16,
        Ticks = 3,

        DelayAfterAttack = 0.5,
        AttackSpeed = 1
    },

    ["Skill2"] = {
        DelayBeforeAttack = 1.3,
        DelayBetweenTicks = 1,
        Ticks = 1,

        DelayAfterAttack = 0.5,
        AttackSpeed = 1
    }
}

return Info
