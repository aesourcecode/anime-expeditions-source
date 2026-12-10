local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Utils = require(ReplicatedStorage.Shared.Utils)

return function(...)
    return Utils:SetCollisionGroup(...)
end
