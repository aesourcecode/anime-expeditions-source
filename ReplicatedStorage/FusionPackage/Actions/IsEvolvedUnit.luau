local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Information = require(Shared:WaitForChild("Information"))

return function(unitName: string): boolean
    return Information.Evolutions:IsEvolvedUnit(unitName)
end
