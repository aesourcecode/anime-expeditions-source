local Info = {}

Info.Summonable = { "Standard", "Mini" }
Info.DisplayName = "Utahime"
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
        DelayBeforeAttack = 0.27 + 0.2,
        DelayBetweenTicks = { 0.33, 0.65, 0.4, 0.1 },
        Ticks = 4,

        DelayAfterAttack = 1
    },

    ["Skill2"] = {
        DelayBeforeAttack = 0.4 + 0.43,
        DelayBetweenTicks = { 0.44, 0.45, 0.11 },

        Ticks = 3,

        DelayAfterAttack = 1
    }
}

return Info
