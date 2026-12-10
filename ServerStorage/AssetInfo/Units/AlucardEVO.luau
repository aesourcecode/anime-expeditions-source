-- Skill timings are looked up by the EVO's own name, but its VFX are Alucard's (the
-- client strips "EVO"), so the timings are shared rather than duplicated. Only SkillInfo
-- is shared: returning Alucard's whole table would make both units one asset entry.
-- ViewportOffset is its own, since only the base unit is tilted
return {
    ViewportOffset = CFrame.new(0, 0.8, 0),
    SkillInfo = require(script.Parent.Alucard).SkillInfo
}
