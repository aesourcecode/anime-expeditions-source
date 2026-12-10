local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local scoped = Fusion.scoped
local innerScope = Fusion.innerScope

local Components = {
    Quests = require(Package.Components.Menu.Quests),
    TooltipController = require(Package.Components.Tooltips.TooltipController)
}

local Dependencies = require(Package.Dependencies)

return function(target, scope: Fusion.Scope)
    local scope = if scope then innerScope(scope, Fusion, State, Components) else scoped(Fusion, State, Components)

    Dependencies.GameState:set({
        Parameters = {
            MapName = "WestCity"
        }
    })
    scope:Quests({
        Parent = target
    })
    scope:TooltipController({})

    return function()
        scope:doCleanup()
    end
end
