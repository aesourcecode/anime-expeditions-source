local Info = {}

Info.ViewportOffset = CFrame.new(0, 2, -6)

-- Only SkillInfo is read from here; everything else comes from the sheet. StarrkPassive3
-- spawns these. The wolf runs at its target for 2s (UnitVisualEffects/StarrkWolf/Skill1),
-- explodes once on arrival, and is removed as soon as the attack ends.
Info.SkillInfo = {
    ["Skill1"] = {
        DelayBeforeAttack = 2,
        DelayBetweenTicks = 0,
        Ticks = 1,

        DelayAfterAttack = 0
    }
}

return Info
