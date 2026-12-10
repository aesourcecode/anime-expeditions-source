local RunService = game:GetService("RunService")

local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)

local Children, OnChange = Fusion.Children, Fusion.OnChange
local peek, Out, innerScope = Fusion.peek, Fusion.Out, Fusion.innerScope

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
    RecycleCacheCount: Fusion.UsedAs<number>?,
    Interactable: Fusion.UsedAs<boolean>?,

    -- scroller
    ItemHeight: Fusion.UsedAs<number>,
    ItemWidth: Fusion.UsedAs<number>,
    ItemCount: Fusion.UsedAs<number>,
    ItemPadding: Fusion.UsedAs<number>,
    UIScale: Fusion.UsedAs<number>,
    RenderItem: <T>(scope: Fusion.Scope<T>, index: Fusion.Value<number>) -> Instance,
    MaxItemsPerFrame: Fusion.UsedAs<number>?,
    BuildBudgetMs: Fusion.UsedAs<number>?,
    RenderAheadRows: Fusion.UsedAs<number>?,

    [any]: any
}

type RenderedItem = {
    scope: Fusion.Scope<any>,
    index: Fusion.Value<number>,
    isVisible: Fusion.Value<boolean>
}

return function(scope: Fusion.Scope<typeof(Fusion)>, props: Properties)
    local scope = innerScope(scope, State)

    if props.Visible == nil then
        props.Visible = true
    end

    local itemCount, itemHeight, itemWidth, renderItem =
        props.ItemCount, props.ItemHeight, props.ItemWidth, props.RenderItem
    local scrollingDirection, uiScale = props.ScrollingDirection, props.UIScale or scope:DeviceScale()
    local itemPadding = props.ItemPadding or 0
    local renderPosition = scope:Value(Vector2.zero)
    local renderAheadEnabled = scope:Value(true)

    local windowSize = scope:Value(Vector2.zero)
    local window = scope:Value()
    local uiPadding = scope:ChildOf(window, "UIPadding")
    local paddingLeft = scope:PropertyOf(uiPadding, "PaddingLeft")
    local paddingRight = scope:PropertyOf(uiPadding, "PaddingRight")
    local paddingTop = scope:PropertyOf(uiPadding, "PaddingTop")
    local paddingBottom = scope:PropertyOf(uiPadding, "PaddingBottom")

    local itemsPerRow = scope:Computed(function(use, scope: typeof(scope))
        local windowWidth = use(windowSize).X
        local uiScale = use(uiScale)
        local itemWidth = (use(itemWidth) + use(itemPadding)) * uiScale
        local paddingLeft = use(paddingLeft) or UDim.new()
        local paddingRight = use(paddingRight) or UDim.new()

        paddingLeft = (paddingLeft.Scale * windowWidth) + (paddingLeft.Offset * uiScale)
        paddingRight = (paddingRight.Scale * windowWidth) + (paddingRight.Offset * uiScale)

        return math.max(1, math.floor((windowWidth - paddingLeft - paddingRight) / itemWidth))
    end)

    local visibleRange = scope:Computed(function(use, scope: typeof(scope))
        if use(props.Visible) == false then
            return Vector2.new(1, 0)
        end
        local canvasPos, windowSize = use(renderPosition), use(windowSize)
        local itemHeight = use(itemHeight) + use(itemPadding)
        local itemCount = use(itemCount)
        local itemsPerRow = use(itemsPerRow)
        local paddingTop = use(paddingTop) or UDim.new()
        local uiScale = use(uiScale)

        -- Wait for real layout dimensions before creating cards.
        if windowSize.X <= 0 or windowSize.Y <= 0 or uiScale <= 0 then
            return Vector2.new(1, 0)
        end

        -- Calculate rows visible based on canvas position and padding
        local minRow = math.max(0, math.floor((canvasPos.Y / uiScale - paddingTop.Offset) / itemHeight))
        local maxRow = math.min(
            math.ceil((canvasPos.Y / uiScale + windowSize.Y / uiScale - paddingTop.Offset) / itemHeight) - 1,
            math.ceil(itemCount / itemsPerRow)
        )

        -- Generate items for visible rows
        local min = minRow * itemsPerRow + 1
        local max = math.min(maxRow * itemsPerRow + itemsPerRow, itemCount)
        return Vector2.new(min, max)
    end)
    -- A non-overlapping jump should fill its destination before preparing neighbors.
    -- Resume lookahead on the next nearby scroll movement.
    local previousPosition = peek(renderPosition)
    scope:Observer(renderPosition):onChange(function()
        local position = peek(renderPosition)
        local height = peek(windowSize).Y
        renderAheadEnabled:set(height > 0 and math.abs(position.Y - previousPosition.Y) < height)
        previousPosition = position
    end)

    -- Prepare a bounded number of neighboring rows before they enter the viewport.
    local itemRange = scope:Computed(function(use)
        local visible = use(visibleRange)
        if visible.X > visible.Y then
            return visible
        end

        local aheadRows = if use(renderAheadEnabled) then use(props.RenderAheadRows) or 0 else 0
        local extraItems = math.max(0, math.floor(aheadRows)) * use(itemsPerRow)
        return Vector2.new(math.max(1, visible.X - extraItems), math.min(use(itemCount), visible.Y + extraItems))
    end)
    local firstItemInWindow = scope:KeyOf(itemRange, "X")
    local lastItemInWindow = scope:KeyOf(itemRange, "Y")

    local cacheCount = scope:Computed(function(use, scope: typeof(scope))
        local itemCount = use(props.ItemCount) or 0
        local recycleCacheCount = use(props.RecycleCacheCount) or 0
        return math.min(recycleCacheCount, itemCount)
    end)
    local canvasSize = scope:Computed(function(use, scope: typeof(scope))
        local windowWidth = use(windowSize).X
        local itemCount = use(itemCount)
        local itemsPerRow = use(itemsPerRow)
        local totalRows = math.ceil(itemCount / itemsPerRow)
        local paddingTop = use(paddingTop) or UDim.new()
        local paddingBottom = use(paddingBottom) or UDim.new()
        local paddingLeft = use(paddingLeft) or UDim.new()
        local paddingRight = use(paddingRight) or UDim.new()

        paddingLeft = (paddingLeft.Scale * windowWidth) + paddingLeft.Offset
        paddingRight = (paddingRight.Scale * windowWidth) + paddingRight.Offset

        local totalHeight = totalRows * (use(itemHeight) + use(itemPadding)) + paddingTop.Offset + paddingBottom.Offset
        local totalWidth = itemsPerRow * (use(itemWidth) + use(itemPadding)) + paddingLeft + paddingRight

        return UDim2.fromOffset(totalWidth, totalHeight)
    end)
    local centerPadding = scope:Computed(function(use, scope: typeof(scope))
        local canvasSize = use(canvasSize)
        local uiScale = use(uiScale)
        local windowWidth = use(windowSize).X / uiScale
        return (windowWidth - canvasSize.X.Offset) / 2
    end)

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

    local function constrainRenderPosition(position: Vector2)
        local canvas = peek(canvasSize) or UDim2.new()
        local size = peek(windowSize)
        local scale = math.max(peek(uiScale) or 1, 0.001)
        local direction = peek(scrollingDirection) or Enum.ScrollingDirection.Y
        if direction == Enum.ScrollingDirection.X then
            local maximum = math.max(0, canvas.X.Offset * scale - size.X)
            return Vector2.new(math.clamp(position.X, 0, maximum), position.Y)
        end
        local maximum = math.max(0, canvas.Y.Offset * scale - size.Y)
        return Vector2.new(position.X, math.clamp(position.Y, 0, maximum))
    end
    scope:Observer(canvasSize):onChange(function()
        local currentRenderPosition = peek(renderPosition)
        renderPosition:set(constrainRenderPosition(currentRenderPosition))
    end)

    local function makeRenderedItem(scope: Fusion.Scope, initialIndex: number): RenderedItem
        local index = scope:Value(initialIndex)
        local isVisible = scope:Value(true)

        local _now = os.clock()
        scope:Hydrate(props.RenderItem(scope, index)) {
            Position = scope:Computed(function(use, scope: typeof(scope))
                local index = use(index)
                local itemsPerRow = use(itemsPerRow)
                local centerPadding = use(centerPadding)
                local row = math.floor((index - 1) / itemsPerRow)
                local col = (index - 1) % itemsPerRow

                local x = col * (use(itemWidth) + use(itemPadding))
                local y = row * (use(itemHeight) + use(itemPadding))

                return UDim2.fromOffset(centerPadding + x, y)
            end),
            Visible = isVisible,
            Parent = window
        }
        -- warn("GridItem", os.clock() - now)

        return {
            scope = scope,
            index = index,
            isVisible = isVisible
        }
    end

    -- Recycling
    local prevFirstItemInWindow: number? = nil
    local prevLastItemInWindow: number? = nil
    local prevCacheCount: number? = nil
    local prevVisibleRange: Vector2? = nil
    local renderedItemMap: { [number]: RenderedItem } = {}
    local recycleStack: { RenderedItem } = {}
    local recycleCount: number = 0

    local function recycleItem(index: number, renderedItem: RenderedItem)
        renderedItem.isVisible:set(false)
        renderedItemMap[index] = nil

        recycleCount += 1
        recycleStack[recycleCount] = renderedItem
    end

    local function useRecycledItem(index: number): RenderedItem
        local renderedItem = recycleStack[recycleCount]
        recycleStack[recycleCount] = nil
        recycleCount -= 1

        renderedItem.index:set(index)
        renderedItem.isVisible:set(true)

        return renderedItem
    end

    local function createOrReuseItem(index: number): RenderedItem
        if recycleCount > 0 then
            return useRecycledItem(index)
        end

        return makeRenderedItem(scope:innerScope(), index)
    end

    -- Reconciliation records work; only this grid's single Heartbeat worker
    -- constructs/rebinds cards. Layout callbacks cannot reset its frame budget. The time
    -- budget is soft: one indivisible card can exceed it.
    local pendingIndexes: { number } = {}
    local pendingCursor = 1
    local pendingConnection: RBXScriptConnection? = nil
    local destroyed = false
    local needsReconcile = true
    local reconcile: () -> ()

    local function stopWorker()
        if pendingConnection then
            pendingConnection:Disconnect()
            pendingConnection = nil
        end
    end

    local function trimCache()
        -- Keep outgoing cards available for pending replacements, then shrink to the idle
        -- cache limit as the visible range finishes filling.
        local needed = math.max(0, #pendingIndexes - pendingCursor + 1)
        local maximum = math.max(needed, peek(cacheCount) or 0, 0)
        while recycleCount > maximum do
            local item = recycleStack[recycleCount]
            recycleStack[recycleCount] = nil
            recycleCount -= 1
            item.scope:doCleanup()
        end
    end

    local function fillMissingItems()
        if destroyed then
            return
        end
        if needsReconcile then
            needsReconcile = false
            reconcile()
        end
        local maximum = math.max(1, math.floor(peek(props.MaxItemsPerFrame) or 2))
        local budget = math.max(0, peek(props.BuildBudgetMs) or 2) / 1000
        local started = os.clock()
        local completed = 0

        while pendingCursor <= #pendingIndexes do
            if needsReconcile then
                break
            end
            local index = pendingIndexes[pendingCursor]
            pendingCursor += 1
            local first = peek(firstItemInWindow)
            local last = peek(lastItemInWindow)
            if first and last and index >= first and index <= last and renderedItemMap[index] == nil then
                debug.profilebegin("VirtualGrid.BuildCard")
                local item = createOrReuseItem(index)
                debug.profileend()
                if destroyed then
                    item.scope:doCleanup()
                    return
                end

                -- Construction may trigger another layout reconciliation.
                first = peek(firstItemInWindow)
                last = peek(lastItemInWindow)
                if first and last and index >= first and index <= last then
                    renderedItemMap[index] = item
                else
                    recycleItem(index, item)
                    trimCache()
                end
                completed += 1
                if completed >= maximum or os.clock() - started >= budget then
                    break
                end
            end
        end

        if not needsReconcile and pendingCursor > #pendingIndexes then
            table.clear(pendingIndexes)
            pendingCursor = 1
            stopWorker()
        end
        if not needsReconcile then
            trimCache()
        end
    end

    reconcile = function()
        if destroyed then
            return
        end
        local first = peek(firstItemInWindow) or 1
        local last = peek(lastItemInWindow) or 0
        local maximum = peek(cacheCount) or 0
        local visible = peek(visibleRange)
        if
            first == prevFirstItemInWindow
            and last == prevLastItemInWindow
            and maximum == prevCacheCount
            and visible == prevVisibleRange
        then
            return
        end
        prevFirstItemInWindow = first
        prevLastItemInWindow = last
        prevCacheCount = maximum
        prevVisibleRange = visible

        -- Walk only mounted cards, including when jumping thousands of rows.
        for index, item in renderedItemMap do
            if index < first or index > last then
                recycleItem(index, item)
            end
        end

        -- Replace stale requests with the current visible range.
        table.clear(pendingIndexes)
        pendingCursor = 1
        local function enqueue(firstIndex: number, lastIndex: number)
            for index = firstIndex, lastIndex do
                if renderedItemMap[index] == nil then
                    table.insert(pendingIndexes, index)
                end
            end
        end

        -- Visible cards always take priority over speculative work.
        enqueue(visible.X, visible.Y)
        enqueue(visible.Y + 1, last)
        enqueue(first, visible.X - 1)
        trimCache()
    end

    local function requestReconcile()
        if destroyed then
            return
        end
        needsReconcile = true
        if not pendingConnection then
            pendingConnection = RunService.Heartbeat:Connect(fillMissingItems)
        end
    end

    requestReconcile()
    scope:Observer(firstItemInWindow):onChange(requestReconcile)
    scope:Observer(lastItemInWindow):onChange(requestReconcile)
    scope:Observer(cacheCount):onChange(requestReconcile)
    scope:Observer(visibleRange):onChange(requestReconcile)

    table.insert(scope, function()
        destroyed = true
        stopWorker()
        table.clear(pendingIndexes)
        for _, item in renderedItemMap do
            item.scope:doCleanup()
        end
        for _, item in recycleStack do
            item.scope:doCleanup()
        end
        table.clear(renderedItemMap)
        table.clear(recycleStack)
    end)

    if props.CanvasPosition then
        local initialCanvasPosition = peek(props.CanvasPosition)

        local deferredThread
        deferredThread = task.delay(0, function()
            props.CanvasPosition:set(initialCanvasPosition)
            deferredThread = nil
        end)
    end

    local scrollingFrame: ScrollingFrame
    scrollingFrame = window:set(scope:New "ScrollingFrame" {
        Size = props.Size,
        Position = props.Position,
        AnchorPoint = props.AnchorPoint,
        BackgroundColor3 = props.BackgroundColor3,
        ScrollBarImageColor3 = props.ScrollBarImageColor3,
        ScrollBarImageTransparency = props.ScrollBarImageTransparency,
        BackgroundTransparency = props.BackgroundTransparency or 1,
        Visible = props.Visible,
        ZIndex = props.ZIndex,
        CanvasPosition = props.CanvasPosition,
        ScrollBarThickness = props.ScrollBarThickness,
        ScrollingEnabled = props.ScrollingEnabled,
        ScrollingDirection = Enum.ScrollingDirection.Y,
        ClipsDescendants = if props.ClipsDescendants ~= nil then props.ClipsDescendants else true,
        Parent = props.Parent,
        LayoutOrder = props.LayoutOrder,
        Interactable = props.Interactable,

        CanvasSize = canvasSize,

        [Out("AbsoluteWindowSize")] = windowSize,
        [Out("CanvasPosition")] = props.CanvasPosition,

        [OnChange("CanvasPosition")] = function()
            renderPosition:set(constrainRenderPosition(scrollingFrame.CanvasPosition))
        end,

        [Children] = {
            props[Children]
        }
    })

    return scrollingFrame
end
