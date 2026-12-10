local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Information = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Information"))
local TableUtils = require(ReplicatedStorage.Shared.Utils.Table)

return function(registry)
    local list = TableUtils.Keys(Information.Expeditions.Buildings)
    table.insert(list, 1, "All")

    local registryType =
        registry.Cmdr.Util.MakeListableType(registry.Cmdr.Util.MakeEnumType("expeditionBuildingType", list))
    registry:RegisterType("expeditionBuildingType", registryType)
end
