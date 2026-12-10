local Info = {}

Info.Summonable = {} -- banner index
Info.DisplayName = "Ban"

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
        DelayBeforeAttack = 0.3 + 0.15 + 0.4,
        DelayBetweenTicks = 0.33,
        Ticks = 3,

        DelayAfterAttack = 0.5,
        AttackSpeed = 1
    },

    ["Skill2"] = {
        DelayBeforeAttack = 2,
        DelayBetweenTicks = 0.416,
        Ticks = 3,

        DelayAfterAttack = 0.5,
        AttackSpeed = 1
    },

    ["Skill3"] = {
        DelayBeforeAttack = 1 + 0.3 + 0.15 + 0.7 + 0.3 + 1,
        DelayBetweenTicks = 0,
        Ticks = 1,

        DelayAfterAttack = 0.5,
        AttackSpeed = 1
    },

    ["Skill4"] = {
        DelayBeforeAttack = 0.6 + 0.6,
        DelayBetweenTicks = 0.333,
        Ticks = 3,

        DelayAfterAttack = 0.5,
        AttackSpeed = 1
    }
}

return Info
