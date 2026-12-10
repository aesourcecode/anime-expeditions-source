local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Information = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Information"))
local TableUtils = require(ReplicatedStorage.Shared.Utils.Table)

return function(registry)
    local list = TableUtils.Keys(Information.Expeditions.NodeTypes)
    registry:RegisterType("expeditionnodetype", registry.Cmdr.Util.MakeEnumType("expeditionnodetype", list))
end
