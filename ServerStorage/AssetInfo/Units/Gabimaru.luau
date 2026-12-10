local Info = {}

Info.Summonable = { "Standard", "Mini" }
Info.DisplayName = "Hollow"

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
        Abilities = {},

        -- Status Effects
        StatusEffects = {},

        Unsellable = false :: boolean?,
        SellMultiplier = nil :: number?
    }
}

Info.SkillInfo = {
    ["Skill1"] = {
        DelayBeforeAttack = 0.1 + 0.85 + 0.25,

        DelayBetweenTicks = 0.05,
        Ticks = 3,

        DelayAfterAttack = 1
    },

    ["Skill2"] = {
        DelayBeforeAttack = 0.67 + 0.2,

        DelayBetweenTicks = 0,
        Ticks = 1,

        DelayAfterAttack = 1
    },

    ["Skill3"] = {
        DelayBeforeAttack = 0.35,
        AttackSpeed = 1.35,

        DelayBetweenTicks = { 0.35 + 0.3, 0.3 + 0.35, 0.35, 1.2, 0 },
        Ticks = 5,

        DelayAfterAttack = 1
    },

    ["Skill4"] = {
        DelayBeforeAttack = 0.67 + 0.1,

        DelayBetweenTicks = 1 / 5,
        Ticks = 5,

        DelayAfterAttack = 1
    }
}

return Info
