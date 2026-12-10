-- Skill timings are looked up by the EVO's own name, but its VFX are Starrk's (the client
-- strips "EVO"), so the timings are shared rather than duplicated. Only SkillInfo is
-- shared: returning Starrk's whole table would make both units one asset entry
return {
    SkillInfo = require(script.Parent.Starrk).SkillInfo
}
