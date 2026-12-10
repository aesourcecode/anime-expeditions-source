local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Information = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Information"))

return function(registry)
    local list = Information:GetCommandAssetList("Product")
    registry:RegisterType("product", registry.Cmdr.Util.MakeEnumType("product", list))
end
