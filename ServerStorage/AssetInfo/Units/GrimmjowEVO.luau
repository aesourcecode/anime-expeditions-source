local Info = {}

Info.Summonable = {}
Info.DisplayName = "Unit"
Info.PlacementType = "Ground"

Info.Type = "Unit"
Info.Rarity = "Secret"

--
Info.Archetype = "Physical"
Info.Element = "Terra"
Info.PlacementLimit = 4

Info.UpgradeInfo = {}

Info.SkillInfo = {
    ["Skill1"] = {
        DelayBeforeAttack = 1.1,
        DelayBetweenTicks = 0.15,
        Ticks = 3,

        DelayAfterAttack = 0.5
    },

    ["Skill2"] = {
        DelayBeforeAttack = 2.75,
        DelayBetweenTicks = 0,
        Ticks = 1,

        DelayAfterAttack = 0.5
    },

    ["Skill3"] = {
        DelayBeforeAttack = 1.15,
        DelayBetweenTicks = 0.133,
        Ticks = 3,

        DelayAfterAttack = 0.5
    },

    ["Roar"] = {
        DelayBeforeAttack = 0.65,
        DelayBetweenTicks = 0.25,
        Ticks = 4,

        DelayAfterAttack = 0.5
    }
}

return Info
