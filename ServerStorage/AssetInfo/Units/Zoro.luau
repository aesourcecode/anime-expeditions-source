local Info = {}

Info.Summonable = { "Standard", "Mini" }
Info.DisplayName = "Zoro"
Info.PlacementType = "Ground"

Info.Type = "Unit"
Info.Rarity = "Epic"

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
        DelayBeforeAttack = 0.9,

        DelayBetweenTicks = 0.7 / 4,
        Ticks = 4,

        DelayAfterAttack = 0.5
    },

    ["Skill2"] = {
        DelayBeforeAttack = 1 + 0.67 + 0.1,

        DelayBetweenTicks = 0,
        Ticks = 1,

        DelayAfterAttack = 1
    }
}

return Info
