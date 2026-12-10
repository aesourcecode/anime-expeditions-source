local Info = {}

Info.Summonable = { "Standard", "Mini" } -- banner index
Info.DisplayName = "Gray"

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
        DelayBeforeAttack = 0.7 + 1 + 0.7,
        DelayBetweenTicks = 0,
        Ticks = 1,

        DelayAfterAttack = 1.5,
        AttackSpeed = 1.5
    },

    ["Skill2"] = {
        DelayBeforeAttack = 0.7 + 0.5 + 0.2 + 0.5 + 0.5,
        DelayBetweenTicks = 0,
        Ticks = 1,

        DelayAfterAttack = 1,
        AttackSpeed = 1.5
    }
}

return Info
