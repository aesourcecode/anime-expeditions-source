local AttributeOf = require(script.Parent.AttributeOf)
local DisplaySize = require(script.Parent.DisplaySize)
local Fusion = require("@packages/Fusion")
local ViewportSize = require(script.Parent.ViewportSize)

local BASE_SIZE = Vector2.new(1920, 1009)

return function(
    scope: Fusion.Scope,
    minScale: Fusion.UsedAs<number>?,
    maxScale: Fusion.UsedAs<number>?,
    useMax: boolean?,
    useHeight: boolean?
)
    local displaySize = DisplaySize(scope)
    local viewportSize = ViewportSize(scope)
    local setting = AttributeOf(scope, workspace, "UIScale")
    local comparator = if useMax then math.max else math.min

    return scope:Computed(function(use, scope: typeof(scope))
        local displaySize = use(displaySize) or Enum.DisplaySize.Large
        local viewportSize = use(viewportSize) or Vector2.one
        local maxScale = use(maxScale) or math.huge
        local minScale = use(minScale) or 0
        local setting = use(setting) or 1

        local xRatio, yRatio = viewportSize.X / BASE_SIZE.X, viewportSize.Y / BASE_SIZE.Y
        local minRatio = if useHeight then yRatio else comparator(xRatio, yRatio)
        local output = minRatio

        if displaySize == Enum.DisplaySize.Small then
            setting += 0.1
        end

        local clampedOutput = math.clamp(output * setting, minRatio * minScale, minRatio * maxScale)
        return clampedOutput
    end)
end
