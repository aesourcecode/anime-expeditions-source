local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Information = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Information"))

return function(registry)
    local list = Information:GetCommandAssetList("Equipment")
    registry:RegisterType("equipment", registry.Cmdr.Util.MakeEnumType("equipment", list))
end
