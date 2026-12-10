local ReplicatedStorage = game:GetService("ReplicatedStorage")

return function(selection: Instance?)
    local Nodes = require(ReplicatedStorage.Nodes)
    return Nodes.SELECT_INSTANCE:FireSelf(selection)
end
