local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Information = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Information"))

return function(registry)
    local list = Information:GetCommandAssetList("Accessory")
    registry:RegisterType("accessory", registry.Cmdr.Util.MakeEnumType("accessory", list))
end
