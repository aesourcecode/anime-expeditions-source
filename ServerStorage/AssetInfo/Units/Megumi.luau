local Info = {}

Info.Summonable = {}
Info.DisplayName = "Unit"
Info.PlacementType = "Ground"

Info.Type = "Unit"
Info.Rarity = "Secret"

--
Info.Archetype = "Physical"
Info.Element = "Terra"
Info.PlacementLimit = 4

Info.UpgradeInfo = {}

Info.SkillInfo = {
    ["Skill1"] = {
        DelayBeforeAttack = 2.5,
        DelayBetweenTicks = 2.5 / 4,
        Ticks = 3,

        DelayAfterAttack = 0.4,
        AttackSpeed = 1.2
    },
    ["Skill2"] = {
        DelayBeforeAttack = 0.65 + 0.25 + 0.7 + 0.05,
        DelayBetweenTicks = 0.225,
        Ticks = 2,

        DelayAfterAttack = 0.4,
        AttackSpeed = 1
    }
}

--[[
DelayBeforeAttack = 0.55 + 0.55 + 0.45, DelayBetweenTicks = {.35, .55, 0}, Ticks = 3,

        DelayAfterAttack = 1.5,
]]

return Info
