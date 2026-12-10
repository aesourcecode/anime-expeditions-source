local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Information = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Information"))

return function(registry)
    local list = Information:GetCommandAssetList("Payload")
    registry:RegisterType("payload", registry.Cmdr.Util.MakeEnumType("payload", list))
end
