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
        DelayBeforeAttack = 1.1 + 0.2,
        DelayBetweenTicks = 0.8 / 4,
        Ticks = 4,

        DelayAfterAttack = 1.5,
        AttackSpeed = 1
    }
}

return Info
