local HttpService = game:GetService("HttpService")
local RunService = game:GetService("RunService")

local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local Components = {
    Line = require(script.Line),
    Cone = require(script.Cone),
    Full = require(script.Full),
    Circle = require(script.Circle),
    Radial = require(script.Radial)
}

type Properties = {
    Type: Fusion.UsedAs<"Circle" | "Cone" | "Line" | "Full" | "Radial">,
    Size: Fusion.UsedAs<number>?,
    Range: Fusion.UsedAs<number>?,
    Color: Fusion.UsedAs<Color3>?,
    Gradient: Fusion.UsedAs<ColorSequence>?,

    Parent: Fusion.UsedAs<Model>,
    TargetPosition: Fusion.UsedAs<Vector3>?,
    UseFallback: boolean?,

    [any]: any
}

local function getFallbackPosition(cframe: CFrame, range: number?)
    local range = range or 1
    local position = (cframe * CFrame.new(0, 0, -range)).Position
    return Actions.GetPositionOnGround(position) or position
end

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    local typeConstructor = scope:KeyOf(Components, props.Type)
    local fallbackPosition = scope:Value()
    local fallbackParent: Model? = nil
    local bindId = HttpService:GenerateGUID()

    local function updateFallbackPosition()
        local currentPosition = peek(fallbackPosition)
        local range = peek(props.Range)
        local parent = peek(props.Parent)
        if not parent then
            return
        end

        local cframe = parent:GetPivot()

        if props.UseFallback or not currentPosition or parent ~= fallbackParent then
            fallbackParent = parent
            local cframe = parent:GetPivot()
            local range = peek(props.Range)
            fallbackPosition:set(getFallbackPosition(cframe, range))
        end
    end
    RunService:BindToRenderStep(bindId, Enum.RenderPriority.Camera.Value + 55, updateFallbackPosition)
    updateFallbackPosition()

    table.insert(scope, function()
        RunService:UnbindFromRenderStep(bindId)
    end)

    local hitboxIndicator = scope:Computed(function(use, scope: typeof(scope))
        local typeConstructor = use(typeConstructor)

        if typeof(typeConstructor) == "function" then
            local position = scope:Fallback(props.TargetPosition, fallbackPosition)
            local springPosition = scope:Spring(position, 25, 0.75)

            return typeConstructor(
                scope,
                Utils.merge(props, {
                    TargetPosition = springPosition
                })
            )
        end
    end)
    -- Force Load
    scope:Observer(hitboxIndicator):onChange(function() end)

    return hitboxIndicator
end
