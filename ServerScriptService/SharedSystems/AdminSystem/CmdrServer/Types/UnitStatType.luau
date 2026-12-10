local ReplicatedStorage = game:GetService("ReplicatedStorage")
local FusionConstants = require(ReplicatedStorage:WaitForChild("FusionPackage"):WaitForChild("Constants"))
local TableUtils = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Utils"):WaitForChild("Table"))

return function(registry)
    local list = TableUtils.Keys(FusionConstants.StatDisplayNames)
    registry:RegisterType("unitStatType", registry.Cmdr.Util.MakeEnumType("unitStatType", list))
end
