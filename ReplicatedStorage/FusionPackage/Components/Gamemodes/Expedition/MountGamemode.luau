local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local innerScope = Fusion.innerScope

local Components = {
    NodeMapPrompt = require(Package.Components.Gamemodes.Expedition.NodeMapMenu),
    CheckpointShopPrompt = require(Package.Components.Gamemodes.Expedition.CheckpointShopMenu)
}

type Properties = {
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- Functions
    scope:BindAction("Expedition_PromptNodeMap", function()
        scope:NodeMapPrompt({})
    end)
    scope:BindAction("Expedition_PromptCheckpointShop", function()
        scope:CheckpointShopPrompt({})
    end)
end
