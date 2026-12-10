local Info = {}

Info.Summonable = { "Standard", "Mini" }
Info.DisplayName = "Genos"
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
        DelayBeforeAttack = 0.4 + 0.2 + 0.25 + 0.2,
        DelayBetweenTicks = 0,
        Ticks = 1,

        DelayAfterAttack = 1,
        AttackSpeed = 1
    },

    ["Skill2"] = {
        DelayBeforeAttack = 0.4 + 0.25 + 0.25,
        DelayBetweenTicks = 0.65 / 4,
        Ticks = 4,

        DelayAfterAttack = 1,
        AttackSpeed = 1
    },

    ["Skill3"] = {
        DelayBeforeAttack = 0.5,
        DelayBetweenTicks = 0,
        Ticks = 1,

        DelayAfterAttack = 1,
        AttackSpeed = 1
    }
}

return Info
