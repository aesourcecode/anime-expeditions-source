local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local Shared = require(Package.Shared)
local State = require(Package.State)
local innerScope = Fusion.innerScope

local Components = {
    HighlightInput = require(Package.Components.Effects.HighlightInput)
}

return function(scope: Fusion.Scope, button: Fusion.Value<GuiObject?>)
    local scope = innerScope(scope, Fusion, State, Components)

    -- Navigation Highlight
    scope
        :Observer(scope:Computed(function(use, scope: typeof(scope))
            if not use(Shared.IsNearWater) then
                return
            end

            scope:HighlightInput({
                GuiObjects = { button }
            })
        end))
        :onChange(function() end)

    return false
end
