local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local scoped = Fusion.scoped
local innerScope = Fusion.innerScope

local Components = {
    TooltipController = require(Package.Components.Tooltips.TooltipController),
    JoinFriendPrompt = require(Package.Components.Prompts.JoinFriend)
}

return function(target, scope: Fusion.Scope)
    local scope = if scope then innerScope(scope, Fusion, State, Components) else scoped(Fusion, State, Components)

    scope:JoinFriendPrompt({})
    scope:TooltipController({})

    scope:BindAction("JoinFriend", function(...)
        task.wait(5)
        return ...
    end)

    return function()
        scope:doCleanup()
    end
end
