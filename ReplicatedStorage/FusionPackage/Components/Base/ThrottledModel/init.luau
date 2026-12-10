local Package = script:FindFirstAncestor("FusionPackage")
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local Actions = require(Package.Actions)
local Fusion = require("@packages/Fusion")
local RenderContext = require(Package.Utils.RenderContext)
local State = require(Package.State)
local stepEditModeAnimations = require(Package.Utils.EditModeAnimations)
local innerScope = Fusion.innerScope
local scoped = Fusion.scoped
local peek = Fusion.peek

local Components = {}

export type Properties = {
    Model: Fusion.UsedAs<Model?>,
    CFrame: Fusion.UsedAs<CFrame>?,
    Scale: Fusion.UsedAs<number>?,
    Animated: Fusion.UsedAs<boolean>?,
    Animation: Fusion.UsedAs<Animation>?,
    AnimationPriority: Fusion.UsedAs<Enum.AnimationPriority>?,
    AnimationTimePosition: Fusion.UsedAs<number>?,
    AnimationSpeed: Fusion.UsedAs<number>?,
    AnimationOutput: Fusion.Value<AnimationTrack>?,
    Accessory: Fusion.UsedAs<string>?,
    Anchored: boolean?,
    Parent: Instance?,
    OnModelCreated: ((scope: Fusion.Scope, model: Model) -> Fusion.Child)?,
    [any]: any
}

local viewportStates = {}
local updateThread

local function getUnitAnimationRigs(model: Model)
    local unitAnimationRigs = {}
    for _, descendant in model:GetDescendants() do
        if descendant:IsA("Model") and descendant:HasTag("UnitAnimationRig") then
            table.insert(unitAnimationRigs, descendant)
        end
    end
    return unitAnimationRigs
end

local function getAnimation(model: Model, animation: Animation?): Animation?
    local animations = model:FindFirstChild("Animations") or ReplicatedFirst.PreloadedAnimations
    if animation then
        local matchingAnimation = animations and animations:FindFirstChild(animation.Name)
        if matchingAnimation and matchingAnimation:IsA("Animation") then
            return matchingAnimation
        end
        return animation
    end

    return animations:FindFirstChild("Idle") or ReplicatedFirst.PreloadedAnimations.Idle
end

local function stopModelTracks(model: Model)
    local controller = model:FindFirstChildOfClass("Humanoid") or model:FindFirstChildOfClass("AnimationController")
    local animator = controller and controller:FindFirstChildOfClass("Animator")

    local animatorTracks = animator and animator:GetPlayingAnimationTracks()
    local controllerTracks = controller and controller:GetPlayingAnimationTracks()
    for _, tracks in { animatorTracks, controllerTracks } do
        for _, animationTrack: AnimationTrack in tracks do
            if animationTrack.Priority.Value > Enum.AnimationPriority.Action.Value then
                continue
            end

            animationTrack:Stop()
            animationTrack:Destroy()
        end
    end
end

local function animateModel(
    model: Model,
    animation: Animation?,
    priority: Enum.AnimationPriority?
): (boolean?, AnimationTrack?)
    local unitAnimationRigs = getUnitAnimationRigs(model)
    if #unitAnimationRigs > 0 then
        local firstTrack = nil
        local anySuccess = false

        for _, rig in unitAnimationRigs do
            local rigAnimation = getAnimation(rig, animation)
            if not rigAnimation then
                continue
            end

            stopModelTracks(rig)

            local success, result =
                pcall(Actions.PlayAnimation, rig, rigAnimation, priority or Enum.AnimationPriority.Action, true)
            if not success then
                print(rig.Name)
                print(rigAnimation)
                warn(result)
                continue
            end

            anySuccess = true
            firstTrack = firstTrack or result
        end

        return anySuccess, firstTrack
    end

    local animation = getAnimation(model, animation)
    if not animation then
        return
    end

    stopModelTracks(model)

    local success, result =
        pcall(Actions.PlayAnimation, model, animation, priority or Enum.AnimationPriority.Action, true)
    if not success then
        print(model.Name)
        print(animation)
        warn(result)
    end
    return success, result
end

local function trackModelCleanup(scope, model: Model)
    table.insert(scope, model)
    table.insert(scope, function()
        for _, animator in model:QueryDescendants("Animator") do
            for _, track in animator:GetPlayingAnimationTracks() do
                track:Stop(0)
                track:Destroy()
            end
        end
    end)
end

