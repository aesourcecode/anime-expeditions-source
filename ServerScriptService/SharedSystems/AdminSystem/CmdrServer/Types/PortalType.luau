local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Information = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Information"))

return function(registry)
    local list = Information:GetCommandAssetList("Portal")
    registry:RegisterType("portal", registry.Cmdr.Util.MakeEnumType("portal", list))
end
