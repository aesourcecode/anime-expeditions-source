local Info = {}

Info.Summonable = { "Standard", "Mini" }
Info.DisplayName = "Ice Queen"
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
        Range = 20,
        SPA = 2,

        -- Hitbox
        HitboxType = "Cone",
        HitboxSize = 60,

        -- Abilities
        Abilities = {}
    }
}

Info.SkillInfo = {
    ["Skill1"] = {
        DelayBeforeAttack = 0.5 + 0.75,
        DelayBetweenTicks = 0,
        Ticks = 1,

        DelayAfterAttack = 1,
        AttackSpeed = 1
    },

    ["Skill2"] = {
        DelayBeforeAttack = 0.6 + 0.2 + 0.2,
        DelayBetweenTicks = 0,
        Ticks = 1,

        DelayAfterAttack = 1,
        AttackSpeed = 1
    },

    ["Skill3"] = {
        DelayBeforeAttack = 1.1,
        DelayBetweenTicks = 0,
        Ticks = 1,

        DelayAfterAttack = 1,
        AttackSpeed = 1
    }
}

return Info
