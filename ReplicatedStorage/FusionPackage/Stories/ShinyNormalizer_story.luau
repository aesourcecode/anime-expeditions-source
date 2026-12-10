local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local scoped = Fusion.scoped
local innerScope = Fusion.innerScope

local Components = {
    ShinyNormalizer = require(Package.Components.Menu.ShinyNormalizer),
    TooltipController = require(Package.Components.Tooltips.TooltipController)
}

return function(target, scope: Fusion.Scope)
    local scope = if scope then innerScope(scope, Fusion, State, Components) else scoped(Fusion, State, Components)

    scope:ShinyNormalizer({
        Parent = target
    })
    scope:TooltipController({})

    scope:BindAction("NormalizeShinyUnits", function()
        task.wait(1)
        return true
    end)

    return function()
        scope:doCleanup()
    end
end
