local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Nodes = require(ReplicatedStorage.Nodes)

return function(username: string)
    Nodes.VIEW_PROFILE:FireSelf(username)
end
