local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Nodes = require(ReplicatedStorage.Nodes)

return function(stateType: string, poolName: string?)
    return Nodes.SET_MUSIC:InvokeSelf(stateType, poolName)
end
