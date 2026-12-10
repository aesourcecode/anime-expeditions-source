local Fusion = require("@packages/Fusion")
local peek = Fusion.peek

type Lerpable = UDim2 | Vector2 | Vector3 | Color3
type Acceptable = Fusion.UsedAs<Lerpable | UDim | number>

local LERPABLE_TYPES = {
    Vector2 = true,
    Vector3 = true,
    UDim2 = true,
    Color3 = true
}

local function createLerpSpring(
    scope: Fusion.Scope,
    progress: Fusion.Value<number>,
    initialPos: Lerpable,
    goalPos: Lerpable
)
    return scope:Computed(function(use, scope)
        local progress = use(progress)
        local initialPos = use(initialPos)
        local goalPos = use(goalPos)
        return (initialPos :: any):Lerp(goalPos, progress)
    end)
end

local function createUDimSpring(scope: Fusion.Scope, progress: Fusion.Value<number>, initialPos: UDim, goalPos: UDim)
    return scope:Computed(function(use, scope)
        local progress = use(progress)
        local initialPos = use(initialPos)
        local goalPos = use(goalPos)
        local scale = initialPos.Scale + (goalPos.Scale - initialPos.Scale) * progress
        local offset = initialPos.Offset + (goalPos.Offset - initialPos.Offset) * progress
        return UDim.new(scale, offset)
    end)
end

local function createNumberSpring(scope: Fusion.Scope, progress: Fusion.Value<number>, initial: number, goal: number)
    return scope:Computed(function(use, scope)
        local progress = use(progress)
        local initial = use(initial)
        local goal = use(goal)
        return initial + (goal - initial) * progress
    end)
end

return function(scope: Fusion.Scope, progress: Fusion.Value<number>, initial: Acceptable, goal: Acceptable)
    local inputType = typeof(peek(initial))

    if LERPABLE_TYPES[inputType] then
        return createLerpSpring(scope, progress, initial :: Lerpable, goal :: Lerpable)
    elseif inputType == "UDim" then
        return createUDimSpring(scope, progress, initial :: UDim, goal :: UDim)
    elseif inputType == "number" then
        return createNumberSpring(scope, progress, initial :: number, goal :: number)
    else
        warn(`{script.Name}: Unknown input type {inputType}`)
        return goal
    end
end
