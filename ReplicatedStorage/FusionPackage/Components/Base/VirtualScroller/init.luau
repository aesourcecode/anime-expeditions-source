--!optimize 2

local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)

local Children = Fusion.Children
local OnChange = Fusion.OnChange
local peek = Fusion.peek
local Out = Fusion.Out
local innerScope = Fusion.innerScope

export type Properties = {
    Size: Fusion.UsedAs<UDim2>?,
    Position: Fusion.UsedAs<UDim2>?,
    AnchorPoint: Fusion.UsedAs<Vector2>?,
    BackgroundColor3: Fusion.UsedAs<Color3>?,
    ScrollBarImageColor3: Fusion.UsedAs<Color3>?,
    BackgroundTransparency: Fusion.UsedAs<number>?,
    Visible: Fusion.UsedAs<boolean>?,
    ZIndex: Fusion.UsedAs<number>?,
    ScrollBarThickness: Fusion.UsedAs<number>?,
    ScrollingEnabled: Fusion.UsedAs<boolean>?,
    ScrollingDirection: Fusion.UsedAs<Enum.ScrollingDirection>?,
    HorizontalScrollBarInset: Fusion.UsedAs<Enum.ScrollBarInset>?,
    VerticalScrollBarInset: Fusion.UsedAs<Enum.ScrollBarInset>?,
    CanvasPosition: Fusion.Value<Vector2>?,
    CanScroll: Fusion.Value<boolean>?,
    Interactable: Fusion.UsedAs<boolean>?,
    LayoutOrder: Fusion.UsedAs<number>?,
    ClipsDescendants: Fusion.UsedAs<boolean>?,

    ItemHeight: Fusion.UsedAs<number>,
    ItemCount: Fusion.UsedAs<number>,
    ItemPadding: Fusion.UsedAs<number>,
    UIScale: Fusion.UsedAs<number>,
    RenderPadding: Fusion.UsedAs<number>?,
    RenderItem: <T>(scope: Fusion.Scope<T>, index: number) -> Instance,

    FillFromEnd: Fusion.UsedAs<boolean>?,
    AutoScrollToEnd: boolean?
}

