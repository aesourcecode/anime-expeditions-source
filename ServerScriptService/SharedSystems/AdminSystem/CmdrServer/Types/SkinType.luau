local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Information = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Information"))

return function(registry)
    local list = Information:GetCommandAssetList("Skin")
    registry:RegisterType("skin", registry.Cmdr.Util.MakeEnumType("skin", list))
end
