local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Information = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Information"))
local TableUtils = require(ReplicatedStorage.Shared.Utils.Table)

return function(registry)
    local list = TableUtils.Keys(Information.Expeditions.StatAnvils.Rarities)
    table.insert(list, "Secret")
    registry:RegisterType(
        "expeditionAnvilStatRarity",
        registry.Cmdr.Util.MakeEnumType("expeditionAnvilStatRarity", list)
    )
end
