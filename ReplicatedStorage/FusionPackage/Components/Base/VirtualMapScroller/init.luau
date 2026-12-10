--!optimize 2

local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local ReusableRows = require(script.ReusableRows)
local State = require(Package.State)

local Children = Fusion.Children
local OnChange = Fusion.OnChange
local peek = Fusion.peek
local Out = Fusion.Out
local innerScope = Fusion.innerScope

export type Layout = { { Type: string, Value: any, [string]: any } }
export type ItemDefinition = {
    ItemHeight: Fusion.UsedAs<number>,
    RenderItem: <T>(scope: Fusion.Scope<T>, index: number) -> Instance,
    -- Opt-in only. Own the returned view in the supplied scope, handle reactive index
    -- changes, and gate transient work on the inherited RenderContext.
    RenderReusable: (<T>(
        scope: Fusion.Scope<T>,
        index: Fusion.Value<number>,
        context: {
            Active: Fusion.UsedAs<boolean>,
            Generation: Fusion.Value<number>
        }
    ) -> GuiObject)?,
    -- Per definition/constructor. The active visible set is not part of this cap.
    MaxIdleViews: number?
}

type Properties = {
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

    ItemKeys: Fusion.UsedAs<{ any }>,
    ItemMap: Fusion.UsedAs<{ [any]: ItemDefinition }>,

    ItemPadding: Fusion.UsedAs<number>,
    UIScale: Fusion.UsedAs<number>,

    FillFromEnd: Fusion.UsedAs<boolean>?,
    -- Keep already-mounted rows within this logical-pixel margin. Does not prefetch rows.
    RetentionPadding: Fusion.UsedAs<number>?
}

