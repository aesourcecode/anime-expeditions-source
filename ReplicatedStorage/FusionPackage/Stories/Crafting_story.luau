local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local peek = Fusion.peek
local scoped = Fusion.scoped
local innerScope = Fusion.innerScope

local Components = {
    Crafting = require(Package.Components.Menu.Crafting),
    TooltipController = require(Package.Components.Tooltips.TooltipController)
}

local Dependencies = require(Package.Dependencies)

return function(target, scope: Fusion.Scope)
    local scope = if scope then innerScope(scope, Fusion, State, Components) else scoped(Fusion, State, Components)

    local playerData = peek(Dependencies.PlayerData)
    playerData.ItemData.Gem = {
        Amount = 1000
    }

    scope:Crafting({
        Parent = target
    })
    scope:TooltipController({})

    return function()
        scope:doCleanup()
    end
end
