local Players = game:GetService("Players")

local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local peek = Fusion.peek
local scoped = Fusion.scoped
local innerScope = Fusion.innerScope

local Components = {
    VoteWindow = require(Package.Components.Notifications.VoteWindow),
    TooltipController = require(Package.Components.Tooltips.TooltipController)
}

local localPlayer = Players.LocalPlayer

return function(target, scope: Fusion.Scope)
    local scope = if scope then innerScope(scope, Fusion, State, Components) else scoped(Fusion, State, Components)

    local responses = scope:Value({})

    scope:VoteWindow({
        Title = "Skip Wave?",
        Text = "2 Players Required",
        EndTime = os.time() + 1,
        Players = { localPlayer },
        PlayerResponses = responses,
        Parent = target,

        OnResponse = function(response: boolean)
            local currentResponses = peek(responses)
            currentResponses[localPlayer] = response
            responses:set(currentResponses)
        end
    })
    scope:TooltipController({})

    return function()
        scope:doCleanup()
    end
end
