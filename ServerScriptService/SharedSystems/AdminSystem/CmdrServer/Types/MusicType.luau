local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Information = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Information"))

return function(registry)
    local list = Information:GetCommandAssetList("Music")
    registry:RegisterType("music", registry.Cmdr.Util.MakeEnumType("music", list))
end
