local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Children = Fusion.Children
local scoped = Fusion.scoped
local innerScope = Fusion.innerScope

local Components = {
    ScreenGui = require(Package.Components.Base.ScreenGui),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    HighlightInput = require(Package.Components.Effects.HighlightInput),
    TooltipController = require(Package.Components.Tooltips.TooltipController)
}

return function(target, scope: Fusion.Scope)
    local scope = if scope then innerScope(scope, Fusion, State, Components) else scoped(Fusion, State, Components)

    table.insert(
        scope,
        task.spawn(function()
            local button = scope:Value()

            scope:New "Frame" {
                Size = UDim2.fromScale(1, 1),
                Position = UDim2.fromScale(0.5, 0.5),
                AnchorPoint = Vector2.new(0.5, 0.5),
                BackgroundTransparency = 1,
                Parent = target,

                [Children] = {
                    button:set(scope:PrimaryButton({
                        Size = UDim2.fromOffset(240, 64),
                        Position = UDim2.fromScale(0.5, 0.5),
                        AnchorPoint = Vector2.new(0.5, 0.5),
                        Gradient = Colors.Gradients.Green
                    }))
                }
            }

            scope:TooltipController({})
            scope:HighlightInput({
                GuiObject = button
            })
        end)
    )

    return function()
        scope:doCleanup()
    end
end
