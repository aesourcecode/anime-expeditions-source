local ReplicatedStorage = game:GetService("ReplicatedStorage")

if not game:IsLoaded() then
    game.Loaded:Wait()
end

local Package = ReplicatedStorage:WaitForChild("FusionPackage")
local Menu = Package:WaitForChild("Components"):WaitForChild("Menu")
local AvatarEditor = Menu:WaitForChild("AvatarEditor")
local register = require(AvatarEditor:WaitForChild("Register"))

register()
