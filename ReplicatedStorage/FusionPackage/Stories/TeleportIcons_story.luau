local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Children = Fusion.Children
local scoped = Fusion.scoped
local innerScope = Fusion.innerScope

local Components = {
    ScreenGui = require(Package.Components.Base.ScreenGui),
    TeleportIcons = require(Package.Components.HUD.TeleportIcons),
    TooltipController = require(Package.Components.Tooltips.TooltipController)
}

return function(target, scope: Fusion.Scope)
    local scope = if scope then innerScope(scope, Fusion, State, Components) else scoped(Fusion, State, Components)
    table.insert(
        scope,
        task.spawn(function()
            scope:ScreenGui({
                [Children] = {
                    scope:TeleportIcons({
                        Position = UDim2.fromScale(0.5, 0.5),
                        AnchorPoint = Vector2.new(0.5, 0.5),
                        Parent = target
                    })
                }
            })
        end)
    )
    scope:TooltipController({})

    return function()
        scope:doCleanup()
    end
end
