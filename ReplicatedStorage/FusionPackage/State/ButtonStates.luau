local Package = script:FindFirstAncestor("FusionPackage")
local Fusion = require("@packages/Fusion")
local RenderContext = require(Package.Utils.RenderContext)
local GuiService = game:GetService("GuiService")
local Constants = require(Package.Constants)
local Utils = require(Package.Utils)
local xtypeof = require("@packages/Fusion").xtypeof
local GetState = require(Package.State.GetState)
local IsEqual = require(Package.State.IsEqual)
local IsNotEqual = require(Package.State.IsNotEqual)
local Or = require(Package.State.Or)
local PropertyOf = require(Package.State.PropertyOf)
local peek = Fusion.peek

local function ButtonStates(
    scope: Fusion.Scope,
    button: Fusion.UsedAs<TextButton?>,
    speed: number?,
    damping: number?,
    scaleFactor: number?,
    animations: { [string]: boolean }?
)
    local context = RenderContext.get(scope)
    local guiState = PropertyOf(scope, button, "GuiState")
    local isSelected = PropertyOf(scope, button, "Selected")

    local isPressing = IsEqual(scope, guiState, Enum.GuiState.Press)
    local isInteractable = IsNotEqual(scope, guiState, Enum.GuiState.NonInteractable)
    if context then
        local selected, pressing, interactable = isSelected, isPressing, isInteractable
        isSelected = scope:Computed(function(use)
            return use(context.Active) and use(selected) == true
        end)
        isPressing = scope:Computed(function(use)
            return use(context.Active) and use(pressing)
        end)
        isInteractable = scope:Computed(function(use)
            return use(context.Active) and use(interactable)
        end)
    end

    local hoveringGui = GetState(scope, "HoveringActiveGui")
    local rawHovering = scope:Computed(function(use)
        if context and not use(context.Active) then
            return false
        end
        local hoveringGui = use(hoveringGui)
        local button = use(button)
        return hoveringGui ~= nil and hoveringGui == button
    end)
    local isHovering = scope:Computed(function(use, scope: typeof(scope))
        return use(isPressing) or use(rawHovering)
    end)

    -- Omitted selection preserves the existing full animation API. Opt-in callers request
    -- only the animated outputs they consume.
    local allAnimations = animations == nil
    local animations = animations or {}
    local scaleFactor = scaleFactor or 1
    local uiScale = if allAnimations or animations.UIScale
        then scope:Spring(
            scope:Computed(function(use, scope)
                local isInteractable = use(isInteractable)
                local scale = 1

                if isInteractable ~= false then
                    local isHovering = use(isHovering)
                    local isPressing = use(isPressing)
                    local isSelected = use(isSelected)

                    if isPressing then
                        scale *= (1 - 0.15 * scaleFactor)
                    end
                    if isHovering then
                        scale += 0.1 * scaleFactor
                    end
                    if isSelected then
                        scale += 0.1 * scaleFactor
                    end
                end
                return scale
            end),
            speed or Constants.Spring.Speed,
            damping or Constants.Spring.Damping
        )
        else nil

    local stateSpring = if allAnimations or animations.Spring
        then scope:Spring(
            scope:Computed(function(use, scope: typeof(scope))
                return if use(isHovering) and not use(isPressing) then 1 else 0
            end),
            speed or Constants.Spring.Speed,
            damping or Constants.Spring.Damping
        )
        else nil
    local hoverSpring = if allAnimations or animations.HoverSpring
        then scope:Spring(
            scope:Computed(function(use, scope: typeof(scope))
                return if use(isHovering) or use(isPressing) then 1 else 0
            end),
            speed or Constants.Spring.Speed,
            damping or Constants.Spring.Damping
        )
        else nil
    local selectionSpring = if allAnimations or animations.SelectionSpring
        then scope:Spring(
            scope:Computed(function(use, scope: typeof(scope))
                return if use(isSelected) then 1 else 0
            end),
            speed or Constants.Spring.Speed,
            damping or Constants.Spring.Damping
        )
        else nil
    local hoverSelectionSpring = if allAnimations or animations.HoverSelectionSpring
        then scope:Spring(
            scope:Computed(function(use, scope: typeof(scope))
                return if use(isSelected) or use(isHovering) then 1 else 0
            end),
            speed or Constants.Spring.Speed,
            damping or Constants.Spring.Damping
        )
        else nil

    if uiScale ~= nil then
        local function pressSpring()
            if context and not peek(context.Active) then
                return
            end
            uiScale:addVelocity(-Constants.Spring.Velocity * scaleFactor)
        end

        local connections = {}
        table.insert(scope, connections)

        local function onInputChanged()
            for _, connection in connections do
                connection:Disconnect()
            end
            table.clear(connections)

            local button: TextButton? = peek(button)
            if not button then
                return
            end

            table.insert(
                connections,
                button.MouseButton1Down:Connect(function()
                    Utils.debounceCall(0.25, false, pressSpring)
                end)
            )
            table.insert(
                connections,
                button.MouseButton2Down:Connect(function()
                    Utils.debounceCall(0.25, false, pressSpring)
                end)
            )

            -- Fix button remaining hovered after ancestor ScreenGui is disabled and
            -- re-enabled local function findAncestorScreenGui() local screenGui =
            -- button:FindFirstAncestorWhichIsA("ScreenGui") if screenGui then
            -- table.insert(connections,
            -- screenGui:GetPropertyChangedSignal("Enabled"):Connect(function()
            -- button.Interactable = not button.Interactable button.Interactable = not
            -- button.Interactable end)) end end if button.Parent then
            -- findAncestorScreenGui() else table.insert(connections,
            -- button.AncestryChanged:Once(findAncestorScreenGui)) end -- Update button
            -- state when a new prompt is created table.insert(connections,
            -- promptSignal:Connect(function() button.Interactable = not
            -- button.Interactable button.Interactable = not button.Interactable end))
        end

        if xtypeof(button) == "State" then
            table.insert(scope, scope:Observer(button):onBind(onInputChanged))
        else
            onInputChanged()
        end
    end

    if context then
        local function resetInteraction()
            local instance = peek(button)
            if instance then
                if peek(hoveringGui) == instance then
                    hoveringGui:set(nil)
                end
                local selectedObject = GuiService.SelectedObject
                if selectedObject == instance or (selectedObject and selectedObject:IsDescendantOf(instance)) then
                    GuiService.SelectedObject = nil
                end
            end
            local function reset(spring, value)
                if spring then
                    spring:setVelocity(0)
                    spring:setPosition(value)
                end
            end
            reset(uiScale, 1)
            reset(stateSpring, 0)
            reset(hoverSpring, 0)
            reset(selectionSpring, 0)
            reset(hoverSelectionSpring, 0)
        end
        scope:Observer(context.Active):onBind(function()
            if not peek(context.Active) then
                resetInteraction()
            end
        end)
        scope:Observer(context.Generation):onChange(resetInteraction)
    end

    return {
        Button = button,
        Speed = speed,
        Damping = damping,

        Hovering = isHovering,
        Pressing = isPressing,
        Selected = isSelected,
        HoveringOrSelected = Or(scope, isHovering, isSelected),
        RawHovering = rawHovering,

        UIScale = uiScale,
        Spring = stateSpring,
        HoverSpring = hoverSpring,
        SelectionSpring = selectionSpring,
        HoverSelectionSpring = hoverSelectionSpring
    }
end
export type State = typeof(ButtonStates())
return ButtonStates
