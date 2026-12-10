local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local scoped = Fusion.scoped
local innerScope = Fusion.innerScope

local Components = {
    BottomHUD = require(Package.Components.HUD.BottomHUD),
    Placement = require(Package.Components.Game.Placement)
}

return function(target, scope: Fusion.Scope)
    local scope = if scope then innerScope(scope, Fusion, State, Components) else scoped(Fusion, State, Components)

    scope:BindAction("BuildUnitClient", function(...)
        return Actions.GetAssetModel(...):Clone()
    end)

    scope:BottomHUD({
        Parent = target
    })
    local success, result = pcall(function()
        task.spawn(function()
            scope:Placement({
                Asset = "Sabo"
            })
        end)
    end)
    if not success then
        warn(result)
    end

    return function()
        scope:doCleanup()
    end
end
