local Package = script:FindFirstAncestor("FusionPackage")
local stepEditModeAnimations = require(Package.Utils.EditModeAnimations)
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local Components = {}

type Properties = {
    Model: Fusion.UsedAs<Model?>,
    CFrame: Fusion.UsedAs<CFrame>?,
    Scale: Fusion.UsedAs<number>?,
    Animated: Fusion.UsedAs<boolean>?,
    Parent: Instance?,
    [any]: any
}

local viewportStates = {}
local cache = {}
local updateThread

-- Viewport models are recycled through `cache`; loading a fresh idle track on every
-- display leaked one AnimationTrack per open on the recycled model's Animator. Reuse the
-- track per model instead (weak keys let entries die with their models).
local idleTracks = setmetatable({}, { __mode = "k" }) :: any

local function animateModel(model: Model)
    local animations = model:FindFirstChild("Animations")
    local idleAnimation = animations and animations:FindFirstChild("Idle") or ReplicatedFirst.PreloadedAnimations.Idle
    if not idleAnimation then
        return
    end

    local humanoid = model:FindFirstChildOfClass("Humanoid")
    local animator = humanoid and humanoid:FindFirstChildOfClass("Animator")
    if not animator then
        animator = Instance.new("Animator")
        animator.Parent = humanoid
    end

    local success, result = pcall(function()
        local idleTrack = idleTracks[model]
        if not idleTrack then
            idleTrack = animator:LoadAnimation(idleAnimation)
            idleTracks[model] = idleTrack
        end
        idleTrack:Play(0)
    end)
    if not success then
        idleTracks[model] = nil
        warn(result)
    end
end

local function getCachedModel(model: Model)
    if cache[model] then
        local recycled = table.remove(cache[model])

        if not next(cache[model]) then
            cache[model] = nil
        end
        return recycled
    end
end

local function attemptUpdate()
    if updateThread then
        return
    end

    local throttleInterval = 2
    local currentInterval = 0

    updateThread = task.defer(function()
        while #viewportStates > 0 do
            local data = table.remove(viewportStates)
            local newModel: Model = getCachedModel(data.Model) or data.Model:Clone()

            coroutine.resume(data.Thread, newModel)
            currentInterval += 1

            if #viewportStates > 0 and currentInterval >= throttleInterval then
                currentInterval = 0
                task.wait()
            end
        end
        updateThread = nil
    end)
end

local function fetchModel(modelToUse: Model?, cframe: CFrame?, scale: number?)
    local cachedModel = getCachedModel(modelToUse)
    if cachedModel then
        return cachedModel
    end

    local thread = coroutine.running()
    table.insert(viewportStates, 1, {
        Thread = thread,
        Model = modelToUse,
        Scale = scale,
        CFrame = cframe
    })
    attemptUpdate()
    return coroutine.yield()
end

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local modelScope = innerScope(scope, Fusion, State, Components)

    local isVisible = scope:Value(false)
    local model = scope:Value()

    local function updateViewport()
        isVisible:set(false)
        modelScope:doCleanup()
        modelScope = innerScope(scope, Fusion, State, Components)

        table.insert(
            modelScope,
            task.spawn(function()
                local unitModel = peek(props.Model)
                if unitModel then
                    local cframe = peek(props.CFrame) or CFrame.identity
                    local scale = peek(props.Scale)
                    local newModel = fetchModel(unitModel, cframe, scale)
                    local isAnimated = false
                    stepEditModeAnimations(modelScope, newModel)

                    newModel:PivotTo(cframe)

                    if scale then
                        newModel:ScaleTo(newModel:GetScale() * scale)
                    end
                    if props.Parent then
                        newModel.Parent = props.Parent
                    end

                    table.insert(modelScope, function()
                        if not cache[unitModel] then
                            cache[unitModel] = {}
                        end
                        table.insert(cache[unitModel], newModel)
                        newModel.Parent = nil
                        model:set(nil)
                    end)
                    model:set(newModel)

                    if peek(props.Animated) then
                        local function attemptAnimate()
                            if not isAnimated and newModel:IsDescendantOf(game) then
                                animateModel(newModel)
                                task.wait()
                                isVisible:set(true)
                            end
                        end
                        attemptAnimate()

                        if not isAnimated then
                            table.insert(modelScope, newModel.AncestryChanged:Connect(attemptAnimate))
                        end
                    else
                        isVisible:set(true)
                    end
                end
            end)
        )
    end
    table.insert(scope, scope:Observer(props.Model):onBind(updateViewport))
    table.insert(scope, function()
        modelScope:doCleanup()
    end)

    local function updateCFrame()
        local model = peek(model)
        local cframe = peek(props.CFrame)
        if not model or not cframe then
            return
        end

        model:PivotTo(cframe)
    end
    scope:Observer(props.CFrame):onChange(updateCFrame)

    return {
        Visible = isVisible,
        Model = model
    }
end
