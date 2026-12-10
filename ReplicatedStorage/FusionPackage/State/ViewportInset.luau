local FullViewportSize = require(script.Parent.FullViewportSize)
local Fusion = require("@packages/Fusion")
local ViewportSize = require(script.Parent.ViewportSize)

return function(scope: Fusion.Scope)
    local viewportSize = ViewportSize(scope)
    local fullViewportSize = FullViewportSize(scope)

    return scope:Computed(function(use, scope: typeof(scope))
        local viewportSize = use(viewportSize) or Vector2.zero
        local fullViewportSize = use(fullViewportSize) or Vector2.one
        return (fullViewportSize - viewportSize)
    end)
end
