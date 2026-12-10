local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UnitUtils = require(ReplicatedStorage.Shared.UnitUtils)

return function(...)
    return UnitUtils:GetBuffedRewardEntries(...)
end
