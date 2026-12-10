local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Nodes = require(ReplicatedStorage.Nodes)

return function(recipe, pinned: boolean)
    Nodes.RECIPE_PIN:FireServer(recipe, pinned)
end
