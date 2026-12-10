local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local innerScope = Fusion.innerScope

local Components = {
    QuestCategoryProcessor = require(Package.Components.Processors.QuestCategory)
}

return function(scope: Fusion.Scope)
    local scope = innerScope(scope, Fusion, State, Components)
    local categoryStates = scope:QuestCategoryProcessor({
        Category = "All",
        Menu = true
    })
    return categoryStates.HasClaimableQuests
end
