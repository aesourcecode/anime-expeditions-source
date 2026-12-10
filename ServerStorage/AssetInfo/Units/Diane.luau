local Info = {}

Info.Summonable = { "Standard", "Mini" }
Info.DisplayName = "Diane"
Info.PlacementType = "Ground"

Info.Type = "Unit"
Info.Rarity = "Mythic"
Info.ViewportOffset = CFrame.Angles(0, math.rad(10), 0)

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
        DelayBeforeAttack = 0.75 + 1,
        DelayBetweenTicks = 0,
        Ticks = 1,

        DelayAfterAttack = 1,
        AttackSpeed = 1
    },

    ["Skill2"] = {
        DelayBeforeAttack = 0.65 + 0.6,
        DelayBetweenTicks = 1 / 4,
        Ticks = 4,

        DelayAfterAttack = 1,
        AttackSpeed = 1
    },

    ["Skill3"] = {
        DelayBeforeAttack = 0.65 + 1 + 0.6 + 0.8 + 0.55 + 0.1 + 0.5 + 0.35 + 0.35 + 0.25, -- T-T
        DelayBetweenTicks = 0,
        Ticks = 1,

        DelayAfterAttack = 1,
        AttackSpeed = 1
    },

    ["RockStorm"] = {
        DelayBeforeAttack = 0.75,
        DelayBetweenTicks = 0,
        Ticks = 1,

        DelayAfterAttack = 1,
        AttackSpeed = 1
    }
}

return Info
