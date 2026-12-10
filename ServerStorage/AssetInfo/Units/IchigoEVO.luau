local Info = {}

Info.Summonable = {} -- banner index
Info.DisplayName = "Zoro"

Info.PlacementType = "Ground"

Info.Type = "Unit"
Info.Rarity = "Legendary"

--
Info.Archetype = "Physical"
Info.Element = "Terra"
Info.PlacementLimit = 4

Info.UpgradeInfo = {
    [0] = {
        -- AttackInfo
        SkillName = "Skill1",
        DisplayName = "Sword Lunge",

        -- Stats
        Cost = 500,
        Damage = 100,
        Range = 10,
        SPA = 5,

        -- Hitbox
        HitboxType = "Circle",
        HitboxSize = 10,

        -- Abilities
        Abilities = {}
    }
}

Info.SkillInfo = {
    ["Skill1"] = {
        DelayBeforeAttack = 0.3 + 0.0745,
        DelayBetweenTicks = 0.3,
        Ticks = 4,

        DelayAfterAttack = 0.5
    },
    ["Skill2"] = {
        DelayBeforeAttack = 0.725,
        DelayBetweenTicks = 0.116,
        Ticks = 3,

        DelayAfterAttack = 0.5
    },
    ["Skill3"] = {
        DelayBeforeAttack = 1 + 0.25 + 0.15 + 0.35,
        DelayBetweenTicks = 1,
        Ticks = 1,

        DelayAfterAttack = 0.5
    },
    ["Skill4"] = {
        DelayBeforeAttack = 0.7 + 0.575 + 0.1,
        DelayBetweenTicks = 1,
        Ticks = 1,

        DelayAfterAttack = 0.5
    }
}

return Info
