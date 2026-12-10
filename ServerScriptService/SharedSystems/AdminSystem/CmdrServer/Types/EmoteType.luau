local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Information = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Information"))

return function(registry)
    local list = Information:GetCommandAssetList("Emote")
    registry:RegisterType("emote", registry.Cmdr.Util.MakeEnumType("emote", list))
end