local function optimizeModel(model: Model)
    if not model then
        return
    end

    for _, descendant in model:GetDescendants() do
        local className = descendant.ClassName

        if descendant:IsA("BasePart") then
            descendant.CanCollide = false
            descendant.CanTouch = false
            descendant.CanQuery = false
            descendant.CastShadow = false
        elseif descendant.Name == "Animate" then
            descendant:Destroy()
        end
    end

    model:PivotTo(CFrame.identity)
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
            if coroutine.status(data.Thread) == "dead" then
                continue
            end
            if data.IsCurrent and not data.IsCurrent() then
                coroutine.resume(data.Thread, nil)
                continue
            end

            -- debug.profilebegin("ThrottledModelClone")
            local newModel: Model = data.Model:Clone()
            -- debug.profileend()

            if data.IsCurrent and not data.IsCurrent() then
                newModel:Destroy()
                coroutine.resume(data.Thread, nil)
            else
                local ok, err = coroutine.resume(data.Thread, newModel)
                if not ok and data.IsCurrent then
                    newModel:Destroy()
                    warn(err)
                end
            end
            currentInterval += 1

            if #viewportStates > 0 and currentInterval >= throttleInterval then
                currentInterval = 0
                task.wait()
            end
        end
        updateThread = nil
    end)
end

local function getModel(modelToUse: Model?, cframe: CFrame?, scale: number?, isCurrent: (() -> boolean)?)
    local thread = coroutine.running()
    table.insert(viewportStates, 1, {
        Thread = thread,
        Model = modelToUse,
        Scale = scale,
        CFrame = cframe,
        IsCurrent = isCurrent
    })
    attemptUpdate()
    return coroutine.yield()
end

local function setupObservers(
    scope: Fusion.Scope<typeof(Fusion)>,
    props: Properties,
    model: Fusion.Value<Model?>,
    animationTrack: Fusion.Value<AnimationTrack?>
)
    if props.AnimationPriority then
        local function updateAnimationPriority()
            local track = peek(animationTrack)
            if track then
                track.Priority = peek(props.AnimationPriority) or Enum.AnimationPriority.Action
            end
        end
        scope:Observer(props.AnimationPriority):onChange(updateAnimationPriority)
        scope:Observer(animationTrack):onChange(updateAnimationPriority)
    end
    if props.Animation then
        local function updateAnimation()
            local model = peek(model)
            local animation = peek(props.Animation)
            if not model then
                return
            end

            local success, result = animateModel(model, animation, peek(props.AnimationPriority))
            if success and result then
                animationTrack:set(result)

                if props.AnimationOutput then
                    props.AnimationOutput:set(result)
                end
            end
        end
        scope:Observer(props.Animation):onChange(updateAnimation)
    end
    if props.AnimationTimePosition then
        local function updateAnimationTimePosition()
            local model: Model? = peek(model)
            local timePosition = peek(props.AnimationTimePosition)
            if not model or not timePosition then
                return
            end

            for _, animator in model:QueryDescendants("Animator") do
                for _, track in animator:GetPlayingAnimationTracks() do
                    track.TimePosition = timePosition
                end
            end
        end
        scope:Observer(props.AnimationTimePosition):onChange(updateAnimationTimePosition)
        scope:Observer(animationTrack):onChange(updateAnimationTimePosition)
        scope:Observer(model):onChange(updateAnimationTimePosition)
    end
    if props.AnimationSpeed then
        local function updateAnimationSpeed()
            local model: Model? = peek(model)
            local animationSpeed = peek(props.AnimationSpeed) or 1
            if not model or not animationSpeed then
                return
            end

            for _, animator in model:QueryDescendants("Animator") do
                for _, track in animator:GetPlayingAnimationTracks() do
                    track:AdjustSpeed(animationSpeed)
                end
            end
        end
        scope:Observer(props.AnimationSpeed):onChange(updateAnimationSpeed)
        scope:Observer(animationTrack):onChange(updateAnimationSpeed)
        scope:Observer(model):onChange(updateAnimationSpeed)
    end
end

