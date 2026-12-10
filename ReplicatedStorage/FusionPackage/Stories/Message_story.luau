local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local scoped = Fusion.scoped
local innerScope = Fusion.innerScope

local Components = {
    Message = require(Package.Components.HUD.Message)
}

return function(target, scope: Fusion.Scope)
    local scope = if scope then innerScope(scope, Fusion, State, Components) else scoped(Fusion, State, Components)

    scope:Message({
        Position = UDim2.fromScale(0.5, 0.5),
        AnchorPoint = Vector2.new(0.5, 0.5),
        Parent = target
    })

    table.insert(
        scope,
        task.spawn(function()
            while true do
                Actions.SendNotification("Test message test message test message!", {
                    Type = "Yen",
                    Lifetime = 2
                })
                task.wait(1)
            end
        end)
    )

    return function()
        scope:doCleanup()
    end
end
