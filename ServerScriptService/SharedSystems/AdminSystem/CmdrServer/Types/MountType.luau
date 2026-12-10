local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Information = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Information"))

return function(registry)
    local list = Information:GetCommandAssetList("Mount")
    registry:RegisterType("mount", registry.Cmdr.Util.MakeEnumType("mount", list))
end
