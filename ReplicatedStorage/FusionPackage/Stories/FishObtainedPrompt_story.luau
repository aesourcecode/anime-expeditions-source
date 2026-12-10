local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local scoped = Fusion.scoped
local innerScope = Fusion.innerScope

local Components = {
    ScreenGui = require(Package.Components.Base.ScreenGui),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    FishObtainedPrompt = require(Package.Components.Fishing.FishObtainedPrompt),
    TooltipController = require(Package.Components.Tooltips.TooltipController)
}

return function(target, scope: Fusion.Scope)
    local scope = if scope then innerScope(scope, Fusion, State, Components) else scoped(Fusion, State, Components)

    table.insert(
        scope,
        task.spawn(function()
            local function test()
                scope:FishObtainedPrompt({
                    Data = {
                        Asset = "Fish" .. math.random(1, 18),
                        Length = 1,
                        Quality = 1
                    }
                })
            end

            scope:ScreenGui({
                [Children] = {
                    scope:PrimaryButton({
                        Size = UDim2.fromOffset(240, 56),
                        Text = "Test",
                        Gradient = Colors.Gradients.Fishing,

                        [OnEvent("Activated")] = test
                    })
                }
            })
            scope:TooltipController({})

            test()
        end)
    )

    return function()
        scope:doCleanup()
    end
end
