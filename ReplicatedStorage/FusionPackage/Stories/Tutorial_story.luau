local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local scoped = Fusion.scoped
local innerScope = Fusion.innerScope

local Components = {
    TutorialPrompt = require(Package.Components.Prompts.Tutorial)
}

return function(target, scope: Fusion.Scope)
    local scope = if scope then innerScope(scope, Fusion, State, Components) else scoped(Fusion, State, Components)

    scope:TutorialPrompt({
        Pages = {
            {
                Image = "rbxassetid://121488207407066",
                Text = "Place units in your expedition to earn $Gold!"
            },
            {
                Image = "rbxassetid://121488207407066",
                Text = "Place units in your expedition to earn Expedition Tokens! 2"
            },
            {
                Image = "rbxassetid://121488207407066",
                Text = "Place units in your expedition to earn Expedition Tokens! 3"
            }
        }
    })

    return function()
        scope:doCleanup()
    end
end
