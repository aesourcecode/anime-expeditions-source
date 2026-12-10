local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Information = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Information"))

return function(registry)
    local list = Information:GetCommandAssetList("Title")
    registry:RegisterType("title", registry.Cmdr.Util.MakeEnumType("title", list))
end
