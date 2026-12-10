local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local scoped = Fusion.scoped
local innerScope = Fusion.innerScope

local Components = {
    PartyInvite = require(Package.Components.Notifications.PartyInvite),
    TooltipController = require(Package.Components.Tooltips.TooltipController)
}

local Dependencies = require(Package.Dependencies)

return function(target, scope: Fusion.Scope)
    local scope = if scope then innerScope(scope, Fusion, State, Components) else scoped(Fusion, State, Components)

    -- local data = peek(Dependencies.PartyData) data.QueueData = { Map = "Flower Forest",
    -- Act = "Act 1", Difficulty = "Normal", Gamemode = "Story", }
    -- Dependencies.PartyData:set(data)

    scope:PartyInvite({
        PartyData = Dependencies.PartyData,
        Parent = target,

        OnResponse = function(response: boolean) end
    })
    scope:TooltipController({})

    return function()
        scope:doCleanup()
    end
end
