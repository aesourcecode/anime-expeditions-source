local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UnitUtils = require(ReplicatedStorage.Shared.UnitUtils)
local Package = script:FindFirstAncestor("FusionPackage")
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")

return function(currentStats)
    local gameState = Fusion.peek(Dependencies.GameState)
    return UnitUtils:GetAllowedTargeting(currentStats, gameState and gameState.ExtraTargetPriorities)
end
