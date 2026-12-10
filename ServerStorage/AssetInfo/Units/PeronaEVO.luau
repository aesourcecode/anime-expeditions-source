-- Skill timings are looked up by the EVO's own name, but its VFX are Perona's (the client
-- strips "EVO"), so the timings are shared rather than duplicated. Only SkillInfo and
-- ViewportOffset are shared: returning Perona's whole table would make both units one
-- asset entry
local peronaInfo = require(script.Parent.Perona)

return {
    ViewportOffset = peronaInfo.ViewportOffset,
    SkillInfo = peronaInfo.SkillInfo
}
