local ReplicatedStorage = game:GetService("ReplicatedStorage")
local EnemyUtils = require(ReplicatedStorage.Shared.EnemyUtils)

return function(...)
    return EnemyUtils:GetClosestPositionOnPath(...)
end
