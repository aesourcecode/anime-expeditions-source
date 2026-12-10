--!nolint LocalUnused
--!nolint LocalShadow

--[[
]]

local FusionPackage = script:FindFirstAncestor("FusionPackage")
local Fusion = require("@packages/Fusion")
local Value = Fusion.Value
local Computed = Fusion.Computed
local xtypeof = Fusion.xtypeof
local Hydrate = Fusion.Hydrate
local Spring = Fusion.Spring
local innerScope = Fusion.innerScope
local doCleanup = Fusion.doCleanup
local peek = Fusion.peek

local MousePosition = require(FusionPackage.State.MousePosition)
local PreferredInput = require(FusionPackage.State.PreferredInput)
local ViewportSize = require(FusionPackage.State.ViewportSize)

return {
    type = "SpecialKey",
    kind = "Parallax",
    stage = "observer",
    apply = function(self: Fusion.SpecialKey, scope: Fusion.Scope, _: any, applyTo: Instance)
        local mousePosition = Spring(scope, MousePosition(scope), 25)
        local viewportSize = ViewportSize(scope)
        local preferredInput = PreferredInput(scope)

        local anchorPoint = Computed(scope, function(use)
            if use(preferredInput) == Enum.PreferredInput.Touch then
                return Vector2.new(0.5, 0.5)
            end

            local mousePosition: Vector2 = use(mousePosition) or Vector2.zero
            local viewportSize: Vector2 = use(viewportSize) or Vector2.one
            local x = 1 - math.clamp(mousePosition.X / viewportSize.X, 0, 1)
            local y = 1 - math.clamp(mousePosition.Y / viewportSize.Y, 0, 1)
            return Vector2.new(x, y)
        end)
        local position = Computed(scope, function(use)
            local anchorPoint: Vector2 = use(anchorPoint) or Vector2.zero
            return UDim2.fromScale(anchorPoint.X, anchorPoint.Y)
        end)

        Hydrate(scope, applyTo)({
            Position = position,
            AnchorPoint = anchorPoint
        })
    end
}
