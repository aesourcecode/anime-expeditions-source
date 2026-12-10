local Info = {}

Info.Summonable = { "Standard", "Mini" } -- banner index
Info.DisplayName = "Ichiraku"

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
        DelayBeforeAttack = 0.5 + 0.3 + 0.32,
        DelayAfterAttack = 1
    },

    ["Skill2"] = {
        DelayBeforeAttack = 0.3 + 0.67 + 0.25
    }
}

return Info
