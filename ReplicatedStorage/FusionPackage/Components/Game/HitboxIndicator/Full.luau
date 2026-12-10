local RunService = game:GetService("RunService")

local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local Components = {
    CircleHitbox = require(Package.Components.Game.HitboxIndicator.Circle.Hitbox)
}

type Properties = {
    Size: Fusion.UsedAs<number>?,
    Range: Fusion.UsedAs<number>?,
    Color: Fusion.UsedAs<Color3>?,
    Gradient: Fusion.UsedAs<ColorSequence>?,

    Parent: Fusion.UsedAs<Model>,
    Target: Fusion.UsedAs<Model?>,
    TargetPosition: Fusion.UsedAs<Vector3>?,
    UseFallback: boolean?,
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    local _osClock = scope:OsClock(false)
    local isActive = true

    local circle = scope:CircleHitbox(Utils.merge(props, {
        Size = props.Range,
        Parent = workspace
    }))

    table.insert(scope, function()
        isActive = false
    end)
    table.insert(
        scope,
        RunService.RenderStepped:Connect(function(dt: number)
            if not isActive then
                return
            end
            local parent = peek(props.Parent)
            local targetPosition = peek(props.TargetPosition)
            if typeof(parent) ~= "Instance" or not parent:IsA("Model") then
                return
            end
            if not targetPosition then
                return
            end

            local parentCFrame = parent:GetPivot()
            local extSize = parent:GetAttribute("BoundingBoxSize") or parent:GetExtentsSize()
            local parentPosition = parentCFrame.Position
            local origin = Vector3.new(parentPosition.X, parentPosition.Y - (extSize.Y / 2), parentPosition.Z)

            circle.Position = origin
        end)
    )

    return circle
end
