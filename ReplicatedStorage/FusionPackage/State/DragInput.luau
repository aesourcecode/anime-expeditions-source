local GuiService = game:GetService("GuiService")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local GetState = require(Package.State.GetState)
local Signal = require(Package.Utils.Signal)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnChange = Fusion.OnChange
local peek = Fusion.peek
local innerScope = Fusion.innerScope

type Properties = {
    GuiObject: Fusion.UsedAs<GuiObject>,
    ID: Fusion.UsedAs<string>?,
    Data: Fusion.UsedAs<any>?,
    UseStartInput: boolean?,
    AllowDragOverSelf: boolean?,
    DragEnabled: Fusion.UsedAs<boolean>?,
    DragOverEnabled: Fusion.UsedAs<boolean>?,
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion)

    local dragState = GetState(scope, "Drag")
    local dragOffset = scope:Value(Vector2.zero)

    -- Determine total UIScale to calculate scaled drag input
    local activeObject = scope:Value()
    local absoluteSize = scope:PropertyOf(props.GuiObject, "AbsoluteSize")
    local absolutePosition = scope:PropertyOf(props.GuiObject, "AbsolutePosition")
    local absoluteScaleSize = scope:Value()

    local scaleFrame = scope:Computed(function(use, scope: typeof(scope))
        local activeObject = use(activeObject)
        if not activeObject then
            return
        end

        return scope:New "Folder" {
            Parent = activeObject,

            [Children] = scope:New "Frame" {
                Size = UDim2.fromOffset(100, 100),
                Position = UDim2.fromScale(1, 1),
                AnchorPoint = Vector2.one,
                BackgroundTransparency = 1,

                [OnChange("AbsoluteSize")] = function(newSize: Vector2)
                    absoluteScaleSize:set(newSize)
                end
            }
        }
    end)
    scope:Observer(scaleFrame):onChange(function() end)

    local uiScale = scope:Computed(function(use, scope: typeof(scope))
        local absoluteScaleSize = use(absoluteScaleSize) or Vector2.one
        return absoluteScaleSize.X / 100
    end)
    local dragAlpha = scope:Computed(function(use, scope: typeof(scope))
        local dragOffset = use(dragOffset)
        local absoluteSize = use(absoluteSize) or Vector2.one
        local absoluteX = math.max(absoluteSize.X, 1)
        local absoluteY = math.max(absoluteSize.Y, 1)
        local x = math.clamp(dragOffset.X / absoluteX, 0, 1)
        local y = math.clamp(dragOffset.Y / absoluteY, 0, 1)
        return Vector2.new(x, y)
    end)

    local inputState = {
        Dragging = scope:Value(false),
        DraggingOver = scope:Value(nil),
        DragOffset = dragOffset,
        DragAlpha = dragAlpha,
        DragEndedOn = Signal.new(),

        DraggingState = dragState,
        DraggingID = scope:KeyOf(dragState, "ID"),
        DraggingData = scope:KeyOf(dragState, "Data"),
        DraggingGuiObject = scope:KeyOf(dragState, "GuiObject")
    }
    table.insert(scope, inputState.DragEndedOn)

    local function resetState()
        inputState.Dragging:set(false)
        inputState.DraggingOver:set(nil)
        inputState.DragOffset:set(Vector2.zero)
    end

    -- Drag Input
    local dragInputScope

    local function setupInput()
        local guiObject: GuiObject = peek(props.GuiObject)
        local isDragEnabled: boolean? = peek(props.DragEnabled)

        activeObject:set(guiObject)

        if dragInputScope then
            dragInputScope:doCleanup()
            dragInputScope = nil
        end

        if isDragEnabled ~= false and typeof(guiObject) == "Instance" and guiObject:IsA("GuiObject") then
            dragInputScope = innerScope(scope, Fusion)

            table.insert(
                dragInputScope,
                guiObject.InputBegan:Connect(function(beganInput: InputObject)
                    if peek(dragState) ~= nil then
                        return
                    end
                    if not Utils.isValidDragInput(beganInput) then
                        return
                    end

                    local dragScope = innerScope(dragInputScope, Fusion)
                    local initialGuiPosition = peek(absolutePosition) or Vector2.zero
                    local guiInset = GuiService:GetGuiInset()
                    local initialInputPosition = UserInputService:GetMouseLocation() - guiInset

                    table.insert(
                        dragScope,
                        RunService.Heartbeat:Connect(function()
                            local currentInputPosition = UserInputService:GetMouseLocation() - guiInset
                            local absolutePosition = peek(absolutePosition)
                            local uiScale = peek(uiScale)

                            if props.UseStartInput then
                                local absoluteSize = peek(absoluteSize)
                                local offset = currentInputPosition - absolutePosition
                                inputState.DragOffset:set(offset)
                                inputState.Dragging:set(true)
                            else
                                local inputOffset = currentInputPosition - initialInputPosition
                                local absoluteOffset = absolutePosition - initialGuiPosition
                                local dragOffset = inputOffset / uiScale - absoluteOffset

                                inputState.DragOffset:set(dragOffset)

                                if
                                    not peek(inputState.Dragging)
                                    and (dragOffset + absoluteOffset).Magnitude / uiScale >= 8
                                then
                                    inputState.Dragging:set(true)
                                end
                            end
                        end)
                    )
                    table.insert(
                        dragScope,
                        UserInputService.InputEnded:Connect(function(endInput: InputObject)
                            if not Utils.isValidDragInput(endInput) then
                                return
                            end

                            resetState()
                            dragScope:doCleanup()
                            dragScope = nil
                        end)
                    )
                    table.insert(dragScope, function()
                        task.delay(0, function()
                            dragState:set(nil)
                        end)
                    end)
                end)
            )

            dragInputScope:Observer(inputState.Dragging):onChange(function()
                if peek(inputState.Dragging) then
                    dragState:set({
                        GuiObject = guiObject,
                        ID = props.ID,
                        Data = props.Data
                    })
                else
                    task.delay(0, function()
                        dragState:set(nil)
                    end)
                end
            end)
        else
            resetState()
        end
    end
    scope:Observer(props.DragEnabled):onChange(setupInput)
    scope:Observer(props.GuiObject):onBind(setupInput)

    -- Drag Over Input
    local dragOverInputScope

    local function setupDragInput()
        local guiObject: GuiObject = peek(props.GuiObject)
        local isDragOverEnabled: boolean? = peek(props.DragOverEnabled)

        if dragOverInputScope then
            dragOverInputScope:doCleanup()
            dragOverInputScope = nil
        end

        if isDragOverEnabled ~= false and typeof(guiObject) == "Instance" and guiObject:IsA("GuiObject") then
            dragOverInputScope = innerScope(scope, Fusion)

            table.insert(
                dragOverInputScope,
                guiObject.MouseEnter:Connect(function()
                    local dragState = peek(dragState)
                    if dragState == nil then
                        return
                    end
                    if peek(props.DragOverEnabled) == false then
                        return
                    end
                    if not props.AllowDragOverSelf and dragState.GuiObject == guiObject then
                        return
                    end

                    inputState.DraggingOver:set(dragState)

                    local dropScope = innerScope(dragOverInputScope, Fusion)

                    table.insert(
                        dropScope,
                        UserInputService.InputEnded:Connect(function(endInput: InputObject)
                            if not Utils.isValidDragInput(endInput) then
                                return
                            end

                            inputState.DragEndedOn:Fire(dragState)
                            inputState.DraggingOver:set(nil)
                            dropScope:doCleanup()
                        end)
                    )
                    table.insert(
                        dropScope,
                        guiObject.MouseLeave:Connect(function()
                            task.delay(0, function()
                                inputState.DraggingOver:set(nil)
                                dropScope:doCleanup()
                            end)
                        end)
                    )
                end)
            )
            dragOverInputScope:Observer(dragState):onChange(function()
                if peek(inputState.DraggingOver) and not peek(dragState) then
                    inputState.DraggingOver:set(nil)
                end
            end)
            dragOverInputScope:Observer(props.DragOverEnabled):onChange(function()
                if peek(props.DragOverEnabled) == false then
                    inputState.DraggingOver:set(nil)
                end
            end)
        end
    end
    scope:Observer(props.DragOverEnabled):onChange(setupDragInput)
    scope:Observer(props.GuiObject):onBind(setupDragInput)

    return inputState
end
