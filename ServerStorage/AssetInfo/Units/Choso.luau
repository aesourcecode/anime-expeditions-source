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
        DelayBeforeAttack = 0.85 + 0.1 + 0.05 + 0.6,
        DelayBetweenTicks = 0.187,
        Ticks = 4,

        DelayAfterAttack = 0.5
    },

    ["Skill2"] = {
        DelayBeforeAttack = 0.5 + 0.5 + 0.5 + 0.01,
        DelayBetweenTicks = 0.15,
        Ticks = 4,

        DelayAfterAttack = 0.5
    },

    ["Skill3"] = {
        DelayBeforeAttack = 1.06,
        DelayBetweenTicks = 0.666,
        Ticks = 3,

        DelayAfterAttack = 0.5
    },

    ["PiercingBlood"] = {
        DelayBeforeAttack = 1.06,
        DelayBetweenTicks = 1,
        Ticks = 10,

        DelayAfterAttack = 0.5
    }
}

return Info
