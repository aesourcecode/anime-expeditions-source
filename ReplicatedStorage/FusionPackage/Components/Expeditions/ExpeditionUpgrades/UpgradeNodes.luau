local Package = script:FindFirstAncestor("FusionPackage")

local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")

return function(scope: Fusion.Scope)
    local UpgradeTree = Dependencies.Information.Expeditions.Buildings.ResearchLab.Tree
    return UpgradeTree:GetLayout()
end
