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
        DelayBeforeAttack = 0.5 + 0.15 + 0.68 + 0.22,

        DelayBetweenTicks = 0.15,
        Ticks = 3,

        DelayAfterAttack = 1,
        AttackSpeed = 1
    },

    ["Skill2"] = {
        DelayBeforeAttack = 2.2 + 0.15 + 1.1,
        DelayBetweenTicks = 0,

        Ticks = 1,
        DelayAfterAttack = 0.5,
        AttackSpeed = 1
    }
}

return Info
