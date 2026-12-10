local Package = script:FindFirstAncestor("FusionPackage")

local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local RenderContext = require(Package.Utils.RenderContext)
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local ButtonStates = require(Package.State.ButtonStates)

export type Properties = {
    ButtonStates: ButtonStates.State,
    RepeatActivationInterval: Fusion.UsedAs<number>?,
    RepeatActivationDelay: Fusion.UsedAs<number>?,
    RepeatActivationKey: Fusion.UsedAs<any>?,
    LockRepeatActivation: Fusion.UsedAs<boolean>?,
    Disabled: Fusion.UsedAs<boolean>?,
    Interactable: Fusion.UsedAs<boolean>?,
    OnActivated: (() -> ())?
}
export type State = {
    Activated: Utils.Signal,
    OsClock: Fusion.UsedAs<number>?,
    StartTime: Fusion.UsedAs<number>?,
    StartAlpha: Fusion.UsedAs<number>?,
    IsRepeating: Fusion.UsedAs<boolean>?,
    IsLocked: Fusion.UsedAs<boolean>?,
    LockEnabled: Fusion.UsedAs<boolean>?,
    OnInputBegan: ((input: InputObject) -> ())?,
    ShouldActivate: (() -> boolean)?
}

local function RepeatActivation(scope: Fusion.Scope, props: Properties): State
    local activatedSignal = Utils.Signal.new()
    table.insert(scope, activatedSignal)

    if props.RepeatActivationInterval == nil then
        return { Activated = activatedSignal }
    end

    -- States
    local scope = innerScope(scope, Fusion, State)
    local context = RenderContext.get(scope)
    local buttonStates = props.ButtonStates
    local repeatStartTime = scope:Value()
    local isLocked = scope:Value(false)
    local osClock = scope:OsClock(false)
    local lockEnabled = scope:Fallback(
        props.LockRepeatActivation,
        scope:KeyOf(Dependencies.PlayerData, "Settings", "LockAutoReroll"),
        Dependencies.Information.Settings.Default.LockAutoReroll or false
    )
    local canActivate = scope:Computed(function(use)
        return not use(props.Disabled) and use(props.Interactable) ~= false and (not context or use(context.Active))
    end)
    local alpha = scope:Computed(function(use)
        local startTime = use(repeatStartTime)
        if not startTime then
            return 0
        end

        local activationDelay = use(props.RepeatActivationDelay) or 0.5
        return math.clamp((use(osClock) - startTime) / math.max(activationDelay, 0.001), 0, 1)
    end)
    local isRepeating = scope:IsEqual(alpha, 1)

    -- Repeat session
    local repeatThread: thread?
    local session = 0
    local suppressActivation = false
    local stoppedOnPress = false

    local function stopRepeat(suppressClick: boolean?)
        session += 1
        if repeatThread then
            task.cancel(repeatThread)
            repeatThread = nil
        end
        if suppressClick then
            suppressActivation = true
        end
        isLocked:set(false)
        repeatStartTime:set(nil)
    end

    local function isAvailable(): boolean
        if not peek(canActivate) then
            return false
        end

        local button = peek(buttonStates.Button)
        if button then
            if not button.Parent or not button.Interactable then
                return false
            end
            local ancestor: Instance? = button
            while ancestor do
                if ancestor:IsA("GuiObject") and not ancestor.Visible then
                    return false
                end
                if ancestor:IsA("LayerCollector") and not ancestor.Enabled then
                    return false
                end
                ancestor = ancestor.Parent
            end
        end
        return true
    end

    local function startRepeat()
        stopRepeat()
        if not isAvailable() or not peek(props.RepeatActivationInterval) then
            return
        end

        local currentSession = session
        local target = peek(props.RepeatActivationKey)
        local generation = context and peek(context.Generation)

        local function isCurrent(): boolean
            return session == currentSession
                and isAvailable()
                and peek(props.RepeatActivationKey) == target
                and (not context or peek(context.Generation) == generation)
        end

        local function repeatActivation()
            repeatThread = nil
            if not isCurrent() or (not peek(isLocked) and not peek(buttonStates.Pressing)) then
                stopRepeat()
                return
            end

            local interval = peek(props.RepeatActivationInterval)
            if not interval then
                stopRepeat(true)
                return
            end
            if peek(lockEnabled) then
                isLocked:set(true)
                -- Releasing the starting hold must not roll once more or stop the lock.
                suppressActivation = true
            end

            activatedSignal:Fire(currentSession, target, generation)
            if isCurrent() then
                repeatThread = task.delay(math.max(interval, 0.01), repeatActivation)
            end
        end

        repeatThread = task.delay(0.1, function()
            repeatThread = nil
            if not isCurrent() or not peek(buttonStates.Pressing) then
                stopRepeat()
                return
            end

            repeatStartTime:set(os.clock())
            repeatThread = task.delay(peek(props.RepeatActivationDelay) or 0.5, repeatActivation)
        end)
    end

    -- Input callbacks
    local function stopOnPress()
        stoppedOnPress = true
        stopRepeat(true)
    end

    local function onInputBegan(input: InputObject)
        local inputType = input.UserInputType
        if
            inputType ~= Enum.UserInputType.MouseButton1
            and inputType ~= Enum.UserInputType.Touch
            and input.KeyCode ~= Enum.KeyCode.ButtonA
        then
            return
        end

        if peek(isLocked) then
            stopOnPress()
        elseif not peek(buttonStates.Pressing) or not stoppedOnPress then
            stoppedOnPress = false
            suppressActivation = false

            -- A hidden prompt can leave GuiState pressed after the original input ends. A
            -- fresh input must restart the hold even without another Pressing change.
            if peek(buttonStates.Pressing) and not repeatThread then
                startRepeat()
            end
        end
    end

    local function shouldActivate(): boolean
        if suppressActivation then
            return false
        end
        if peek(isLocked) then
            stopOnPress()
            return false
        end
        return isAvailable()
    end

    scope:Observer(buttonStates.Pressing):onChange(function()
        if peek(buttonStates.Pressing) then
            if stoppedOnPress then
                return
            end
            if peek(isLocked) then
                stopOnPress()
                return
            end

            suppressActivation = false
            startRepeat()
        else
            stoppedOnPress = false
            if not peek(isLocked) then
                stopRepeat()
            end
        end
    end)
    scope:Observer(buttonStates.RawHovering):onChange(function()
        if not peek(buttonStates.RawHovering) and not peek(isLocked) then
            stopRepeat()
        end
    end)
    scope:Observer(canActivate):onChange(function()
        if not peek(canActivate) then
            stopRepeat(true)
        end
    end)
    scope:Observer(lockEnabled):onChange(function()
        stopRepeat(true)
    end)
    scope
        :Observer(scope:Computed(function(use)
            return use(props.RepeatActivationKey)
        end))
        :onChange(function()
            stopRepeat(true)
        end)
    if context then
        scope:Observer(context.Generation):onChange(function()
            stopRepeat(true)
        end)
    end

    -- Confirmation and selection prompts end a locked session without restarting it.
    local promptCreated = scope:GetSignal("PromptCreated")
    table.insert(
        scope,
        promptCreated:Connect(function()
            if peek(lockEnabled) then
                stopRepeat(true)
            end
        end)
    )
    if props.OnActivated then
        table.insert(
            scope,
            activatedSignal:Connect(function(activationSession, activationTarget, activationGeneration)
                -- Signals can be deferred until after the user has stopped or changed
                -- targets.
                if
                    activationSession == session
                    and peek(props.RepeatActivationKey) == activationTarget
                    and (not context or peek(context.Generation) == activationGeneration)
                    and peek(repeatStartTime)
                    and isAvailable()
                then
                    props.OnActivated()
                end
            end)
        )
    end
    table.insert(scope, function()
        session += 1
        if repeatThread then
            task.cancel(repeatThread)
            repeatThread = nil
        end
    end)

    return {
        OsClock = osClock,
        StartTime = repeatStartTime,
        StartAlpha = alpha,
        IsRepeating = isRepeating,
        IsLocked = isLocked,
        LockEnabled = lockEnabled,
        Activated = activatedSignal,
        OnInputBegan = onInputBegan,
        ShouldActivate = shouldActivate
    }
end

return RepeatActivation
