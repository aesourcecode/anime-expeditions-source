local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local TableUtils = require(Shared:WaitForChild("Utils"):WaitForChild("Table"))

return function(target: { any }, ext: { any }): {}
    return TableUtils.Extend(target, ext)
end
