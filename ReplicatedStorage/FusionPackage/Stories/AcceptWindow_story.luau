local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local scoped = Fusion.scoped
local innerScope = Fusion.innerScope

local Components = {
    AcceptWindow = require(Package.Components.Notifications.AcceptWindow),
    TooltipController = require(Package.Components.Tooltips.TooltipController)
}

return function(target, scope: Fusion.Scope)
    local scope = if scope then innerScope(scope, Fusion, State, Components) else scoped(Fusion, State, Components)

    scope:AcceptWindow({
        Title = "Party Invite",
        Text = "Would you like to join Cada's party?",
        EndTime = os.time() + 10,
        Parent = target,

        OnResponse = function(response: boolean) end
    })
    scope:TooltipController({})

    return function()
        scope:doCleanup()
    end
end
