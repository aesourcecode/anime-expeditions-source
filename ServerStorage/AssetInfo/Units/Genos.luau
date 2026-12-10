local Info = {}

Info.Summonable = { "Standard", "Mini" }
Info.DisplayName = "Genos"
Info.PlacementType = "Ground"

Info.Type = "Unit"
Info.Rarity = "Legendary"
Info.ViewportOffset = CFrame.new(-0.2, 0.5, 0)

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
        DelayBeforeAttack = 0.2,
        DelayAfterAttack = 1,

        DelayBetweenTicks = 0.59,
        Ticks = 3
    },

    ["Skill2"] = {
        DelayBeforeAttack = 0.2 + 0.3 + 0.5 + 0.25,
        DelayAfterAttack = 1,

        DelayBetweenTicks = 0,
        Ticks = 1
    }
}

return Info
