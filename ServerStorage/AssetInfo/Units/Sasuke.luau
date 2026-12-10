local Info = {}

Info.Summonable = { "Standard", "Mini" }
Info.DisplayName = "Sasuke"
Info.PlacementType = "Ground"

Info.Type = "Unit"
Info.Rarity = "Rare"
Info.ViewportOffset = CFrame.new(0, 0.7, -0.4)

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
        DelayBetweenTicks = 0, -- total time / ticks
        Ticks = 1,

        DelayBeforeAttack = 0.4 + 0.2 + 0.45 + 0.3 + 0.3,
        DelayAfterAttack = 1
        -- CastHitboxAfterAttack = true
    }
}

return Info
