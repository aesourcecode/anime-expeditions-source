local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Package = script:FindFirstAncestor("FusionPackage")

local Constants = require(Package.Constants)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local peek = Fusion.peek

local Components = {
    TweenedGraphemes = require(Package.Components.Processors.String.TweenedGraphemes),
    UnitProcessor = require(Package.Components.Processors.Asset.Unit)
}

local trackedInstances = {}

local currentCamera = workspace.CurrentCamera
local raycastParams = RaycastParams.new()

local activeHoveringState: {
    Scope: Fusion.Scope,
    State: Fusion.Computed<ColorSequence>,
    DependentCount: number
}
local activePressingState: {
    Scope: Fusion.Scope,
    State: Fusion.Computed<ColorSequence>,
    DependentCount: number
}
local activeSelectedState: {
    Scope: Fusion.Scope,
    State: Fusion.Computed<ColorSequence>,
    DependentCount: number
}

local function getHoveringState(externalScope: Fusion.Scope)
    if not activeHoveringState then
        local scope = Fusion.scoped(Fusion, State, Components)
        local hoveringState = scope:GetState("HoveringInstance")

        table.insert(
            scope,
            RunService.RenderStepped:Connect(function()
                raycastParams.IncludeInstances = trackedInstances

                local mousePosition = UserInputService:GetMouseLocation()
                local ray = currentCamera:ViewportPointToRay(mousePosition.X, mousePosition.Y)
                local raycastResult = workspace:Raycast(ray.Origin, ray.Direction * 1000, raycastParams)
                local hitInstance = raycastResult and raycastResult.Instance

                if hitInstance and not table.find(trackedInstances, hitInstance) then
                    repeat
                        hitInstance = hitInstance.Parent
                    until not hitInstance or table.find(trackedInstances, hitInstance)
                end

                if hitInstance ~= peek(hoveringState) then
                    hoveringState:set(hitInstance)
                end
            end)
        )

        activeHoveringState = {
            Scope = scope,
            State = hoveringState,
            DependentCount = 0
        }
    end

    activeHoveringState.DependentCount += 1

    table.insert(externalScope, function()
        activeHoveringState.DependentCount -= 1

        if activeHoveringState.DependentCount <= 0 then
            activeHoveringState.Scope:doCleanup()
            activeHoveringState = nil :: any
        end
    end)
    return activeHoveringState.State
end

local function getPressingState(externalScope: Fusion.Scope)
    local hoveringState = getHoveringState(externalScope)

    if not activePressingState then
        local scope = Fusion.scoped(Fusion, State, Components)
        local pressingState = scope:GetState("PressingInstance")

        scope:BindInput("ClickInstance", function(isPressed: boolean)
            local hoveringInstance = peek(hoveringState)
            if isPressed and hoveringInstance then
                pressingState:set(hoveringInstance)
            else
                pressingState:set(nil)
            end
        end)
        scope:Observer(hoveringState):onChange(function()
            if not peek(hoveringState) then
                pressingState:set(nil)
            end
        end)

        activePressingState = {
            Scope = scope,
            State = pressingState,
            DependentCount = 0
        }
    end

    activePressingState.DependentCount += 1

    table.insert(externalScope, function()
        activePressingState.DependentCount -= 1

        if activePressingState.DependentCount <= 0 then
            activePressingState.Scope:doCleanup()
            activePressingState = nil :: any
        end
    end)
    return activePressingState.State
end

local function getSelectedState(externalScope: Fusion.Scope)
    local hoveringState = getHoveringState(externalScope)

    if not activeSelectedState then
        local scope = Fusion.scoped(Fusion, State, Components)
        local selectedState = scope:GetState("SelectedInstance")

        scope:BindInput("ClickInstance", function(isPressed: boolean)
            if not isPressed then
                return
            end

            local hoveringInstance = peek(hoveringState)
            local _selectedInstance = peek(selectedState)
            if hoveringInstance then
                selectedState:set(hoveringInstance)
            else
                selectedState:set(nil)
            end
        end)

        activeSelectedState = {
            Scope = scope,
            State = selectedState,
            DependentCount = 0
        }
    end

    activeSelectedState.DependentCount += 1

    table.insert(externalScope, function()
        activeSelectedState.DependentCount -= 1

        if activeSelectedState.DependentCount <= 0 then
            activeSelectedState.Scope:doCleanup()
            activeSelectedState = nil :: any
        end
    end)
    return activeSelectedState.State
end

local function ViewportInput(
    scope: Fusion.Scope,
    instance: Fusion.UsedAs<Instance>,
    speed: Fusion.UsedAs<number>?,
    damping: Fusion.UsedAs<number>?
)
    local scope = Fusion.innerScope(scope, Fusion, State, Components)
    local currentInstance

    -- Add instance to tracked instance array
    scope:Observer(instance):onBind(function()
        if currentInstance then
            local index = table.find(trackedInstances, currentInstance)
            if index then
                table.remove(trackedInstances, index)
            end
            currentInstance = nil
        end

        local instance = peek(instance)
        if instance then
            table.insert(trackedInstances, instance)
            currentInstance = instance
        end
    end)
    table.insert(scope, function()
        if currentInstance then
            local index = table.find(trackedInstances, currentInstance)
            if index then
                table.remove(trackedInstances, index)
            end
            currentInstance = nil
        end
    end)

    local hoveringState = getHoveringState(scope)
    local pressingState = getPressingState(scope)
    local selectedState = getSelectedState(scope)
    local isHovering = scope:IsEqual(hoveringState, instance)
    local isPressing = scope:IsEqual(pressingState, instance)
    local isSelected = scope:IsEqual(selectedState, instance)

    local speed = speed or Constants.Spring.Speed
    local damping = damping or Constants.Spring.Damping

    return {
        Hovering = isHovering,
        Pressing = isPressing,
        Selected = isSelected,

        HoverAlpha = scope:Switch(isHovering)({
            [true] = 1,
            [false] = 0
        }),
        PressAlpha = scope:Switch(isPressing)({
            [true] = 1,
            [false] = 0
        }),
        SelectAlpha = scope:Switch(isSelected)({
            [true] = 1,
            [false] = 0
        }),

        Spring = scope:Spring(
            scope:Computed(function(use, scope)
                local isHovering = use(isHovering)
                local isPressing = use(isPressing)
                local isSelected = use(isSelected)
                local scale = 0

                if isHovering then
                    scale += 0.5
                end
                if isSelected then
                    scale += 0.5
                end
                if isPressing then
                    scale *= 0.85
                end
                return scale
            end),
            speed,
            damping
        )
    }
end

export type State = typeof(ViewportInput())
return ViewportInput