return function(scope: Fusion.Scope<typeof(Fusion)>, props: Properties)
    local scope = innerScope(scope, State)

    local itemCount = props.ItemCount
    local itemHeight = props.ItemHeight
    local itemPadding = props.ItemPadding
    local renderItem = props.RenderItem

    local scrollingDirection = props.ScrollingDirection or Enum.ScrollingDirection.Y
    local uiScale = props.UIScale or scope:DeviceScale()
    local fillFromEnd = props.FillFromEnd or false

    local renderCanvasPosition = scope:Value(Vector2.zero)
    local isDisabled = scope:Value(false)

    local windowSize = scope:Value(Vector2.zero)
    local scrollingFrameState = scope:Value()

    local uiPaddingInstance = scope:ChildOf(scrollingFrameState, "UIPadding")
    local paddingLeft = scope:PropertyOf(uiPaddingInstance, "PaddingLeft")
    local paddingRight = scope:PropertyOf(uiPaddingInstance, "PaddingRight")
    local paddingTop = scope:PropertyOf(uiPaddingInstance, "PaddingTop")
    local paddingBottom = scope:PropertyOf(uiPaddingInstance, "PaddingBottom")

    local minPadding = scope:Computed(function(use, scope: typeof(scope))
        local scrollingDirection = use(scrollingDirection)
        if scrollingDirection == Enum.ScrollingDirection.X then
            return use(paddingLeft) or UDim.new()
        end

        return use(paddingTop) or UDim.new()
    end)

    local maxPadding = scope:Computed(function(use, scope: typeof(scope))
        local scrollingDirection = use(scrollingDirection)
        if scrollingDirection == Enum.ScrollingDirection.X then
            return use(paddingRight) or UDim.new()
        end

        return use(paddingBottom) or UDim.new()
    end)

    local contentHeight = scope:Computed(function(use, scope: typeof(scope))
        local itemCount = use(itemCount) or 0
        if itemCount <= 0 then
            return 0
        end

        local itemHeight = use(itemHeight)
        local itemPadding = use(itemPadding)
        local minPad = use(minPadding)
        local maxPad = use(maxPadding)
        local minOffset = minPad.Offset
        local maxOffset = maxPad.Offset

        local itemStep = itemHeight + itemPadding
        return (itemHeight + (itemCount - 1) * itemStep) + minOffset + maxOffset
    end)

    local canvasSize = scope:Computed(function(use, scope: typeof(scope))
        local dir = use(scrollingDirection)
        local windowSize = use(windowSize)
        local contentHeight = use(contentHeight)
        local uiScale = use(uiScale)

        if dir == Enum.ScrollingDirection.X then
            local windowExtent = windowSize.X / uiScale
            local width = math.max(contentHeight, windowExtent)
            return UDim2.fromOffset(width, 0)
        end

        local windowExtent = windowSize.Y / uiScale
        local height = math.max(contentHeight, windowExtent)
        return UDim2.fromOffset(0, height)
    end)

    if props.CanvasPosition then
        local initialCanvasPosition = peek(props.CanvasPosition) or Vector2.zero

        renderCanvasPosition:set(initialCanvasPosition)
        isDisabled:set(true)

        task.defer(function()
            if props.CanvasPosition then
                props.CanvasPosition:set(initialCanvasPosition)
            end
            isDisabled:set(false)
        end)
        scope:Observer(props.CanvasPosition):onChange(function()
            local newCanvasPosition = peek(props.CanvasPosition)
            local scrollingDirection = peek(scrollingDirection)
            local contentHeight = peek(contentHeight)
            local windowSize = peek(windowSize)
            local uiScale = peek(uiScale)

            if scrollingDirection == Enum.ScrollingDirection.X then
                local windowExtent = windowSize.X / uiScale
                local max = math.max(contentHeight - windowExtent, 0)
                local x = math.clamp(newCanvasPosition.X, 0, max * uiScale)
                renderCanvasPosition:set(Vector2.new(x, 0))
            else
                local windowExtent = windowSize.Y / uiScale
                local max = math.max(contentHeight - windowExtent, 0)
                local y = math.clamp(newCanvasPosition.Y, 0, max * uiScale)
                renderCanvasPosition:set(Vector2.new(0, y))
            end
        end)
    end

    if props.CanScroll then
        local function updateCanScroll()
            local dir = peek(scrollingDirection)
            local windowSize = peek(windowSize) or Vector2.zero
            local canvasSizeValue = peek(canvasSize) or UDim2.new()
            local uiScale = peek(uiScale)

            if dir == Enum.ScrollingDirection.X then
                props.CanScroll:set(canvasSizeValue.X.Offset > windowSize.X / uiScale)
            else
                props.CanScroll:set(canvasSizeValue.Y.Offset > windowSize.Y / uiScale)
            end
        end
        scope:Observer(windowSize):onBind(updateCanScroll)
        scope:Observer(canvasSize):onChange(updateCanScroll)
    end

    local visibleItemIndices = scope:Computed(function(use, scope: typeof(scope))
        local canvasPosition = use(renderCanvasPosition)
        local windowSize = use(windowSize)
        local itemHeight = use(itemHeight)
        local itemPadding = use(itemPadding)
        local uiScale = use(uiScale)
        local scrollingDirection = use(scrollingDirection)
        local minPadding = use(minPadding)
        local contentHeight = use(contentHeight)
        local canvasSize = use(canvasSize)
        local fillFromEnd = use(fillFromEnd)
        local itemCount = use(itemCount) or 0
        local renderPadding = use(props.RenderPadding) or 0

        if itemCount <= 0 then
            return {}
        end

        local axisName = scrollingDirection and scrollingDirection.Name or "Y"
        local axisWindowSize = windowSize[axisName]
        if axisWindowSize <= 0 then
            return {}
        end

        local itemStep = itemHeight + itemPadding
        local axisCanvasPosition = canvasPosition[axisName] / uiScale
        local axisWindowExtent = axisWindowSize / uiScale

        local axisCanvasExtent = if scrollingDirection == Enum.ScrollingDirection.X
            then canvasSize.X.Offset
            else canvasSize.Y.Offset

        local extraSpace = math.max(0, axisCanvasExtent - contentHeight)
        local minOffset = minPadding.Offset

        if not fillFromEnd then
            local yPos = axisCanvasPosition - minOffset
            local yEnd = yPos + axisWindowExtent

            local minIndex = math.floor(yPos / itemStep)
            local maxIndex = math.ceil(yEnd / itemStep)

            local firstIndex = math.clamp(minIndex + 1 - renderPadding, 1, itemCount)
            local lastIndex = math.clamp(maxIndex + renderPadding, 1, itemCount)

            if lastIndex < firstIndex then
                return {}
            end

            local resultSize = lastIndex - firstIndex + 1
            local visibleIndices = table.create(resultSize)
            local insertIndex = 1

            for itemIndex = firstIndex, lastIndex do
                visibleIndices[insertIndex] = itemIndex
                insertIndex += 1
            end

            return visibleIndices
        else
            local yPos = axisCanvasPosition - minOffset - extraSpace
            local yEnd = yPos + axisWindowExtent

            local minJ = math.floor(yPos / itemStep)
            local maxJ = math.ceil(yEnd / itemStep)

            minJ = math.clamp(minJ - renderPadding, 0, itemCount - 1)
            maxJ = math.clamp(maxJ + renderPadding, 0, itemCount - 1)
            if maxJ < minJ then
                return {}
            end

            local count = itemCount
            local resultSize = maxJ - minJ + 1
            local visibleIndices = table.create(resultSize)
            local insertIndex = 1

            for j = maxJ, minJ, -1 do
                visibleIndices[insertIndex] = count - j
                insertIndex += 1
            end

            return visibleIndices
        end
    end)

    local scrollingFrame: ScrollingFrame
    scrollingFrame = scrollingFrameState:set(scope:New "ScrollingFrame" {
        Size = props.Size,
        Position = props.Position,
        AnchorPoint = props.AnchorPoint,
        BackgroundColor3 = props.BackgroundColor3,
        ScrollBarImageColor3 = props.ScrollBarImageColor3,
        ScrollBarImageTransparency = props.ScrollBarImageTransparency,
        BackgroundTransparency = props.BackgroundTransparency or 1,
        CanvasPosition = renderCanvasPosition,
        Visible = props.Visible,
        ZIndex = props.ZIndex,
        LayoutOrder = props.LayoutOrder,
        ScrollBarThickness = props.ScrollBarThickness,
        ScrollingEnabled = props.ScrollingEnabled,
        Interactable = props.Interactable,

        ScrollingDirection = props.ScrollingDirection,
        VerticalScrollBarInset = props.VerticalScrollBarInset,
        HorizontalScrollBarInset = props.HorizontalScrollBarInset,

        ClipsDescendants = if props.ClipsDescendants ~= nil then props.ClipsDescendants else true,

        [Out("AbsoluteWindowSize")] = windowSize,
        [Out("CanvasPosition")] = props.CanvasPosition,

        [OnChange("CanvasPosition")] = function()
            renderCanvasPosition:set(scrollingFrame.CanvasPosition)
        end,

        CanvasSize = canvasSize,

        [Children] = {
            scope:ForValues(visibleItemIndices, function(use, itemScope: typeof(scope), itemIndex: number)
                if use(isDisabled) then
                    return nil
                end

                local position = itemScope:Computed(function(use, scope: typeof(scope))
                    local itemHeight = use(itemHeight)
                    local itemPadding = use(itemPadding)
                    local scrollingDirection = use(scrollingDirection)
                    local contentHeight = use(contentHeight)
                    local canvasSize = use(canvasSize)
                    local itemCount = use(itemCount)
                    local fillFromEnd = use(fillFromEnd)
                    local itemStep = itemHeight + itemPadding

                    if scrollingDirection == Enum.ScrollingDirection.X then
                        local canvasWidth = canvasSize.X.Offset
                        local extraSpace = math.max(0, canvasWidth - contentHeight)

                        local layoutIndex = itemIndex
                        if fillFromEnd then
                            layoutIndex = itemCount - itemIndex + 1
                        end

                        local contentOffset = (layoutIndex - 1) * itemStep

                        -- only prepend extraSpace when filling from end
                        local baseOffset = if fillFromEnd then extraSpace else 0
                        local xOffset = baseOffset + contentOffset

                        return UDim2.new(0, xOffset, 0, 0)
                    end

                    local canvasHeight = canvasSize.Y.Offset
                    local extraSpace = math.max(0, canvasHeight - contentHeight)

                    local layoutIndex = itemIndex
                    if fillFromEnd then
                        layoutIndex = itemCount - itemIndex + 1
                    end

                    local contentOffset = (layoutIndex - 1) * itemStep

                    -- only prepend extraSpace when filling from end
                    local baseOffset = if fillFromEnd then extraSpace else 0
                    local yOffset = baseOffset + contentOffset

                    return UDim2.new(0, 0, 0, contentOffset)
                end)

                return itemScope:Hydrate(renderItem(itemScope, itemIndex)) {
                    Position = position
                }
            end),

            props[Children]
        }
    }) :: ScrollingFrame

    if peek(fillFromEnd) and not props.CanvasPosition then
        local initializationComplete = false

        local function initializeScrollFromEnd()
            if initializationComplete then
                return
            end

            local scrollingDirection = peek(scrollingDirection)
            local windowSize = peek(windowSize)
            local canvasSize = peek(canvasSize)

            if not windowSize or not canvasSize then
                return
            end

            local currentCanvasPosition = scrollingFrame.CanvasPosition

            if scrollingDirection == Enum.ScrollingDirection.X then
                local maxX = math.max(0, canvasSize.X.Offset - windowSize.X)
                currentCanvasPosition = Vector2.new(maxX, currentCanvasPosition.Y)
            else
                local maxY = math.max(0, canvasSize.Y.Offset - windowSize.Y)
                currentCanvasPosition = Vector2.new(currentCanvasPosition.X, maxY)
            end

            scrollingFrame.CanvasPosition = currentCanvasPosition
            renderCanvasPosition:set(currentCanvasPosition)

            initializationComplete = true
        end

        scope:Observer(windowSize):onBind(initializeScrollFromEnd)
        scope:Observer(canvasSize):onBind(initializeScrollFromEnd)
    end
    if props.AutoScrollToEnd then
        scope:Observer(canvasSize):onBind(function()
            local windowSize = peek(windowSize)
            local canvasSize = peek(canvasSize)
            local uiScale = peek(uiScale)
            local x = math.max(canvasSize.X.Offset * uiScale - windowSize.X, 0)
            local y = math.max(canvasSize.Y.Offset * uiScale - windowSize.Y, 0)
            renderCanvasPosition:set(Vector2.new(x, y))
        end)
    end

    return scrollingFrame
end
