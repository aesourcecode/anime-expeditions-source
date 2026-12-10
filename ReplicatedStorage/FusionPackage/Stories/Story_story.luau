local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Children = Fusion.Children
local scoped = Fusion.scoped
local innerScope = Fusion.innerScope

local Components = {
    ScreenGui = require(Package.Components.Base.ScreenGui),
    TooltipController = require(Package.Components.Tooltips.TooltipController),
    Story = require(Package.Components.Menu.Story)
}

return function(target, scope: Fusion.Scope)
    local scope = if scope then innerScope(scope, Fusion, State, Components) else scoped(Fusion, State, Components)

    scope:ScreenGui({
        ScreenInsets = Enum.ScreenInsets.None,
        ClipToDeviceSafeArea = false,

        [Children] = scope:New "Frame" {
            Size = UDim2.fromScale(1, 1),
            Position = UDim2.fromScale(0.5, 0.5),
            AnchorPoint = Vector2.new(0.5, 0.5),
            BackgroundTransparency = 1,
            Parent = target,

            [Children] = {
                scope:Story({
                    OnClose = function() end
                })
            }
        }
    })

    scope:TooltipController({})

    return function()
        scope:doCleanup()
    end
end
