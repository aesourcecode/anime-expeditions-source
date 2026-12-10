local Info = {}

Info.Summonable = {}
Info.DisplayName = "KenpachiEVO"
Info.PlacementType = "Ground"

Info.Type = "Unit"
Info.Rarity = "Secret"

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
        Range = 20,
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
        DelayBeforeAttack = 0.7,
        DelayBetweenTicks = 0,

        Ticks = 1,
        DelayAfterAttack = 1,
        AttackSpeed = 1
    },

    ["Skill2"] = {
        DelayBeforeAttack = 0.4 + 0.31 + 0.05,
        DelayBetweenTicks = 0.4,
        Ticks = 2,

        DelayAfterAttack = 1.5,
        AttackSpeed = 1
    },

    ["Skill3"] = {
        DelayBeforeAttack = 0.75 + 0.4,
        DelayBetweenTicks = 0,
        Ticks = 1,

        DelayAfterAttack = 1,
        AttackSpeed = 1
    },

    -- Way of the Sword: used by $KenpachiEquipment2Passive1 stun Follow-Up. No sheet row
    -- lists Skill4, so its name comes from here for the stats panel (Unit.SetShownSkill)
    ["Skill4"] = {
        DisplayName = "Way of the Sword",
        DelayBeforeAttack = 0.7 + 0.9,
        DelayBetweenTicks = 1.2,
        Ticks = 3,

        DelayAfterAttack = 1,
        AttackSpeed = 1
    }
}

return Info
