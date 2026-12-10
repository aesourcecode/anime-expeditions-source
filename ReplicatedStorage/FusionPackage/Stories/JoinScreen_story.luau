local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local scoped = Fusion.scoped
local innerScope = Fusion.innerScope

local Components = {
    YieldScreenTransition = require(Package.Components.HUD.ScreenTransition.Yield)
}

return function(target, scope: Fusion.Scope)
    local scope = if scope then innerScope(scope, Fusion, State, Components) else scoped(Fusion, State, Components)

    table.insert(
        scope,
        task.spawn(function()
            scope:YieldScreenTransition({
                Style = "Join",
                -- MapParameters = { MapName = "Dressrosa", ActName = "Act 1", Difficulty =
                -- "Hard", Gamemode = "Story", },
                Duration = 1
            })
        end)
    )

    return function()
        scope:doCleanup()
    end
end
