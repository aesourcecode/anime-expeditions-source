local ServerStorage = game:GetService("ServerStorage")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")

local PlayerClass = require(ServerStorage.Modules.PlayerClass)
local Types = require(Shared.Types)

return function(playerClass: PlayerClass.Class, categoryData: Types.CategoryData)
    return categoryData
end
