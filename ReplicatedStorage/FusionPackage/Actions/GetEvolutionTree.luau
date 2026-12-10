local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Information = require(Shared:WaitForChild("Information"))

return function(unitName: string, depth: number?): { string }
    return Information.Evolutions:GetEvolutionTree(unitName, depth)
end
