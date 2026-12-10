local Players = game:GetService("Players")

local Package = script:FindFirstAncestor("FusionPackage")

local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local innerScope = Fusion.innerScope

return function(scope: Fusion.Scope): Fusion.UsedAs<boolean>
    local scope = innerScope(scope, Fusion, State)
    return Dependencies.Information:HasCommandAccess(Players.LocalPlayer)
end
