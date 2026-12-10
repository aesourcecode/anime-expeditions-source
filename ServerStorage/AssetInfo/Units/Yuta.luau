local Info = {}

Info.Summonable = { "Standard", "Mini" }
Info.DisplayName = "Yuta"
Info.PlacementType = "Ground"

Info.Type = "Unit"
Info.Rarity = "Mythic"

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
        DelayBeforeAttack = 0.25 + 0.3 + 0.26,

        DelayBetweenTicks = 0,
        Ticks = 1,

        DelayAfterAttack = 1.2
    },

    ["Skill2"] = {
        DelayBeforeAttack = 0.45 + 0.05 + 0.2 + 0.25 + 0.25,

        DelayBetweenTicks = 0,
        Ticks = 1,

        DelayAfterAttack = 1.2
    },

    ["Skill3"] = {
        DelayBeforeAttack = 0.8 + 0.5,
        DelayBetweenTicks = 0.1,
        Ticks = 2,

        DelayAfterAttack = 0.5
    },

    ["Skill4"] = {
        DelayBeforeAttack = 1 + 0.7,
        DelayBetweenTicks = 0.19,
        Ticks = 3,
        DelayAfterAttack = 0.5
    }
}

return Info
