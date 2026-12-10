local Info = {}

Info.Summonable = { "Standard", "Mini" }
Info.DisplayName = "Sabo"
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
        DelayBeforeAttack = 0.3 + 0.6 + 0.5,
        DelayAfterAttack = 0.5,

        DelayBetweenTicks = 0.25,
        Ticks = 3
    },

    ["Skill2"] = {
        DelayBeforeAttack = 0.65 + 0.3 + 0.4,
        DelayAfterAttack = 0.833,

        Ticks = 3,
        DelayBetweenTicks = 0.3
    },

    ["Skill3"] = {
        DelayBeforeAttack = 0.5 + 0.575,
        DelayAfterAttack = 0.833,

        Ticks = 3,
        DelayBetweenTicks = 0.4
    },

    ["Skill4"] = {
        DelayBeforeAttack = 2.2 + 0.15,
        DelayAfterAttack = 1,

        Ticks = 3,
        DelayBetweenTicks = 0.15
    }
}

return Info