return function(scope: Fusion.Scope<typeof(Fusion)>, props: Properties)
    local scope = innerScope(scope, Fusion, State)

    local itemKeys = props.ItemKeys
    local itemMap = props.ItemMap
    local itemPadding = props.ItemPadding or 0

    local scrollingDirection = props.ScrollingDirection or Enum.ScrollingDirection.Y
    local uiScale = props.UIScale or scope:DeviceScale()
    local fillFromEnd = props.FillFromEnd or false

    local renderCanvasPosition = scope:Value(Vector2.zero)
    local isDisabled = scope:Value(false)
    local reusableRows
    local function getReusableRows()
        if not reusableRows then
            reusableRows = ReusableRows.new(scope)
            scope:Observer(itemMap):onBind(function()
                reusableRows:reconcile(peek(itemMap))
            end)
            scope:Observer(isDisabled):onBind(function()
                reusableRows:setDisabled(peek(isDisabled))
            end)
        end
        -- A lazily created disabled observer can be newer than a row observer.
        -- Synchronize before checkout regardless of their notification order.
        reusableRows:setDisabled(peek(isDisabled))
        return reusableRows
    end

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

    local layoutInfo = scope:Computed(function(use, scope: typeof(scope))
        local itemKeys = use(itemKeys)
        local itemMap = use(itemMap)
        local itemPadding = use(itemPadding)
        local fillFromEnd = use(fillFromEnd)

        local itemCount = #itemKeys
        if itemCount <= 0 then
            return {
                ItemCount = 0,
                TotalLength = 0,
                OffsetsByIndex = {},
                PhysicalStarts = {},
                PhysicalEnds = {},
                PhysicalToItemIndex = {}
            }
        end

        local offsetsByIndex = table.create(itemCount)
        local physicalStarts = table.create(itemCount)
        local physicalEnds = table.create(itemCount)
        local physicalToItemIndex = table.create(itemCount)

        local cursor = 0

        for physicalIndex = 1, itemCount do
            local itemIndex = if fillFromEnd then (itemCount - physicalIndex + 1) else physicalIndex
            local key = itemKeys[itemIndex]
            local def = if key ~= nil then itemMap[key] else nil

            local itemHeight = 0
            if def ~= nil then
                itemHeight = use(def.ItemHeight) or 0
            end

            if typeof(itemHeight) == "function" then
                itemHeight = itemHeight(physicalIndex)
            end

            offsetsByIndex[itemIndex] = cursor
            physicalStarts[physicalIndex] = cursor
            physicalEnds[physicalIndex] = cursor + itemHeight
            physicalToItemIndex[physicalIndex] = itemIndex

            cursor += itemHeight
            if physicalIndex < itemCount then
                cursor += itemPadding
            end
        end

        return {
            ItemCount = itemCount,
            TotalLength = cursor,
            OffsetsByIndex = offsetsByIndex,
            PhysicalStarts = physicalStarts,
            PhysicalEnds = physicalEnds,
            PhysicalToItemIndex = physicalToItemIndex
        }
    end)

    local contentLength = scope:Computed(function(use, scope: typeof(scope))
        local layoutInfo = use(layoutInfo)
        local minPad = use(minPadding)
        local maxPad = use(maxPadding)
        local minOffset = minPad.Offset
        local maxOffset = maxPad.Offset
        local totalLength = layoutInfo.TotalLength or 0
        return totalLength + minOffset + maxOffset
    end)

    local canvasSize = scope:Computed(function(use, scope: typeof(scope))
        local scrollingDirection = use(scrollingDirection)
        local windowSize = use(windowSize)
        local minPadding = use(minPadding)
        local maxPadding = use(maxPadding)
        local contentLength = use(contentLength)
        local uiScale = use(uiScale)

        local minOffset = minPadding.Offset
        local maxOffset = maxPadding.Offset

        if scrollingDirection == Enum.ScrollingDirection.X then
            local logicalWindowWidth = (windowSize.X - minOffset - maxOffset) / uiScale
            local width = math.max(contentLength, logicalWindowWidth)
            return UDim2.fromOffset(width, 0)
        end

        local logicalWindowHeight = (windowSize.Y - minOffset - maxOffset) / uiScale
        local height = math.max(contentLength, logicalWindowHeight)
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
            local contentLength = peek(contentLength)
            local windowSize = peek(windowSize)
            local uiScale = peek(uiScale)

            if scrollingDirection == Enum.ScrollingDirection.X then
                local windowExtent = windowSize.X / uiScale
                local max = math.max(contentLength - windowExtent, 0)
                local x = math.clamp(newCanvasPosition.X, 0, max * uiScale)
                renderCanvasPosition:set(Vector2.new(x, 0))
            else
                local windowExtent = windowSize.Y / uiScale
                local max = math.max(contentLength - windowExtent, 0)
                local y = math.clamp(newCanvasPosition.Y, 0, max * uiScale)
                renderCanvasPosition:set(Vector2.new(0, y))
            end
        end)
    end

    if props.CanScroll then
        local function updateCanScroll()
            local scrollingDirection = peek(scrollingDirection)
            local windowSize = peek(windowSize) or Vector2.zero
            local canvasSizeValue = peek(canvasSize) or UDim2.new()
            local uiScale = peek(uiScale)

            if scrollingDirection == Enum.ScrollingDirection.X then
                props.CanScroll:set(canvasSizeValue.X.Offset > windowSize.X / uiScale)
            else
                props.CanScroll:set(canvasSizeValue.Y.Offset > windowSize.Y / uiScale)
            end
        end

        scope:Observer(windowSize):onBind(updateCanScroll)
        scope:Observer(canvasSize):onBind(updateCanScroll)
    end

    local function lowerBoundEnds(ends: { number }, value: number): number
        local lo = 1
        local hi = #ends
        local ans = hi + 1

        while lo <= hi do
            local mid = math.floor((lo + hi) / 2)
            if ends[mid] > value then
                ans = mid
                hi = mid - 1
            else
                lo = mid + 1
            end
        end

        return ans
    end

    local function lowerBoundStarts(starts: { number }, value: number): number
        local lo = 1
        local hi = #starts
        local ans = hi + 1

        while lo <= hi do
            local mid = math.floor((lo + hi) / 2)
            if starts[mid] >= value then
                ans = mid
                hi = mid - 1
            else
                lo = mid + 1
            end
        end

        return ans
    end

    local emptyIndices = table.freeze({})
    local cachedIndices = emptyIndices
    local cachedLayoutInfo = nil
    local cachedDirection = nil
    local cachedFirstIndex = 1
    local cachedLastIndex = 0

    local function clearVisibleIndices()
        cachedIndices = emptyIndices
        cachedLayoutInfo = nil
        cachedDirection = nil
        cachedFirstIndex = 1
        cachedLastIndex = 0
        return emptyIndices
    end

    local visibleItemIndices = scope:Computed(function(use, scope: typeof(scope))
        local canvasPosition = use(renderCanvasPosition)
        local windowSize = use(windowSize)
        local layoutInfo = use(layoutInfo)
        local itemCount = layoutInfo.ItemCount :: number
        local retentionPadding = math.max(use(props.RetentionPadding) or 0, 0)
        local uiScale = use(uiScale)
        local scrollingDirection = use(scrollingDirection)
        local minPadding = use(minPadding)
        local maxPadding = use(maxPadding)
        local contentLength = use(contentLength)
        local canvasSize = use(canvasSize)
        local fillFromEnd = use(fillFromEnd)

        if itemCount <= 0 then
            return clearVisibleIndices()
        end

        local axisName = scrollingDirection and scrollingDirection.Name or "Y"
        local axisWindowSize = windowSize[axisName]
        if axisWindowSize <= 0 then
            return clearVisibleIndices()
        end

        local axisCanvasPosition = canvasPosition[axisName] / uiScale
        local axisWindowExtent = axisWindowSize / uiScale

        local axisCanvasExtent = if scrollingDirection == Enum.ScrollingDirection.X
            then canvasSize.X.Offset
            else canvasSize.Y.Offset

        local minOffset = minPadding.Offset
        local yPos = axisCanvasPosition - minOffset
        local yEnd = yPos + axisWindowExtent
        local extraSpace = math.max(0, axisCanvasExtent - contentLength)

        if fillFromEnd then
            yPos -= extraSpace
            yEnd -= extraSpace
        end

        local physicalStarts = layoutInfo.PhysicalStarts :: { number }
        local physicalEnds = layoutInfo.PhysicalEnds :: { number }
        local physicalToItemIndex = layoutInfo.PhysicalToItemIndex :: { number }

        local firstPhysicalIndex = lowerBoundEnds(physicalEnds, yPos)
        local afterLastPhysicalIndex = lowerBoundStarts(physicalStarts, yEnd)
        local lastPhysicalIndex = afterLastPhysicalIndex - 1

        -- Retain only rows that were already mounted, and only while they remain close to
        -- the viewport. A layout/direction change starts a fresh range.
        if retentionPadding > 0 and cachedLayoutInfo == layoutInfo and cachedDirection == scrollingDirection then
            local retainedFirst = math.max(cachedFirstIndex, lowerBoundEnds(physicalEnds, yPos - retentionPadding))
            local retainedLast =
                math.min(cachedLastIndex, lowerBoundStarts(physicalStarts, yEnd + retentionPadding) - 1)
            if retainedFirst <= retainedLast then
                firstPhysicalIndex = math.min(firstPhysicalIndex, retainedFirst)
                lastPhysicalIndex = math.max(lastPhysicalIndex, retainedLast)
            end
        end

        if lastPhysicalIndex < firstPhysicalIndex then
            return clearVisibleIndices()
        end

        if
            cachedLayoutInfo == layoutInfo
            and cachedDirection == scrollingDirection
            and cachedFirstIndex == firstPhysicalIndex
            and cachedLastIndex == lastPhysicalIndex
        then
            return cachedIndices
        end

        local resultSize = lastPhysicalIndex - firstPhysicalIndex + 1
        local visibleIndices = table.create(resultSize)
        local insertIndex = 1

        for physicalIndex = firstPhysicalIndex, lastPhysicalIndex do
            visibleIndices[insertIndex] = physicalToItemIndex[physicalIndex]
            insertIndex += 1
        end

        cachedIndices = table.freeze(visibleIndices)
        cachedLayoutInfo = layoutInfo
        cachedDirection = scrollingDirection
        cachedFirstIndex = firstPhysicalIndex
        cachedLastIndex = lastPhysicalIndex
        return cachedIndices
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
        CanvasPosition = props.CanvasPosition,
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
        [Out("CanvasSize")] = props.CanvasSize,

        [OnChange("CanvasPosition")] = function()
            renderCanvasPosition:set(scrollingFrame.CanvasPosition)

            if props[OnChange("CanvasPosition")] then
                props[OnChange("CanvasPosition")]()
            end
        end,

        CanvasSize = canvasSize,

        [Children] = {
            scope:ForValues(visibleItemIndices, function(use, itemScope: typeof(scope), itemIndex: number)
                if use(isDisabled) then
                    return
                end

                local key = itemScope:KeyOf(itemKeys, itemIndex)
                local def = itemScope:KeyOf(itemMap, key)
                local cachedReusable
                local constructor = itemScope:Computed(function(use)
                    local definition = use(def)
                    if not definition then
                        return nil
                    end
                    local renderReusable = definition.RenderReusable
                    if not renderReusable then
                        return use(definition.RenderItem)
                    end
                    if
                        not cachedReusable
                        or cachedReusable.Definition ~= definition
                        or cachedReusable.Constructor ~= renderReusable
                    then
                        cachedReusable = table.freeze({ Definition = definition, Constructor = renderReusable })
                    end
                    return cachedReusable
                end)
                local itemOffset = itemScope:KeyOf(layoutInfo, "OffsetsByIndex", itemIndex)

                local position = itemScope:Computed(function(use, scope: typeof(scope))
                    local scrollingDirection = use(scrollingDirection)
                    local minPadding = use(minPadding)
                    local maxPadding = use(maxPadding)
                    local contentLength = use(contentLength)
                    local canvasSize = use(canvasSize)
                    local fillFromEnd = use(fillFromEnd)
                    local itemOffset = use(itemOffset) or 0

                    if scrollingDirection == Enum.ScrollingDirection.X then
                        local canvasWidth = canvasSize.X.Offset
                        local extraSpace = math.max(0, canvasWidth - contentLength)
                        local baseOffset = if fillFromEnd then extraSpace else 0
                        local xOffset = baseOffset + itemOffset
                        return UDim2.new(0, xOffset, 0, 0)
                    end

                    local canvasHeight = canvasSize.Y.Offset
                    local extraSpace = math.max(0, canvasHeight - contentLength)
                    local baseOffset = if fillFromEnd then extraSpace else 0
                    local yOffset = baseOffset + itemOffset
                    return UDim2.new(0, 0, 0, yOffset)
                end)
                return itemScope:Computed(function(use, scope: typeof(scope))
                    if use(isDisabled) then
                        return
                    end

                    local selectedConstructor = use(constructor)
                    if cachedReusable and selectedConstructor == cachedReusable then
                        local host, release = getReusableRows():checkout(
                            scope,
                            selectedConstructor.Definition,
                            selectedConstructor.Constructor,
                            itemIndex
                        )
                        local ok, err = pcall(function()
                            scope:Hydrate(host) {
                                Position = position
                            }
                        end)
                        -- Hydrate owns host destruction. Reverse cleanup must detach the
                        -- pooled child before that destruction can reach it, even if
                        -- applying a property throws after ownership is registered.
                        table.insert(scope, release)
                        if not ok then
                            error(err, 0)
                        end
                        return host
                    end

                    local constructor = selectedConstructor
                    if not constructor then
                        return
                    end

                    local inst = constructor(scope, itemIndex)
                    return scope:Hydrate(inst) {
                        Position = position
                    }
                end)
            end),

            props[Children]
        }
    }) :: ScrollingFrame
    -- Release all pooled children before any scroller ancestor is destroyed. The
    -- manager's earlier cleanup registration also covers construction errors.
    table.insert(scope, function()
        if reusableRows then
            reusableRows:destroy()
        end
    end)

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

    return scrollingFrame
end
