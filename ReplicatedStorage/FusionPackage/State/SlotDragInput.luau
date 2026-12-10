local UserInputService = game:GetService("UserInputService")

local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local GetState = require(Package.State.GetState)
local KeyOf = require(Package.State.KeyOf)
local Signal = require(Package.Utils.Signal)
local peek = Fusion.peek
local innerScope = Fusion.innerScope

local DRAG_START_DISTANCE = 8
local TOUCH_HOLD_DURATION = 0.35

export type Properties = {
    GuiObject: Fusion.UsedAs<GuiObject>,
    ID: Fusion.UsedAs<string>?,
    Identity: Fusion.UsedAs<any>?,
    Data: (() -> any)?,
    PreviewRotation: Fusion.UsedAs<number>?,
    DragEnabled: Fusion.UsedAs<boolean>?,
    DragOverEnabled: Fusion.UsedAs<boolean>?,
    Accepts: ((dragState: any) -> boolean)?
}

local targets = {}
local activeGesture = nil

local function isVisible(guiObject: GuiObject): boolean
    if not guiObject:IsDescendantOf(game) then
        return false
    end

    local ancestor: Instance? = guiObject
    while ancestor do
        if ancestor:IsA("GuiObject") and not ancestor.Visible then
            return false
        elseif ancestor:IsA("LayerCollector") and not ancestor.Enabled then
            return false
        end
        ancestor = ancestor.Parent
    end
    return true
end

local function pointerPosition(input: InputObject): Vector2
    -- Use the event position, including on release; a later queued gesture may already
    -- have moved the mouse by the time this callback runs.
    return Vector2.new(input.Position.X, input.Position.Y)
end

local function isWithinBounds(guiObject: GuiObject, position: Vector2): boolean
    local offset = position - guiObject.AbsolutePosition
    local size = guiObject.AbsoluteSize
    return offset.X >= 0 and offset.Y >= 0 and offset.X <= size.X and offset.Y <= size.Y
end

local function findTarget(gesture, position: Vector2)
    local objects = gesture.Container:GetGuiObjectsAtPosition(position.X, position.Y)
    for _, object in objects do
        if not isVisible(object) then
            continue
        end
        if gesture.Preview and object:IsDescendantOf(gesture.Preview) then
            continue
        end

        local ancestor = object
        while ancestor and ancestor ~= gesture.Container do
            local target = targets[ancestor]
            -- Decorative descendants can extend beyond the actual drop area.
            if target and isWithinBounds(ancestor, position) then
                if
                    ancestor ~= gesture.Object
                    and peek(target.Props.DragOverEnabled) ~= false
                    and isVisible(ancestor)
                    and target.Props.Accepts(gesture.State)
                then
                    return target
                end
                return nil
            end
            ancestor = ancestor.Parent
        end

        -- An unrelated input surface above a target owns the drop.
        if object:IsA("GuiButton") or object.Active then
            return nil
        end
    end
    return nil
end

local function makePreview(gesture, rotation: number)
    local object = gesture.Object
    local scale = 1
    local ancestor = object.Parent
    while ancestor and ancestor ~= gesture.Container do
        if ancestor:IsA("GuiObject") then
            local uiScale = ancestor:FindFirstChildOfClass("UIScale")
            if uiScale then
                scale *= uiScale.Scale
            end
        end
        ancestor = ancestor.Parent
    end
    scale = math.max(scale, 0.001)
    gesture.Scale = scale

    local preview = Instance.new("ScreenGui")
    preview.Name = "SlotDragPreview"
    local screenGui = object:FindFirstAncestorWhichIsA("ScreenGui")
    preview.DisplayOrder = math.max(1000, if screenGui then screenGui.DisplayOrder + 1 else 0)
    preview.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    preview.ScreenInsets = Enum.ScreenInsets.None
    preview.ResetOnSpawn = false
    preview.Parent = gesture.Container
    gesture.Preview = preview

    local canvas = Instance.new("Frame")
    canvas.Size = UDim2.fromScale(1, 1)
    canvas.BackgroundTransparency = 1
    canvas.Parent = preview
    gesture.Canvas = canvas

    local holder = Instance.new("Frame")
    local size = object.AbsoluteSize / scale
    holder.Size = UDim2.fromOffset(size.X, size.Y)
    holder.BackgroundTransparency = 1
    holder.Parent = canvas
    gesture.Holder = holder

    local uiScale = Instance.new("UIScale")
    uiScale.Scale = scale
    uiScale.Parent = holder

    -- Clone the native visual once; recycled inventory data cannot change it mid-drag.
    local clone = object:Clone()
    clone.Position = UDim2.new()
    clone.AnchorPoint = Vector2.zero
    clone.Size = UDim2.fromScale(1, 1)
    clone.AutomaticSize = Enum.AutomaticSize.None
    clone.Rotation = rotation
    clone.Parent = holder
    gesture.PreviewObject = clone
    for _, descendant in { clone, unpack(clone:GetDescendants()) } do
        if descendant:IsA("GuiObject") then
            descendant.Active = false
            descendant.Selectable = false
            if descendant:IsA("GuiButton") then
                descendant.Interactable = false
            end
        end
    end
