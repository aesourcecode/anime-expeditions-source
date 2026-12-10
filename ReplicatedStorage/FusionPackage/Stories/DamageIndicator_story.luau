local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Children = Fusion.Children
local scoped = Fusion.scoped
local innerScope = Fusion.innerScope

local Components = {
    DamageIndicator = require(Package.Components.Game.DamageIndicator),
    TooltipController = require(Package.Components.Tooltips.TooltipController)
}

return function(target, scope: Fusion.Scope)
    local scope = if scope then innerScope(scope, Fusion, State, Components) else scoped(Fusion, State, Components)

    scope:New "Frame" {
        Name = "Testing",
        Size = UDim2.fromScale(1, 1),
        Position = UDim2.fromScale(0.5, 0.5),
        AnchorPoint = Vector2.new(0.5, 0.5),
        BackgroundTransparency = 1,
        Parent = target,

        [Children] = {
            scope:DamageIndicator({})
        }
    }

    scope:TooltipController({})

    table.insert(
        scope,
        task.spawn(function()
            while true do
                Actions.SendDamageIndicator("Test", Vector3.new(0, 0, 0), {
                    Gradient = Colors.Gradients.FireGradient
                }, {
                    Velocity = Vector3.zero,
                    Accel = Vector3.new(0, 3, 0),
                    Life = 1.00,
                    TextBaseSize = 32,
                    Wobble = 0,
                    LateralKick = 0,
                    VerticalKick = 0,
                    RotateMaxDeg = 0
                })
                -- Actions.SendDamageIndicator(math.random(1, 1000),
                -- Vector3.new(math.random(1, 100), 5, math.random(1, 100)))

                task.wait(0.5)
            end
        end)
    )
    table.insert(
        scope,
        task.spawn(function()
            while true do
                Actions.SendDamageIndicator("Test", Vector3.new(0, 0, 0), {
                    Gradient = Colors.Gradients.FireGradient
                }, {
                    Velocity = Vector3.zero,
                    Accel = Vector3.new(0, 3, 0),
                    Life = 1.00,
                    TextBaseSize = 32,
                    Wobble = 0,
                    LateralKick = 0,
                    VerticalKick = 0,
                    RotateMaxDeg = 0
                })
                -- Actions.SendDamageIndicator(math.random(1, 1000),
                -- Vector3.new(math.random(1, 100), 5, math.random(1, 100)))

                task.wait()
            end
        end)
    )
    table.insert(
        scope,
        task.spawn(function()
            while true do
                Actions.SendDamageIndicator("Test", Vector3.new(0, 0, 0), {
                    Gradient = Colors.Gradients.FireGradient
                }, {
                    Velocity = Vector3.zero,
                    Accel = Vector3.new(0, 3, 0),
                    Life = 1.00,
                    TextBaseSize = 32,
                    Wobble = 0,
                    LateralKick = 0,
                    VerticalKick = 0,
                    RotateMaxDeg = 0
                })
                -- Actions.SendDamageIndicator(math.random(1, 1000),
                -- Vector3.new(math.random(1, 100), 5, math.random(1, 100)))

                task.wait()
            end
        end)
    )
    table.insert(
        scope,
        task.spawn(function()
            while true do
                Actions.SendDamageIndicator("Test", Vector3.new(0, 0, 0), {
                    Gradient = Colors.Gradients.FireGradient
                }, {
                    Velocity = Vector3.zero,
                    Accel = Vector3.new(0, 3, 0),
                    Life = 1.00,
                    TextBaseSize = 32,
                    Wobble = 0,
                    LateralKick = 0,
                    VerticalKick = 0,
                    RotateMaxDeg = 0
                })
                -- Actions.SendDamageIndicator(math.random(1, 1000),
                -- Vector3.new(math.random(1, 100), 5, math.random(1, 100)))

                task.wait()
            end
        end)
    )

    return function()
        scope:doCleanup()
    end
end
