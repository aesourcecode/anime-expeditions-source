local Package = script:FindFirstAncestor("FusionPackage")

local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local innerScope = Fusion.innerScope

local function processor(scope: Fusion.Scope, name: Fusion.UsedAs<string>)
    local scope = innerScope(scope, Fusion, State)
    return scope:KeyOf(Dependencies.Information.Assets, name, "Type")
end

return processor
