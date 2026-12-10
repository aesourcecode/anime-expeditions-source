local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local innerScope = Fusion.innerScope

local Components = {
    HighlightInput = require(Package.Components.Effects.HighlightInput)
}

export type Properties = {
    Target: Fusion.UsedAs<GuiObject?>,
    Text: Fusion.UsedAs<string>?
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    scope:HighlightInput({
        Text = props.Text,
        GuiObjects = scope:Computed(function(use)
            local target = use(props.Target)
            return if target then { target } else {}
        end)
    })
    return scope
end
