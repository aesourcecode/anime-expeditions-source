local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Information = require(ReplicatedStorage.Shared.Information)

return function(...)
    return Information.StatPotential:GetTransferCost(...)
end