end

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion)
    local dragState = GetState(scope, "Drag")
    local dragging = scope:Value(false)
    local dragOffset = scope:Value(Vector2.zero)
    local draggingOver = scope:Value(nil)
    local dragEndedOn = Signal.new()
    local target = {
        Props = props,
        Hover = draggingOver,
        Signal = dragEndedOn
    }
    local bindingScope = nil
    local gesture = nil
    local suppressActivation = false
    local alive = true

    -- Gesture Lifetime
    local function finish()
        local ending = gesture
        if not ending then
            return
        end
        gesture = nil
        if activeGesture == ending then
            activeGesture = nil
        end
        if ending.Target then
            ending.Target.Hover:set(nil)
        end
        if ending.HoldThread then
            task.cancel(ending.HoldThread)
        end
        for _, connection in ending.Connections do
            connection:Disconnect()
        end
        if ending.Preview then
            ending.Preview:Destroy()
        end
        if ending.ScrollingEnabled ~= nil and ending.Scroller and ending.Scroller.Parent then
            ending.Scroller.ScrollingEnabled = ending.ScrollingEnabled
        end
        dragging:set(false)
        dragOffset:set(Vector2.zero)

        -- Existing event drop targets and Activated callbacks read Drag on release.
        task.defer(function()
            if not alive then
                return
            end
            if peek(dragState) == ending.State then
                dragState:set(nil)
            end
        end)
    end

    local function isCurrent()
        return gesture ~= nil
            and peek(props.DragEnabled) ~= false
            and peek(props.Identity) == gesture.Identity
            and isVisible(gesture.Object)
    end

    local function startDrag(current)
        current.State = {
            GuiObject = current.Object,
            ID = peek(props.ID),
            Data = if props.Data then props.Data() else nil
        }
        if current.Scroller then
            current.ScrollingEnabled = current.Scroller.ScrollingEnabled
            current.Scroller.ScrollingEnabled = false
        end
        makePreview(current, peek(props.PreviewRotation) or 0)
        suppressActivation = true
        dragging:set(true)
        dragState:set(current.State)
    end

    local function cancelPickup()
        -- A scroll must not turn into a slot click when the finger is released.
        suppressActivation = true
        finish()
    end

    local function update(position: Vector2)
        if not isCurrent() then
            finish()
            return
        end
        local current = gesture
        if not current.State then
            if (position - current.Start).Magnitude < DRAG_START_DISTANCE then
                return
            end
            -- Only the stationary hold timer may start a touch drag. Once a finger
            -- swipes, scrolling owns that touch until it is released.
            if current.Input.UserInputType == Enum.UserInputType.Touch then
                cancelPickup()
                return
            end
            startDrag(current)
        end

        local offset = position - current.GrabOffset - current.Canvas.AbsolutePosition
        current.Holder.Position = UDim2.fromOffset(offset.X, offset.Y)
        dragOffset:set((position - current.Start) / current.Scale)
        local dropTarget = findTarget(current, position)
        if dropTarget ~= current.Target then
            if current.Target then
                current.Target.Hover:set(nil)
            end
            current.Target = dropTarget
            if dropTarget then
                dropTarget.Hover:set(current.State)
            end
        end
    end

    -- Source and Target Binding
    local function bind()
        finish()
        if bindingScope then
            bindingScope:doCleanup()
            bindingScope = nil
        end
        local object = peek(props.GuiObject)
        if not object then
            return
        end
        bindingScope = innerScope(scope, Fusion)
        if props.Accepts then
            targets[object] = target
            table.insert(bindingScope, function()
                targets[object] = nil
                if activeGesture and activeGesture.Target == target then
                    activeGesture.Target = nil
                end
            end)
        end

        table.insert(
            bindingScope,
            object.InputBegan:Connect(function(input: InputObject)
                if not gesture then
                    suppressActivation = false
                end
                if activeGesture or peek(dragState) or peek(props.DragEnabled) == false then
                    return
                end
                if
                    input.UserInputType ~= Enum.UserInputType.MouseButton1
                    and input.UserInputType ~= Enum.UserInputType.Touch
                then
                    return
                end
                local container = object:FindFirstAncestorWhichIsA("BasePlayerGui")
                if not container or not isVisible(object) then
                    return
                end
                local position = pointerPosition(input)
                gesture = {
                    Object = object,
                    Container = container,
                    Input = input,
                    Identity = peek(props.Identity),
                    Start = position,
                    GrabOffset = position - object.AbsolutePosition,
                    Connections = {}
                }
                activeGesture = gesture

                table.insert(
                    gesture.Connections,
                    UserInputService.InputChanged:Connect(function(changed)
                        if input.UserInputType == Enum.UserInputType.Touch then
                            if changed ~= input then
                                return
                            end
                        elseif changed.UserInputType ~= Enum.UserInputType.MouseMovement then
                            return
                        end
                        update(pointerPosition(changed))
                    end)
                )
                table.insert(
                    gesture.Connections,
                    UserInputService.InputEnded:Connect(function(ended)
                        if ended ~= input or not gesture then
                            return
                        end
                        if
                            ended.UserInputState ~= Enum.UserInputState.Cancel
                            and (input.UserInputType ~= Enum.UserInputType.Touch or gesture.State)
                        then
                            update(pointerPosition(ended))
                            if gesture and gesture.State and gesture.Target then
                                gesture.Target.Signal:Fire(gesture.State)
                            end
                        end
                        finish()
                    end)
                )
                table.insert(gesture.Connections, UserInputService.WindowFocusReleased:Connect(finish))
                table.insert(
                    gesture.Connections,
                    UserInputService.InputBegan:Connect(function(began)
                        if began.KeyCode == Enum.KeyCode.Escape then
                            finish()
                        end
                    end)
                )

                if input.UserInputType == Enum.UserInputType.Touch then
                    local current = gesture
                    local scroller = object:FindFirstAncestorWhichIsA("ScrollingFrame")
                    current.Scroller = scroller
                    local canvasPosition = if scroller then scroller.CanvasPosition else nil
                    if scroller then
                        table.insert(
                            current.Connections,
                            scroller:GetPropertyChangedSignal("CanvasPosition"):Connect(function()
                                if gesture == current and not current.State then
                                    cancelPickup()
                                end
                            end)
                        )
                    end

                    current.HoldThread = task.delay(TOUCH_HOLD_DURATION, function()
                        current.HoldThread = nil
                        if gesture ~= current then
                            return
                        end
                        if not isCurrent() then
                            finish()
                            return
                        end
                        if
                            input.UserInputState ~= Enum.UserInputState.Begin
                            and input.UserInputState ~= Enum.UserInputState.Change
                        then
                            finish()
                            return
                        end
                        local position = pointerPosition(input)
                        if
                            (position - current.Start).Magnitude >= DRAG_START_DISTANCE
                            or (scroller and scroller.CanvasPosition ~= canvasPosition)
                        then
                            cancelPickup()
                            return
                        end

                        -- Leave native touch scrolling enabled until the stationary hold
                        -- succeeds, then show the picked-up slot before it starts moving.
                        startDrag(current)
                        update(position)
                    end)
                end
            end)
        )
    end

    table.insert(scope, dragEndedOn)
    if props.PreviewRotation ~= nil then
        scope:Observer(props.PreviewRotation):onChange(function()
            if gesture and gesture.PreviewObject then
                gesture.PreviewObject.Rotation = peek(props.PreviewRotation) or 0
            end
        end)
    end
    scope:Observer(props.Identity):onChange(finish)
    scope:Observer(props.DragEnabled):onChange(function()
        if peek(props.DragEnabled) == false then
            finish()
        end
    end)
    scope:Observer(props.GuiObject):onBind(bind)
    table.insert(scope, function()
        local ending = gesture
        finish()
        alive = false
        if ending and peek(dragState) == ending.State then
            dragState:set(nil)
        end
    end)

    return {
        Dragging = dragging,
        DraggingOver = draggingOver,
        DragOffset = dragOffset,
        DragEndedOn = dragEndedOn,
        DraggingState = dragState,
        DraggingID = KeyOf(scope, dragState, "ID"),
        IsActivationSuppressed = function()
            return suppressActivation or peek(dragState) ~= nil
        end
    }
end
