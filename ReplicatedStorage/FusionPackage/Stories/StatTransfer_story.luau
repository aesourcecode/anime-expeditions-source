local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local scoped = Fusion.scoped
local innerScope = Fusion.innerScope

local Components = {
    StatTransfer = require(Package.Components.Menu.StatTransfer),
    TooltipController = require(Package.Components.Tooltips.TooltipController)
}

return function(target, scope: Fusion.Scope)
    local scope = if scope then innerScope(scope, Fusion, State, Components) else scoped(Fusion, State, Components)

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

    scope:StatTransfer({
        Parent = target
    })
    scope:TooltipController({})

    return function()
        scope:doCleanup()
    end
end
