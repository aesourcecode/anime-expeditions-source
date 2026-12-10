local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local scoped = Fusion.scoped
local innerScope = Fusion.innerScope

local Components = {
    ExpeditionHUD = require(Package.Components.Expeditions.ExpeditionHUD),
    TooltipController = require(Package.Components.Tooltips.TooltipController)
}

local Dependencies = require(Package.Dependencies)

return function(target, scope: Fusion.Scope)
    local scope = if scope then innerScope(scope, Fusion, State, Components) else scoped(Fusion, State, Components)

    local playerData = {
        ItemData = {
            ExpeditionCoin = {
                Amount = 100
            }
        }
    }

    Dependencies.PlayerData = scope:Value(playerData)

    scope:ExpeditionHUD({
        Parent = target
    })
    scope:TooltipController({})

    table.insert(
        scope,
        task.spawn(function()
            while true do
                playerData.ItemData.ExpeditionCoin.Amount += 10
                Dependencies.PlayerData:set(playerData)
                task.wait(1)
            end
        end)
    )

    return function()
        scope:doCleanup()
    end
end
