local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Utils = require(ReplicatedStorage.Shared.Utils)

return function(position: Vector3, includeList: {}?, excludeList: {}?, offset: Vector3?)
    return Utils:GetPositionOnGround(position, includeList, excludeList, offset)
end
