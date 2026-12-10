local Info = {}

Info.Summonable = {}
Info.DisplayName = "Hinata"

Info.PlacementType = "Ground"

Info.Type = "Unit"
Info.Rarity = "Secret"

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
        Range = 20,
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
        DelayBeforeAttack = 0.7 + 0.8,
        DelayBetweenTicks = 0.5375,
        Ticks = 4,

        DelayAfterAttack = 0.5,
        AttackSpeed = 1.2
    },

    ["Skill2"] = {
        DelayBeforeAttack = 1.2 + 0.4 + 0.04 + 2,
        DelayBetweenTicks = 0,
        Ticks = 1,

        DelayAfterAttack = 0.5,
        AttackSpeed = 1.2
    },

    ["Skill3"] = {
        DelayBeforeAttack = 0.95 + 1.6 + 0.6 + 0.4,
        DelayBetweenTicks = 0,
        Ticks = 1,

        DelayAfterAttack = 0.5,
        AttackSpeed = 1.2
    },

    ["Skill4"] = {
        DelayBeforeAttack = 0.99,
        DelayBetweenTicks = { 0.6, 0.64, 0.65 + 2, 0 },
        Ticks = 4,

        DelayAfterAttack = 1,
        AttackSpeed = 1.2
    }
}

return Info
