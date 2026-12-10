local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local scoped = Fusion.scoped
local innerScope = Fusion.innerScope

local Components = {
    ShinyTransfer = require(Package.Components.Menu.ShinyTransfer),
    TooltipController = require(Package.Components.Tooltips.TooltipController)
}

local Dependencies = require(Package.Dependencies)

return function(target, scope: Fusion.Scope)
    local scope = if scope then innerScope(scope, Fusion, State, Components) else scoped(Fusion, State, Components)

    Dependencies.Information.ShinyTransferCost = 20000

    scope:BindAction("GetStatTransferCost", function(a, b, selectedStats: { [string]: true })
        local length = 0
        for _ in selectedStats do
            length += 1
        end
        return length * 10000
    end)
    scope:BindAction("TransterStatPotential", function()
        return true
    end)

    scope:ShinyTransfer({
        Parent = target
    })
    scope:TooltipController({})

    return function()
        scope:doCleanup()
    end
end
