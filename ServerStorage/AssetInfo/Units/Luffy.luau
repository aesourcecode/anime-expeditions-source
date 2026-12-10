local Info = {}

Info.Summonable = { "Standard", "Mini" } -- banner index
Info.DisplayName = "Luffy"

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
        DelayBetweenTicks = 0,
        Ticks = 1,

        DelayBeforeAttack = 0.6 + 0.25,
        DelayAfterAttack = 1,
        CastHitboxAfterAttack = false
    }
}

return Info
