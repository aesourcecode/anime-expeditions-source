local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Information = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Information"))
local TableUtils = require(ReplicatedStorage.Shared.Utils.Table)

return function(registry)
    local list = TableUtils.Keys(Information.Expeditions.StatAnvils.Stats)
    registry:RegisterType("expeditionAnvilStat", registry.Cmdr.Util.MakeEnumType("expeditionAnvilStat", list))
end
