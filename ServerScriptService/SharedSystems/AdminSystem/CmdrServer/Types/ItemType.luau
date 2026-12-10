local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Information = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Information"))

return function(registry)
    local list = Information:GetCommandAssetList("Item")
    table.insert(list, "SpriteAll")
    table.insert(list, "AOEColorAll")
    registry:RegisterType("item", registry.Cmdr.Util.MakeEnumType("item", list))
end
