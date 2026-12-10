local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local Keys = require(Package.Keys)
local Shared = require(Package.Shared)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local Out = Fusion.Out
local peek = Fusion.peek
local innerScope = Fusion.innerScope

local EventProcessor = require(Package.Components.Processors.Event)
local Components = {
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    Stroke = require(Package.Components.Base.Stroke),
    Sizeless = require(Package.Components.Base.Sizeless),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    DarkGrayBlock = require(Package.Components.Base.StyledBlock.DarkGray),
    GradientBlock = require(Package.Components.Base.StyledBlock.Gradient),
    VirtualScroller = require(Package.Components.Base.VirtualScroller),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    MenuHeader = require(Package.Components.Base.Menu.Header),
    ScreenFooter = require(Package.Components.Base.ScreenFooter),
    Checkered = require(Package.Components.Patterns.Checkered),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    ShineDecal = require(Package.Components.Decals.ShineDecal),
    EventProcessor = require(Package.Components.Processors.Event),
    EventLabel = require(Package.Components.Menu.EventCalendar.EventLabel)
}
type Properties = {
    Parent: Fusion.Child?,
    OnClose: (() -> ())?,
    [any]: any
}
local Parameters = {
    DayTime = 24 * 60 * 60,
    EventHeight = 160,
    EventPadding = 0
}

local function getTimeCanvasPosition(
    now: Fusion.UsedAs<number>,
    timeRange: Fusion.UsedAs<NumberRange>,
    dayWidth: Fusion.UsedAs<number>,
    deviceScale: Fusion.UsedAs<number>
)
    local deviceScale = peek(deviceScale)
    local timeRange = peek(timeRange)
    local dayWidth = peek(dayWidth)
    local now = peek(now)

    local range = timeRange.Max - timeRange.Min
    local timeElapsed = math.clamp(now - timeRange.Min, 0, range)
    local x = math.max((math.floor(timeElapsed / Parameters.DayTime) - 3) * dayWidth, 0) * deviceScale
    return Vector2.new(x, 0)
