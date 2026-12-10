local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Information = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Information"))
local TableUtils = require(ReplicatedStorage.Shared.Utils.Table)

return function(registry)
    local list = TableUtils.Keys(Information.Expeditions.Potions)

    table.insert(list, "ExpeditionRepair")
    table.insert(list, "ExpeditionStatAnvil")
    table.insert(list, "ExpeditionTome")

    table.sort(list)

    registry:RegisterType("expeditionHotbarItem", registry.Cmdr.Util.MakeEnumType("expeditionHotbarItem", list))
end
