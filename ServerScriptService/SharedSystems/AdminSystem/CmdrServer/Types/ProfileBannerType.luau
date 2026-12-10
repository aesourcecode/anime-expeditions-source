local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Information = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Information"))

return function(registry)
    local list = Information:GetCommandAssetList("ProfileBanner")
    registry:RegisterType("profileBanner", registry.Cmdr.Util.MakeEnumType("profileBanner", list))
end
