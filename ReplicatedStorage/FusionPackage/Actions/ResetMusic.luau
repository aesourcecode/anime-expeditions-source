local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Nodes = require(ReplicatedStorage.Nodes)

return function()
    return Nodes.RESET_MUSIC:InvokeSelf()
end
