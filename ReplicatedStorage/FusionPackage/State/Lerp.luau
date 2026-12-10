local Fusion = require("@packages/Fusion")
local peek = Fusion.peek

type Lerpable = UDim2 | Vector2 | Vector3 | Color3
type Acceptable = Fusion.UsedAs<Lerpable | UDim | number>

local LERPABLE_TYPES = {
    Vector2 = true,
    Vector3 = true,
    CFrame = true,
    UDim2 = true,
    Color3 = true
}

local function createLerpSpring(
    scope: Fusion.Scope,
    initialPos: Lerpable,
    goalPos: Lerpable,
    alpha: Fusion.UsedAs<number>
)
    return scope:Computed(function(use, scope)
        local alpha = use(alpha)
        local initialPos = use(initialPos)
        local goalPos = use(goalPos)
        return (initialPos :: any):Lerp(goalPos, alpha)
    end)
end

local function createUDimSpring(scope: Fusion.Scope, initialPos: UDim, goalPos: UDim, alpha: Fusion.UsedAs<number>)
    return scope:Computed(function(use, scope)
        local alpha = use(alpha)
        local initialPos = use(initialPos)
        local goalPos = use(goalPos)
        local scale = initialPos.Scale + (goalPos.Scale - initialPos.Scale) * alpha
        local offset = initialPos.Offset + (goalPos.Offset - initialPos.Offset) * alpha
        return UDim.new(scale, offset)
    end)
end

local function createNumberSpring(scope: Fusion.Scope, initial: number, goal: number, alpha: Fusion.UsedAs<number>)
    return scope:Computed(function(use, scope)
        local alpha = use(alpha)
        local initial = use(initial)
        local goal = use(goal)
        return initial + (goal - initial) * alpha
    end)
end

return function(scope: Fusion.Scope, initial: Acceptable, goal: Acceptable, alpha: Fusion.UsedAs<number>)
    local inputType = typeof(peek(initial))

    if LERPABLE_TYPES[inputType] then
        return createLerpSpring(scope, initial :: Lerpable, goal :: Lerpable, alpha)
    elseif inputType == "UDim" then
        return createUDimSpring(scope, initial :: UDim, goal :: UDim, alpha)
    elseif inputType == "number" then
        return createNumberSpring(scope, initial :: number, goal :: number, alpha)
    else
        warn(`{script.Name}: Unknown input type {inputType}`)
        return goal
    end
end