end

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- States
    local osTime = scope:ServerTime()
    local dayWidth = scope:Value(280)
    local currentUpdate = Dependencies.Information.Update
    local _updates = scope:KeyOf(Dependencies.UpdateSchedule, "Updates")
    local updateSchedule = scope:KeyOf(Dependencies.UpdateSchedule, "Updates", scope:ToString(currentUpdate))
    local updateStartTime = scope:KeyOf(updateSchedule, "StartTime")
    local updateEndTime = scope:KeyOf(updateSchedule, "EndTime")

    local lastEventTime = scope:Computed(function(use, scope: typeof(scope))
        local allEventStates = use(Shared.AllEventStates)
        local osTime = use(osTime) or os.time()
        local output = osTime

        for eventId, eventStates in allEventStates do
            if use(eventStates.HideFromMenu) then
                continue
            end

            local endTime = use(eventStates.EndTime)
            if endTime then
                output = math.max(output, endTime)
            end
        end
        return output
    end)
    local displayedTimeRange = scope:Computed(function(use, scope: typeof(scope))
        local updateStartTime = use(updateStartTime) or os.time()
        local updateEndTime = use(updateEndTime) or os.time()
        local lastEventTime = use(lastEventTime) or os.time()
        local osTime = use(osTime) or os.time()

        return NumberRange.new(
            math.floor(updateStartTime / Parameters.DayTime) * Parameters.DayTime,
            math.floor(math.max(updateEndTime, osTime, lastEventTime) / Parameters.DayTime) * Parameters.DayTime
        )
    end)
    local displayedDays = scope:Computed(function(use, scope: typeof(scope))
        local displayedTimeRange = use(displayedTimeRange)
        local min, max = displayedTimeRange.Min, displayedTimeRange.Max
        return math.max((max - min) / Parameters.DayTime, 7)
    end)
    local todayTime = scope:Computed(function(use, scope: typeof(scope))
        local osTime = use(osTime) or os.time()
        return osTime - (osTime % Parameters.DayTime)
    end)
    local firstDayTime = scope:KeyOf(displayedTimeRange, "Min")

    local eventDayInfo = scope:Computed(function(use, scope: typeof(scope))
        local displayedTimeRange = use(displayedTimeRange)
        local allEventStates = use(Shared.AllEventStates)
        local sortedEvents = use(Shared.OrderedEvents)
        local startDays, endDays, eventDict = {}, {}, {}

        for _, eventId in sortedEvents do
            local eventStates = allEventStates[eventId]
            local startTime = use(eventStates.StartTime)
            local endTime = use(eventStates.EndTime)
            local startDay, endDay

            if startTime then
                startDay =
                    math.max(math.floor(startTime / Parameters.DayTime) * Parameters.DayTime, displayedTimeRange.Min)
            else
                startDay = displayedTimeRange.Min
            end
            if endTime then
                if endTime < displayedTimeRange.Min then
                    continue
                end
                endDay = math.floor((endTime - 1) / Parameters.DayTime) * Parameters.DayTime
            else
                endDay = displayedTimeRange.Max - Parameters.DayTime
            end

            eventDict[eventId] = {
                StartDay = startDay,
                EndDay = endDay
            }

            if not startDays[startDay] then
                startDays[startDay] = {}
            end
            if not endDays[endDay] then
                endDays[endDay] = {}
            end
            table.insert(startDays[startDay], eventId)
            table.insert(endDays[endDay], eventId)
        end

        return {
            Start = startDays,
            End = endDays,
            Dict = eventDict
        }
    end)
    local eventRows = scope:Computed(function(use, scope: typeof(scope))
        local displayedTimeRange = use(displayedTimeRange)
        local sortedEvents = use(Shared.OrderedEvents)
        local eventDayInfo = use(eventDayInfo)
        local rows, output = {}, {}

        for _, eventId in sortedEvents do
            local eventDays = eventDayInfo.Dict[eventId]
            if not eventDays then
                continue
            end

            local freeRow

            for rowIndex = 1, #sortedEvents do
                local columns = rows[rowIndex]
                local isRowFree = true

                if columns then
                    for dayTime = eventDays.StartDay, eventDays.EndDay, Parameters.DayTime do
                        if columns[dayTime] then
                            isRowFree = false
                            break
                        end
                    end
                else
                    columns = {}
                    rows[rowIndex] = columns
                end

                if isRowFree then
                    freeRow = rowIndex
                    break
                end
            end

            local columns, dayCount = rows[freeRow], 0

            for dayTime = eventDays.StartDay, eventDays.EndDay, Parameters.DayTime do
                columns[dayTime] = eventId
                dayCount += 1
            end

            output[eventId] = {
                Row = freeRow,
                Days = dayCount
            }
        end
        return output
    end)

    -- Dragging
    local deviceScale = scope:DeviceScale()
    local _leftPadding = scope:InsetPadding("Left", UDim.new(), true)
    local _rightPadding = scope:InsetPadding("Right", UDim.new(), true)

    local absoluteSize = scope:Value(Vector2.zero)
    local absoluteContentSize = scope:Value(Vector2.zero)
    local canvasPosition = scope:Value(Vector2.zero)
    local scrollingFrame = scope:Value()

    local isLeftButtonVisible = scope:Computed(function(use)
        local canvasPosition = use(canvasPosition) or Vector2.zero
        return canvasPosition.X > 16
    end)

    -- After scrolling frame is created, auto scroll to current day
    scope:Observer(scrollingFrame):onBind(function()
        local scrollingFrame: ScrollingFrame? = peek(scrollingFrame)
        if scrollingFrame then
            scrollingFrame.CanvasPosition = getTimeCanvasPosition(osTime, displayedTimeRange, dayWidth, deviceScale)
        end
    end)

    -- Styling
    local intro = scope:Intro(12)
    local _inset = scope:GuiInset()
    local gradient = Colors.Gradients.Events

    -- Functions
    local function onClose()
        if props.OnClose then
            props.OnClose()
        else
            Actions.ToggleMenu("EventCalendar", false)
        end
    end

    return scope:Block({
        Size = UDim2.fromScale(1, 1),
        AutomaticSize = Enum.AutomaticSize.None,
        Parent = props.Parent,

        [Children] = scope:StyledBlock({
            Size = UDim2.fromScale(1, 1),
            AutomaticSize = Enum.AutomaticSize.None,

            Content = {
                Header = scope:StyledBlock({
                    Size = UDim2.fromScale(1, 0),
                    AutomaticSize = Enum.AutomaticSize.Y,
                    FillDirection = Enum.FillDirection.Horizontal,
                    VerticalAlignment = Enum.VerticalAlignment.Center,
                    Padding = UDim.new(0, 32),

                    Content = {
                        scope:New "UIPadding" {
                            PaddingBottom = UDim.new(0, 8),
                            PaddingTop = scope:InsetPadding("Top", scope:Lerp(UDim.new(), UDim.new(0, 8), intro), true),
                            PaddingLeft = scope:InsetPadding("Left", UDim.new(0, 24), true)
                        },
                        scope:MenuHeader({
                            Text = "Event Calendar",
                            Gradient = gradient
                        }),
                        scope:GradientBlock({
                            BackgroundTransparency = 0.75,
                            Gradient = gradient,

                            Content = {
                                scope:New "UIPadding" {
                                    PaddingLeft = UDim.new(0, 16),
                                    PaddingRight = UDim.new(0, 16),
                                    PaddingTop = UDim.new(0, 8),
                                    PaddingBottom = UDim.new(0, 8)
                                },
                                scope:StyledTextLabel({
                                    AutomaticSize = Enum.AutomaticSize.XY,
                                    Text = scope:Computed(function(use, scope: typeof(scope))
                                        local currentUpdate = use(currentUpdate)
                                        return `{Utils.transparency(
                                            Utils.weight(`Update {currentUpdate} Event Schedule`, "ExtraBold"),
                                            0
                                        )}\nViewing all current and upcoming events during this update!`
                                    end),
                                    TextSize = 20,
                                    TextTransparency = 0.25,
                                    TextXAlignment = Enum.TextXAlignment.Left,
                                    FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold)
                                })
                            }
                        })
                    },
                    Styling = scope:New "Frame" {
                        Size = UDim2.fromScale(1, 1),
                        BackgroundColor3 = Colors.Black
                    }
                }),
                Content = scope:StyledBlock({
                    Size = UDim2.fromScale(1, 1),
                    AutomaticSize = Enum.AutomaticSize.None,
                    LayoutOrder = 50,

                    Content = scrollingFrame:set(scope:New "ScrollingFrame" {
                        Size = UDim2.fromScale(1, 1),
                        CanvasSize = scope:Computed(function(use, scope: typeof(scope))
                            local absoluteContentSize = use(absoluteContentSize) or Vector2.zero
                            local deviceScale = use(deviceScale)
                            local displayedDays = use(displayedDays)
                            local dayWidth = use(dayWidth)
                            return UDim2.new(0, displayedDays * dayWidth, 0, absoluteContentSize.Y / deviceScale)
                        end),
                        CanvasPosition = canvasPosition,
                        ScrollingDirection = Enum.ScrollingDirection.XY,
                        ScrollBarImageColor3 = Colors.White,
                        VerticalScrollBarInset = Enum.ScrollBarInset.None,
                        HorizontalScrollBarInset = Enum.ScrollBarInset.None,
                        BackgroundTransparency = 1,
                        ZIndex = -5,

                        [Out("AbsoluteSize")] = absoluteSize,

                        [Fusion.OnChange("CanvasPosition")] = function(newPosition: Vector2)
                            canvasPosition:set(Vector2.new(newPosition.X, newPosition.Y))
                        end,

                        [Children] = {
                            scope:New "UIPadding" {
                                PaddingTop = scope:Lerp(UDim.new(0, 64), UDim.new(), intro),
                                PaddingBottom = UDim.new(0, 4),
                                PaddingLeft = scope:InsetPadding("Left", UDim.new(), true),
                                PaddingRight = scope:InsetPadding("Right", UDim.new(), true)
                            },
                            scope:New "UIListLayout" {
                                SortOrder = Enum.SortOrder.LayoutOrder,

                                [Out("AbsoluteContentSize")] = absoluteContentSize
                            },
                            Dates = scope:Block({
                                Size = UDim2.new(1, 0, 0, 48),
                                AutomaticSize = Enum.AutomaticSize.None,
                                BackgroundColor3 = Colors.DarkerGray:Lerp(Colors.Black, 0.5),
                                BackgroundTransparency = 0,
                                FillDirection = Enum.FillDirection.Horizontal,
                                LayoutOrder = -100,

                                [Children] = {
                                    scope:ForPairs(
                                        scope:Output(table.create, displayedDays, true),
                                        function(use, scope: typeof(scope), index: Fusion.UsedAs<number>)
                                            local dayTime = scope:Computed(function(use, scope: typeof(scope))
                                                local firstDayTime = use(firstDayTime)
                                                local index = use(index)

                                                return firstDayTime + (index - 1) * Parameters.DayTime
                                            end)
                                            local isToday = scope:IsEqual(dayTime, todayTime)
                                            local isPast = scope:IsGreaterThan(todayTime, dayTime)

                                            return index,
                                                scope:StyledBlock({
                                                    Size = scope:Computed(function(use, scope: typeof(scope))
                                                        local dayWidth = use(dayWidth)
                                                        return UDim2.new(0, dayWidth, 1, 0)
                                                    end),
                                                    AutomaticSize = Enum.AutomaticSize.None,
                                                    HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                                    VerticalAlignment = Enum.VerticalAlignment.Center,

                                                    Content = {
                                                        scope:StyledTextLabel({
                                                            Size = UDim2.fromScale(1, 0),
                                                            AutomaticSize = Enum.AutomaticSize.Y,
                                                            Text = scope:Switch(isToday)({
                                                                [false] = scope:Output(os.date, "%m/%d", dayTime),
                                                                [true] = "Today"
                                                            }),
                                                            TextSize = 22,
                                                            TextTransparency = scope:Computed(function(
                                                                use,
                                                                scope: typeof(scope)
                                                            )
                                                                if use(isPast) then
                                                                    return 0.5
                                                                end
                                                                if use(isToday) then
                                                                    return 0
                                                                end
                                                                return 0.25
                                                            end),
                                                            TextXAlignment = Enum.TextXAlignment.Center,
                                                            FontFace = scope:Switch(isToday)({
                                                                [false] = Font.fromName(
                                                                    "Montserrat",
                                                                    Enum.FontWeight.Bold
                                                                ),
                                                                [true] = Font.fromName(
                                                                    "Montserrat",
                                                                    Enum.FontWeight.ExtraBold
                                                                )
                                                            })
                                                        })
                                                    },
                                                    Styling = {
                                                        scope:Stroke({
                                                            Thickness = 2,
                                                            Inset = 2
                                                        }),
                                                        Today = scope:Computed(function(use, scope: typeof(scope))
                                                            if use(isToday) then
                                                                return {
                                                                    scope:ShineDecal({
                                                                        Size = UDim2.fromScale(1, 1),
                                                                        ImageColor3 = Colors.DarkGray,
                                                                        BackgroundColor3 = Colors.Black,
                                                                        BackgroundTransparency = 0
                                                                    }),
                                                                    scope:Stroke({
                                                                        Thickness = 2,
                                                                        Inset = 2,
                                                                        Color = Colors.Gray,

                                                                        [Children] = scope:New "UIGradient" {
                                                                            Transparency = NumberSequence.new({
                                                                                NumberSequenceKeypoint.new(0, 0),
                                                                                NumberSequenceKeypoint.new(0.5, 0.5),
                                                                                NumberSequenceKeypoint.new(1, 0)
                                                                            })
                                                                        }
                                                                    })
                                                                }
                                                            end
                                                        end)
                                                    }
                                                })
                                        end
                                    )
                                }
                            }),
                            Events = scope:New "Frame" {
                                AutomaticSize = Enum.AutomaticSize.XY,
                                BackgroundTransparency = 1,
                                LayoutOrder = 10,

                                [Children] = {
                                    scope:ForPairs(
                                        scope:Output(table.create, displayedDays, true),
                                        function(use, scope: Fusion.Scope, index: Fusion.UsedAs<number>)
                                            local dayTime = scope:Computed(function(use, scope: typeof(scope))
                                                local firstDayTime = use(firstDayTime)
                                                local index = use(index)
                                                return firstDayTime + (index - 1) * Parameters.DayTime
                                            end)
                                            local startingEvents = scope:KeyOf(eventDayInfo, "Start", dayTime)

                                            return index,
                                                scope:ForPairs(
                                                    scope:StableKeys(startingEvents),
                                                    function(use, scope: typeof(scope), eventIndex: number)
                                                        local eventId = scope:KeyOf(startingEvents, eventIndex)
                                                        local rowIndex = scope:KeyOf(eventRows, eventId, "Row")
                                                        local eventDays = scope:KeyOf(eventRows, eventId, "Days")
                                                        local eventStates = scope:KeyOf(Shared.AllEventStates, eventId)

                                                        return eventIndex,
                                                            scope:Computed(function(use, scope: typeof(scope))
                                                                local eventStates: EventProcessor.State =
                                                                    use(eventStates)

                                                                local startOffset = scope:Computed(function(
                                                                    use,
                                                                    scope: typeof(scope)
                                                                )
                                                                    local startTime = use(eventStates.StartTime) or 0
                                                                    local dayTime = use(dayTime)
                                                                    return math.clamp(
                                                                        (startTime - dayTime) / Parameters.DayTime,
                                                                        0,
                                                                        1
                                                                    )
                                                                end)
                                                                local endOffset = scope:Computed(function(
                                                                    use,
                                                                    scope: typeof(scope)
                                                                )
                                                                    local endTime = use(eventStates.EndTime) or 0
                                                                    local endDay = math.ceil(
                                                                        (endTime / Parameters.DayTime)
                                                                    ) * Parameters.DayTime
                                                                    return math.clamp(
                                                                        (endDay - endTime) / Parameters.DayTime,
                                                                        0,
                                                                        1
                                                                    )
                                                                end)

                                                                return scope:EventLabel({
                                                                    Size = scope:Computed(function(
                                                                        use,
                                                                        scope: typeof(scope)
                                                                    )
                                                                        local startOffset = use(startOffset)
                                                                        local endOffset = use(endOffset)
                                                                        local eventDays = use(eventDays)
                                                                        local dayWidth = use(dayWidth)
                                                                        local dayScale = eventDays
                                                                            - startOffset
                                                                            - endOffset
                                                                        return UDim2.fromOffset(
                                                                            dayWidth * dayScale,
                                                                            Parameters.EventHeight
                                                                        )
                                                                    end),
                                                                    Position = scope:Computed(function(
                                                                        use,
                                                                        scope: typeof(scope)
                                                                    )
                                                                        local index = use(index)
                                                                        local dayWidth = use(dayWidth)
                                                                        local rowIndex = use(rowIndex) or 1
                                                                        local startOffset = use(startOffset)
                                                                        local y = (rowIndex - 1)
                                                                            * (
                                                                                Parameters.EventHeight
                                                                                + Parameters.EventPadding
                                                                            )
                                                                        return UDim2.fromOffset(
                                                                            (index - 1 + startOffset) * dayWidth,
                                                                            y
                                                                        )
                                                                    end),
                                                                    EventStates = eventStates
                                                                })
                                                            end)
                                                    end
                                                )
                                        end
                                    )
                                }
                            }
                        }
                    }),
                    Styling = scope:Block({
                        Size = UDim2.fromScale(1, 1),
                        AutomaticSize = Enum.AutomaticSize.None,
                        Position = scope:Computed(function(use, scope: typeof(scope))
                            local canvasPosition = use(canvasPosition) or Vector2.zero
                            local deviceScale = use(deviceScale) or 1
                            return UDim2.fromOffset(-canvasPosition.X / deviceScale, 0)
                        end),
                        FillDirection = Enum.FillDirection.Horizontal,
                        ZIndex = -10,

                        [Children] = {
                            scope:New "UIPadding" {
                                PaddingLeft = scope:InsetPadding("Left", UDim.new(), true),
                                PaddingRight = scope:InsetPadding("Right", UDim.new(), true)
                            },
                            scope:ForPairs(
                                scope:Output(table.create, displayedDays, true),
                                function(use, scope: Fusion.Scope, index: Fusion.UsedAs<number>)
                                    local dayTime = scope:Computed(function(use, scope: typeof(scope))
                                        local firstDayTime = use(firstDayTime)
                                        local index = use(index)

                                        return firstDayTime + (index - 1) * Parameters.DayTime
                                    end)
                                    local isToday = scope:IsEqual(dayTime, todayTime)

                                    return index,
                                        scope:New "Frame" {
                                            Size = scope:Computed(function(use, scope: typeof(scope))
                                                local dayWidth = use(dayWidth)
                                                return UDim2.new(0, dayWidth, 1, 0)
                                            end),
                                            BackgroundColor3 = Colors.White,
                                            BackgroundTransparency = scope:Switch(isToday)({
                                                [false] = 1,
                                                [true] = 0.9
                                            }),
                                            LayoutOrder = index,

                                            [Children] = {
                                                Divider = scope:New "Frame" {
                                                    Size = UDim2.new(0, 2, 1, 0),
                                                    Position = UDim2.fromScale(1, 0),
                                                    AnchorPoint = Vector2.new(0.5, 0),
                                                    BackgroundColor3 = Colors.Black,
                                                    BackgroundTransparency = 0.5
                                                },
                                                DayProgress = scope:Computed(function(use, scope: typeof(scope))
                                                    if use(isToday) then
                                                        return scope:New "Frame" {
                                                            Size = UDim2.new(0, 2, 1, 0),
                                                            Position = scope:Computed(function(
                                                                use,
                                                                scope: typeof(scope)
                                                            )
                                                                local dayTime = use(dayTime) or 0
                                                                local osTime = use(osTime)
                                                                local progress = math.clamp(
                                                                    (osTime - dayTime) / Parameters.DayTime,
                                                                    0,
                                                                    1
                                                                )
                                                                return UDim2.fromScale(progress, 0)
                                                            end),
                                                            AnchorPoint = Vector2.new(0.5, 0),
                                                            BackgroundColor3 = Colors.White,
                                                            BackgroundTransparency = 0.5
                                                        }
                                                    end
                                                end)
                                            }
                                        }
                                end
                            )
                        }
                    }),
                    Overlay = {
                        Left = scope:Computed(function(use, scope: typeof(scope))
                            if use(isLeftButtonVisible) then
                                return scope:Block({
                                    Position = UDim2.fromScale(0, 0.5),
                                    AnchorPoint = Vector2.new(0, 0.5),

                                    [Children] = {
                                        scope:New "UIPadding" {
                                            PaddingLeft = scope:InsetPadding("Left", UDim.new(0, 48), true)
                                        },
                                        scope:PrimaryButton({
                                            Size = UDim2.fromOffset(64, 64),
                                            Gradient = gradient,
                                            Icon = Images.Icons_26px.RightArrow,
                                            IconMirrorXAxis = true,

                                            [Keys.Tooltip] = "Calendar Start",
                                            [Keys.TooltipPosition] = Vector2.new(1, 0.5),
                                            [OnEvent("Activated")] = function()
                                                local currentPosition = peek(canvasPosition) or Vector2.zero
                                                canvasPosition:set(Vector2.new(0, currentPosition.Y))
                                            end
                                        })
                                    }
                                })
                            end
                        end)
                    },
                    [Children] = {
                        scope:New "UIFlexItem" {
                            FlexMode = Enum.UIFlexMode.Fill
                        }
                    }
                }),
                Footer = scope:ScreenFooter({
                    Actions = {
                        Close = {
                            Size = UDim2.fromOffset(240, 64),
                            Text = "Close",
                            TextSize = 24,
                            Gradient = Colors.Gradients.Grey,
                            ContentType = "LeftContent",

                            [OnEvent("Activated")] = onClose
                        }
                    },
                    Content = {
                        scope:DarkGrayBlock({
                            FillDirection = Enum.FillDirection.Horizontal,
                            VerticalAlignment = Enum.VerticalAlignment.Center,
                            Padding = UDim.new(0, 6),

                            Content = {
                                scope:New "UIPadding" {
                                    PaddingLeft = UDim.new(0, 12),
                                    PaddingRight = UDim.new(0, 16),
                                    PaddingTop = UDim.new(0, 12),
                                    PaddingBottom = UDim.new(0, 12)
                                },
                                scope:Icon_26px({
                                    Size = UDim2.fromOffset(26, 26),
                                    Icon = Images.Icons_26px.Notification,
                                    ImageGradient = gradient
                                }),
                                scope:StyledTextLabel({
                                    AutomaticSize = Enum.AutomaticSize.XY,
                                    Text = "Scroll horizontally or vertically to see more!",
                                    TextSize = 22,
                                    TextXAlignment = Enum.TextXAlignment.Left,
                                    FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
                                    LayoutOrder = 10
                                })
                            }
                        })
                    },
                    [Children] = scope:New "UIFlexItem" {
                        ItemLineAlignment = Enum.ItemLineAlignment.Stretch
                    }
                })
            },
            Styling = {
                scope:New "Frame" {
                    Size = UDim2.fromScale(1, 1),
                    BackgroundColor3 = Colors.Black,
                    BackgroundTransparency = 0.2
                },
                scope:Checkered({
                    ImageColor3 = Colors.DarkerGray,
                    ImageTransparency = 0.5,
                    ZIndex = 10
                })
            },
            Overlay = {
                scope:New "Frame" {
                    Size = UDim2.fromScale(1, 1),
                    BackgroundTransparency = scope:Lerp(0, 1, intro),
                    BackgroundColor3 = Colors.Black
                }
            },
            [Children] = {
                scope:New "UIFlexItem" {
                    FlexMode = Enum.UIFlexMode.Fill,
                    ItemLineAlignment = Enum.ItemLineAlignment.Stretch
                },
                scope:New "UIScale" {
                    Scale = deviceScale
                }
            }
        })
    })
end
