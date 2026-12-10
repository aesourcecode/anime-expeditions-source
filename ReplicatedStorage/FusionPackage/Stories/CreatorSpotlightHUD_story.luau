local Package = script:FindFirstAncestor("FusionPackage")

local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local peek = Fusion.peek
local scoped = Fusion.scoped
local innerScope = Fusion.innerScope

Dependencies.GameState:set({
    Active = true,
    Parameters = {
        MapName = "Dressrosa",
        ActName = "Act One",
        Gamemode = "CreatorSpotlight",
        Difficulty = "Hard"
    }
})

local Components = {
    TopHUD = require(Package.Components.HUD.Game.TopHUD),
    RightHUD = require(Package.Components.HUD.Game.RightHUD),
    LeftHUD = require(Package.Components.HUD.LeftHUD),
    BottomHUD = require(Package.Components.HUD.BottomHUD),
    PlacementControls = require(Package.Components.Game.PlacementControls),
    TooltipController = require(Package.Components.Tooltips.TooltipController)
}

return function(target, scope: Fusion.Scope)
    local scope = if scope then innerScope(scope, Fusion, State, Components) else scoped(Fusion, State, Components)

    local _playerData = peek(Dependencies.PlayerData)

    table.insert(
        scope,
        task.spawn(function()
            local hotbar = peek(Dependencies.HotbarState)
            hotbar.Slots["1"] = {
                Data = {
                    Asset = "ExpeditionTome",
                    Trait = "Unbound"
                }
            }

            scope:PlacementControls({})
            scope:TooltipController({})

            scope:TopHUD({
                Parent = target
            })
            scope:RightHUD({
                Parent = target
            })
            scope:BottomHUD({
                Parent = target
            })
            scope:LeftHUD({
                Parent = target
            })
        end)
    )

    return function()
        scope:doCleanup()
    end
end
