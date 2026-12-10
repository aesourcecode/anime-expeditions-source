local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Information = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Information"))
local TableUtils = require(ReplicatedStorage.Shared.Utils.Table)

return function(registry)
    local list = TableUtils.Keys(Information.GameUpgradesInfo.CardSetBonuses)
    registry:RegisterType("expeditionbonuskey", registry.Cmdr.Util.MakeEnumType("expeditionbonuskey", list))
end
