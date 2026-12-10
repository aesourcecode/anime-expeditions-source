local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Children = Fusion.Children
local scoped = Fusion.scoped
local innerScope = Fusion.innerScope

local Components = {
    ScreenGui = require(Package.Components.Base.ScreenGui),
    FishingBottomHUD = require(Package.Components.Fishing.FishingBottomHUD),
    TooltipController = require(Package.Components.Tooltips.TooltipController)
}

return function(target, scope: Fusion.Scope)
    local scope = if scope then innerScope(scope, Fusion, State, Components) else scoped(Fusion, State, Components)

    table.insert(
        scope,
        task.spawn(function()
            scope:ScreenGui({
                Name = "BottomHUD",

                [Children] = {
                    scope:FishingBottomHUD({})
                }
            })
            scope:TooltipController({})
        end)
    )

    return function()
        scope:doCleanup()
    end
end
