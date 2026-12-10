local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Nodes = require(ReplicatedStorage.Nodes)

return function(poolName: string?)
    return Nodes.SET_MUSIC_POOL:InvokeSelf(poolName)
end
