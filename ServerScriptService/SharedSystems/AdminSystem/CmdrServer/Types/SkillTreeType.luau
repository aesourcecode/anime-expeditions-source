--[[

SkillTreeType

Registers the "skillTree" Cmdr type, an enum of every expedition skill tree id.

--]]

const SkillTrees = require("@game/ReplicatedStorage/Shared/Information/SkillTrees")

return function(registry)
    registry:RegisterType("skillTree", registry.Cmdr.Util.MakeEnumType("skillTree", SkillTrees.getTreeIds()))
end