local function reusableModel(scope, props, context)
    local scope = innerScope(scope, Fusion, State, Components)
    local deriveScope = require("@packages/Fusion").deriveScope
    local model = scope:Value(nil)
    local isVisible = scope:Value(false)
    local modelScope
    local revision = 0
    local loadedSource, loadedGeneration
    local requestedSource, requestedGeneration
    local loading = false
    local destroyed = false
    local animationThread, accessoryThread
    local animationRevision, accessoryRevision = 0, 0
    local animationTrack
    local animationDirty = true
    local accessoryDirty = true
    local originalScale = 1
    local cframeDirty, scaleDirty = false, false
    local pausedTracks = {}

    local function active()
        return not destroyed and peek(context.Active) == true
    end
    local function cancel(thread)
        if thread and thread ~= coroutine.running() then
            pcall(task.cancel, thread)
        end
    end
    local function cancelAnimation()
        -- Cancellation is best effort. Invalidate ownership even if the task is currently
        -- running or an external operation resumes after cancellation.
        animationRevision += 1
        local previous = animationThread
        animationThread = nil
        cancel(previous)
    end
    local function cancelAccessory()
        accessoryRevision += 1
        local previous = accessoryThread
        accessoryThread = nil
        cancel(previous)
    end
    local function tracksOf(current)
        local tracks = {}
        if current then
            for _, animator in current:QueryDescendants("Animator") do
                for _, track in animator:GetPlayingAnimationTracks() do
                    tracks[track] = true
                end
            end
        end
        return tracks
    end
    local function valid(token, source, generation)
        return active() and revision == token and peek(props.Model) == source and peek(context.Generation) == generation
    end
    local function clearModel()
        revision += 1
        cancelAnimation()
        cancelAccessory()
        animationTrack = nil
        loading = false
        loadedSource, loadedGeneration = nil, nil
        requestedSource, requestedGeneration = nil, nil
        animationDirty, accessoryDirty = true, true
        cframeDirty, scaleDirty = false, false
        table.clear(pausedTracks)
        isVisible:set(false)
        model:set(nil)
        if props.AnimationOutput then
            props.AnimationOutput:set(nil)
        end
        local previous = modelScope
        modelScope = nil
        if previous then
            previous:doCleanup()
        end
    end
    local function applyPresentation()
        local current = peek(model)
        if not active() or not current then
            return
        end
        if cframeDirty then
            current:PivotTo(peek(props.CFrame) or CFrame.identity)
            cframeDirty = false
        end
        if scaleDirty then
            local scale = peek(props.Scale)
            if scale ~= nil then
                current:ScaleTo(originalScale * scale)
            end
            scaleDirty = false
        end
        local timePosition = peek(props.AnimationTimePosition)
        local speed = peek(props.AnimationSpeed)
        if timePosition == nil and speed == nil then
            return
        end
        for track in tracksOf(current) do
            if timePosition ~= nil then
                track.TimePosition = timePosition
            end
            if speed ~= nil then
                track:AdjustSpeed(speed)
            end
        end
    end
    local function pause()
        isVisible:set(false)
        if animationThread then
            animationDirty = true
        end
        if accessoryThread then
            accessoryDirty = true
        end
        cancelAnimation()
        cancelAccessory()
        local current = peek(model)
        if current and props.Accessory ~= nil then
            -- SetupUnitAccessory owns a separate async loader. Its existing
            -- holder.Destroying hook cancels that loader; our task alone cannot.
            local holder = current:FindFirstChild("_AccessoryModel")
            if holder then
                holder:Destroy()
            end
            accessoryDirty = true
        end
        for track in tracksOf(current) do
            if pausedTracks[track] == nil then
                pausedTracks[track] = track.Speed
            end
            track:AdjustSpeed(0)
        end
    end

    local function updateAnimation()
        local current = peek(model)
        if not active() or not current or not current:IsDescendantOf(game) then
            return
        end
        if not peek(props.Animated) then
            for track in tracksOf(current) do
                if pausedTracks[track] == nil then
                    pausedTracks[track] = track.Speed
                end
                track:AdjustSpeed(0)
            end
            return
        end
        for track, speed in pausedTracks do
            pcall(function()
                track:AdjustSpeed(peek(props.AnimationSpeed) or speed)
            end)
        end
        table.clear(pausedTracks)
        if not animationDirty and animationTrack and animationTrack.IsPlaying then
            applyPresentation()
            return
        end
        if animationThread then
            return
        end
        local token, source, generation = revision, loadedSource, loadedGeneration
        animationRevision += 1
        local jobRevision = animationRevision
        local currentScope = modelScope
        local requestedAnimation = peek(props.Animation)
        local function ownsAnimation()
            return animationRevision == jobRevision
                and valid(token, source, generation)
                and peek(model) == current
                and peek(props.Animation) == requestedAnimation
                and peek(props.Animated)
        end
        animationThread = task.defer(function()
            if not ownsAnimation() then
                return
            end
            local success, track = animateModel(current, requestedAnimation, peek(props.AnimationPriority))
            if not ownsAnimation() then
                -- A superseded pending animation retires its entire model. Cached tracks
                -- returned late therefore belong only to that retired clone.
                if track then
                    pcall(function()
                        track:Stop(0)
                        track:Destroy()
                    end)
                end
                return
            end
            animationThread = nil
            if success and track then
                animationTrack = track
                animationDirty = false
                table.clear(pausedTracks)
                if props.AnimationOutput then
                    props.AnimationOutput:set(track)
                end
                applyPresentation()
            end
        end)
        table.insert(currentScope, animationThread)
    end
    local function updateAccessory()
        local current = peek(model)
        if not active() or not current or not props.Accessory or not accessoryDirty then
            return
        end
        cancelAccessory()
        local token, source, generation = revision, loadedSource, loadedGeneration
        local jobRevision = accessoryRevision
        local requestedAccessory = peek(props.Accessory)
        local currentScope = modelScope
        local function ownsAccessory()
            return accessoryRevision == jobRevision
                and valid(token, source, generation)
                and peek(model) == current
                and peek(props.Accessory) == requestedAccessory
        end
        accessoryThread = task.defer(function()
            if not ownsAccessory() then
                return
            end
            local ok, err = pcall(Actions.SetupUnitAccessory, current, requestedAccessory)
            if not ownsAccessory() then
                return
            end
            accessoryThread = nil
            accessoryDirty = not ok
            if not ok then
                warn(err)
            end
        end)
        table.insert(currentScope, accessoryThread)
    end
    local function resume()
        applyPresentation()
        updateAnimation()
        updateAccessory()
        if active() and peek(model) then
            isVisible:set(true)
        end
    end

    local function syncModel()
        if destroyed then
            return
        end
        local source = peek(props.Model)
        local generation = peek(context.Generation)
        if peek(model) and loadedSource == source and loadedGeneration == generation then
            if active() then
                resume()
            elseif animationThread then
                -- The external animation helper may still be completing. Retiring its
                -- clone isolates late writes even when cancellation fails.
                clearModel()
            else
                pause()
            end
            return
        end
        if loading and requestedSource == source and requestedGeneration == generation and active() then
            return
        end
        clearModel()
        if not active() or source == nil then
            return
        end
        loading = true
        requestedSource, requestedGeneration = source, generation
        local token = revision
        local currentScope = deriveScope(scope, Fusion, State, Components)
        modelScope = currentScope
        local function isCurrent()
            return modelScope == currentScope and valid(token, source, generation)
        end
        table.insert(
            currentScope,
            task.defer(function()
                local newModel = getModel(source, peek(props.CFrame), nil, isCurrent)
                if not newModel then
                    return
                end
                if not isCurrent() then
                    newModel:Destroy()
                    return
                end
                trackModelCleanup(currentScope, newModel)
                optimizeModel(newModel)
                stepEditModeAnimations(currentScope, newModel, active)
                local initialCFrame = peek(props.CFrame)
                newModel:PivotTo(initialCFrame or CFrame.identity)
                if props.OnModelCreated then
                    local ok, err = pcall(props.OnModelCreated, currentScope, newModel)
                    if not ok then
                        warn(err)
                    end
                end
                if not isCurrent() then
                    return
                end
                if peek(props.CFrame) ~= initialCFrame then
                    newModel:PivotTo(peek(props.CFrame) or CFrame.identity)
                end
                originalScale = newModel:GetScale()
                local scale = peek(props.Scale)
                if scale ~= nil then
                    newModel:ScaleTo(originalScale * scale)
                end
                cframeDirty, scaleDirty = false, false
                if newModel.PrimaryPart and props.Anchored ~= false then
                    newModel.PrimaryPart.Anchored = true
                end
                if props.Parent then
                    newModel.Parent = props.Parent
                end
                loadedSource, loadedGeneration = source, generation
                requestedSource, requestedGeneration = nil, nil
                loading = false
                table.insert(
                    currentScope,
                    newModel.AncestryChanged:Connect(function()
                        if isCurrent() then
                            updateAnimation()
                        end
                    end)
                )
                model:set(newModel)
                resume()
            end)
        )
    end

    local function observe(input, callback)
        if input ~= nil then
            table.insert(scope, scope:Observer(input):onChange(callback))
        end
    end
    observe(props.Model, syncModel)
    observe(context.Generation, syncModel)
    observe(context.Active, syncModel)
    observe(props.CFrame, function()
        cframeDirty = true
        applyPresentation()
    end)
    observe(props.Scale, function()
        scaleDirty = true
        applyPresentation()
    end)
    observe(props.AnimationSpeed, applyPresentation)
    observe(props.AnimationPriority, function()
        if animationTrack then
            animationTrack.Priority = peek(props.AnimationPriority) or Enum.AnimationPriority.Action
        end
    end)
    observe(props.AnimationTimePosition, applyPresentation)
    observe(props.Animation, function()
        local wasPending = animationThread ~= nil
        cancelAnimation()
        animationDirty = true
        if wasPending then
            clearModel()
            syncModel()
        else
            updateAnimation()
        end
    end)
    observe(props.Animated, function()
        local wasPending = animationThread ~= nil
        cancelAnimation()
        if wasPending then
            clearModel()
            syncModel()
        else
            updateAnimation()
        end
    end)
    observe(props.Accessory, function()
        accessoryDirty = true
        updateAccessory()
    end)
    table.insert(scope, function()
        destroyed = true
        clearModel()
    end)
    syncModel()
    return { Visible = isVisible, Model = model }
