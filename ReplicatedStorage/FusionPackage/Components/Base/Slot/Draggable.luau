local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local Keys = require(Package.Keys)
local State = require(Package.State)
local Utils = require(Package.Utils)
local OnEvent = Fusion.OnEvent
local peek = Fusion.peek
local innerScope = Fusion.innerScope

local Slot = require(Package.Components.Base.Slot)
local SlotDragInput = require(Package.State.SlotDragInput)
local Components = {
    Slot = Slot
}

type Properties = Slot.Properties & {
    DragID: Fusion.UsedAs<string>?,
    FloatingDrag: boolean?,
    AcceptedDragIDs: { [string]: boolean }?,
    DropEnabled: Fusion.UsedAs<boolean>?,
    DropHint: Fusion.UsedAs<string>?,
    DragSource: string?,
    SwappingEnabled: Fusion.UsedAs<boolean>?,
    DraggingEnabled: Fusion.UsedAs<boolean>?,
    OnDragEndedOn: ((slotParameters: Slot.Properties) -> ())?
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local assetStates = props.AssetStates

    local slot = scope:Value()
    local hasContent = scope:Or(scope:IsValid(assetStates.Asset), scope:IsValid(assetStates.Data))
    local isEnabled = scope:And(
        scope:Fallback(props.DraggingEnabled, true),
        scope:Not(props.Disabled),
        scope:IsNotEqual(props.Interactable, false)
    )

    local function accepts(dragState)
        return dragState.ID == peek(props.DragID)
            or (props.AcceptedDragIDs ~= nil and props.AcceptedDragIDs[dragState.ID] == true)
    end

    local function snapshotData()
        local data = table.clone(props)
        data.ID = peek(assetStates.ID)
        data.SlotNumber = peek(props.SlotNumber)
        data.AssetStates = {}
        for key, value in assetStates do
            data.AssetStates[key] = peek(value)
        end
        return data
    end

    -- Share the original hotbar's movement-driven tilt with the floating card.
    local rotationSpring = scope:Spring(scope:Value(0), 25)
    local dragInput = if props.FloatingDrag
        then SlotDragInput(scope, {
            GuiObject = slot,
            ID = props.DragID,
            Identity = assetStates.ID,
            Data = snapshotData,
            PreviewRotation = rotationSpring,
            DragEnabled = scope:And(hasContent, isEnabled),
            DragOverEnabled = props.DropEnabled or isEnabled,
            Accepts = if props.OnDragEndedOn then accepts else nil
        })
        else scope:DragInput({
            GuiObject = slot,
            ID = props.DragID,
            Data = props,
            DragEnabled = scope:And(hasContent, isEnabled),
            DragOverEnabled = isEnabled
        })
    local isDragging = scope:IsEqual(dragInput.DraggingID, props.DragID)

    if props.OnDragEndedOn then
        table.insert(
            scope,
            dragInput.DragEndedOn:Connect(function(dragState)
                if not peek(isEnabled) then
                    return
                end
                if not accepts(dragState) then
                    return
                end
                if peek(props.DropEnabled) == false then
                    return
                end
                props.OnDragEndedOn(dragState.Data)
            end)
        )
    end

    -- Rotate on movement
    local lastDragOffset = peek(dragInput.DragOffset)
    scope:Observer(dragInput.DragOffset):onChange(function()
        local dragOffset = peek(dragInput.DragOffset) or Vector2.zero
        if props.FloatingDrag and not peek(dragInput.Dragging) then
            lastDragOffset = dragOffset
            rotationSpring:setPosition(0)
            rotationSpring:setVelocity(0)
            return
        end
        local x = dragOffset.X
        local lastX = lastDragOffset.X
        local offset = x - lastX

        rotationSpring:setPosition(math.clamp(peek(rotationSpring) + offset * 0.5, -60, 60))
        lastDragOffset = dragOffset
    end)

    return slot:set(scope:Slot(Utils.merge(props, {
        ContentRotation = if props.FloatingDrag then props.ContentRotation else rotationSpring,
        ContentVisible = if props.FloatingDrag
            then scope:And(scope:IsNotEqual(props.ContentVisible, false), scope:Not(dragInput.Dragging))
            else props.ContentVisible,
        DragOffset = if props.FloatingDrag then nil else dragInput.DragOffset,
        Outlined = scope:Or(props.Outlined, dragInput.Dragging, dragInput.DraggingOver),
        ZIndex = scope:Computed(function(use, scope: typeof(scope))
            local zIndex = use(props.ZIndex) or 0
            if use(dragInput.Dragging) then
                zIndex += 200
            end
            return zIndex
        end),

        [OnEvent("Activated")] = function()
            if dragInput.IsActivationSuppressed and dragInput.IsActivationSuppressed() then
                return
            end
            if peek(dragInput.DraggingState) then
                return
            end

            if props[OnEvent("Activated")] then
                props[OnEvent("Activated")]()
            end
        end,

        [Keys.Tooltip] = scope:Computed(function(use, scope: typeof(scope))
            if use(dragInput.DraggingOver) and props.DropHint then
                return use(props.DropHint)
            end
            if not use(dragInput.DraggingState) then
                return use(props[Keys.Tooltip])
            end
            if use(isEnabled) and use(props.SwappingEnabled) and use(isDragging) and not use(dragInput.Dragging) then
                return "Swap Slots"
            end
        end)
    })))
end
