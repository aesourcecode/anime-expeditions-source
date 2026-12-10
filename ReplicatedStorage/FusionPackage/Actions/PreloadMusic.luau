local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Nodes = require(ReplicatedStorage.Nodes)

return function(name: string)
    Nodes.PRELOAD_MUSIC:FireSelf(name)
end