end

return function(scope: Fusion.Scope, props: Properties)
    local context = RenderContext.get(scope)
    if context ~= nil then
        return reusableModel(scope, props, context)
    end
    local scope = innerScope(scope, Fusion, State, Components)
    local modelScope = scoped(scope, Fusion, State, Components)

    local isVisible = scope:Value(false)
    local model = scope:Value()
    local animationTrack = scope:Value()

    local function updateViewport()
        isVisible:set(false)
        modelScope:doCleanup()
        modelScope = scoped(scope, Fusion, State, Components)

        table.insert(
            modelScope,
            task.spawn(function()
                local unitModel = peek(props.Model)
                if not unitModel then
                    return
                end

                model:set(nil)

                local cframe = peek(props.CFrame)
                local newModel = getModel(unitModel, cframe)
                -- debug.profilebegin("ThrottledModelSetup")
                local isAnimated = false

                trackModelCleanup(modelScope, newModel)
                optimizeModel(newModel)
                stepEditModeAnimations(modelScope, newModel)

                modelScope:Observer(props.CFrame):onBind(function()
                    local cframe = peek(props.CFrame) or CFrame.identity
                    newModel:PivotTo(cframe)
                end)
                if props.OnModelCreated then
                    local success, result = pcall(props.OnModelCreated, modelScope, newModel)
                    if not success then
                        warn(result)
                    end
                end
                if props.Scale then
                    local originalScale = newModel:GetScale()

                    modelScope:Observer(props.Scale):onBind(function()
                        local scale = peek(props.Scale)
                        if scale then
                            newModel:ScaleTo(originalScale * scale)
                        end
                    end)
                end
                if props.Parent then
                    newModel.Parent = props.Parent
                end

                if newModel and newModel.PrimaryPart and props.Anchored ~= false then
                    newModel.PrimaryPart.Anchored = true
                end

                if peek(props.Animated) then
                    local function attemptAnimate()
                        if isAnimated or not newModel:IsDescendantOf(game) then
                            return
                        end

                        local success, result =
                            animateModel(newModel, peek(props.Animation), peek(props.AnimationPriority))
                        if success then
                            isAnimated = true
                            animationTrack:set(result)

                            if props.AnimationOutput then
                                props.AnimationOutput:set(result)
                            end
                        end

                        task.wait()
                        isVisible:set(true)
                    end
                    attemptAnimate()

                    if not isAnimated then
                        table.insert(modelScope, newModel.AncestryChanged:Connect(attemptAnimate))
                    end
                else
                    isVisible:set(true)
                end

                model:set(newModel)
                -- debug.profileend()
            end)
        )
    end
    table.insert(scope, scope:Observer(props.Model):onBind(updateViewport))
    table.insert(scope, function()
        modelScope:doCleanup()
    end)

    setupObservers(scope, props, model, animationTrack)

    if props.Accessory then
        local function updateAccessory()
            local model = peek(model)
            local accessory = peek(props.Accessory)
            if not model then
                return
            end

            table.insert(modelScope, task.spawn(Actions.SetupUnitAccessory, model, accessory))
        end
        scope:Observer(props.Accessory):onChange(updateAccessory)
        scope:Observer(model):onChange(updateAccessory)
    end

    return {
        Visible = isVisible,
        Model = model
    }
end
