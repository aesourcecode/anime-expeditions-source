local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local peek = Fusion.peek
local scoped = Fusion.scoped
local innerScope = Fusion.innerScope

local Components = {
    Areas = require(Package.Components.Menu.Areas),
    TooltipController = require(Package.Components.Tooltips.TooltipController)
}

local Dependencies = require(Package.Dependencies)

return function(target, scope: Fusion.Scope)
    local scope = if scope then innerScope(scope, Fusion, State, Components) else scoped(Fusion, State, Components)

    local playerData = peek(Dependencies.PlayerData)

    scope:Areas({
        Parent = target
    })
    scope:TooltipController({})

    scope:BindAction("FavoriteArea", function(areaName: string)
        local currentValue = playerData.Settings.FavoriteAreas[areaName]
        if currentValue then
            playerData.Settings.FavoriteAreas[areaName] = nil
        else
            playerData.Settings.FavoriteAreas[areaName] = os.time()
        end
        Dependencies.PlayerData:set(playerData)
    end)

    return function()
        scope:doCleanup()
    end
end
