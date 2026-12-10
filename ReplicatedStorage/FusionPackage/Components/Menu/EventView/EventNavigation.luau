local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local Shared = require(Package.Shared)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local peek = Fusion.peek
local innerScope = Fusion.innerScope

local Block = require(Package.Components.Base.Block)
local EventProcessor = require(Package.Components.Processors.Event)
local VirtualMapScroller = require(Package.Components.Base.VirtualMapScroller)
local Components = {
    Block = require(Package.Components.Base.Block),
    Button = require(Package.Components.Base.Button),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    ThemedBlock = require(Package.Components.Base.StyledBlock.Themed),
    StyledScrollingFrame = require(Package.Components.Base.ScrollingFrame.StyledBase),
    VirtualMapScroller = require(Package.Components.Base.VirtualMapScroller),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    MenuHeader = require(Package.Components.Base.Menu.Header),
    VirtualScroller = require(Package.Components.Base.VirtualScroller),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    EventProcessor = require(Package.Components.Processors.Event),
    EventButton = require(Package.Components.Menu.EventView.EventButton),
    EventCalendarPrompt = require(Package.Components.Menu.EventCalendar.Prompt)
}

type Properties = Block.Properties & {
    SelectedEvent: Fusion.Value<string>,
    EventStates: EventProcessor.State
}
local DefaultProperties: Properties = {
    Size = UDim2.new(0, 0, 1, 0),
    AutomaticSize = Enum.AutomaticSize.X,
    BackgroundTransparency = 0.25,
    BackgroundColor3 = Colors.Black,
    Active = true,
    ZIndex = 10
}

type ScrollerProperties = Properties & { Layout: VirtualMapScroller.Layout }

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local selectedEvent = props.SelectedEvent
    local eventStates = props.EventStates
    local collapsedCategories = scope:Value({})

    -- Layout
    local categorizedEvents = scope:Computed(function(use)
        local orderedEvents = use(Shared.OrderedEvents)
        local allEventStates = use(Shared.AllEventStates)
        local output = {
            Starter = {},
            Featured = {},
            Active = {},
            Upcoming = {}
        }

        for _, eventId in orderedEvents do
            local eventStates = allEventStates[eventId]
            if not eventStates then
                continue
            end

            if eventId == "NewPlayerEvent" then
                table.insert(output.Starter, eventId)
                continue
            end

            local isActive = use(eventStates.IsActive)
            if isActive then
                local eventInfo = peek(eventStates.Info) or {}
                if eventInfo.Featured then
                    table.insert(output.Featured, eventId)
                else
                    table.insert(output.Active, eventId)
                end
            else
                table.insert(output.Upcoming, eventId)
            end
        end
        return output
    end)

    local layout = scope:Computed(function(use, scope: typeof(scope))
        local collapsedCategories = use(collapsedCategories)
        local categorizedEvents = use(categorizedEvents)
        local output = {}

        for _, category in { "Starter", "Featured", "Active", "Upcoming" } do
            local events = categorizedEvents[category] or {}
            if not next(events) then
                continue
            end

            table.insert(output, { Type = "Divider", Category = category, Amount = #events })
            if collapsedCategories[category] then
                continue
            end

            for _, eventId in events do
                table.insert(output, { Type = "EventButton", EventId = eventId })
            end
        end
        return output
    end)

    local ScrollerItems = {
        Divider = {
            ItemHeight = 36,
            RenderItem = function(scope: Fusion.Scope, index: Fusion.UsedAs<number>)
                local scope = innerScope(scope, Fusion, State, Components)
                local layoutItem = scope:KeyOf(layout, index)

                local category = scope:KeyOf(layoutItem, "Category")
                local amount = scope:KeyOf(layoutItem, "Amount")
                local isCollapsed = scope:KeyOf(collapsedCategories, category)

                return scope:ThemedBlock({
                    Size = UDim2.new(1, 0, 0, 36),
                    AutomaticSize = Enum.AutomaticSize.None,
                    FillDirection = Enum.FillDirection.Horizontal,
                    VerticalAlignment = Enum.VerticalAlignment.Center,
                    Theme = "FutureGray",
                    ZIndex = -10,

                    Content = {
                        scope:New "UIPadding" {
                            PaddingTop = UDim.new(0, 8),
                            PaddingBottom = UDim.new(0, 8),
                            PaddingLeft = UDim.new(0, 12),
                            PaddingRight = UDim.new(0, 12)
                        },
                        scope:StyledTextLabel({
                            Size = UDim2.fromScale(1, 1),
                            Text = scope:Output(string.format, "%s Events (%i)", category, amount),
                            TextSize = 22,
                            TextTransparency = 0.25,
                            TextXAlignment = Enum.TextXAlignment.Left,
                            FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),

                            [Children] = scope:New "UIFlexItem" {
                                FlexMode = Enum.UIFlexMode.Fill
                            }
                        }),
                        scope:Icon_26px({
                            Icon = Images.Icons_26px.DownArrow,
                            ImageTransparency = 0.25,
                            MirrorYAxis = isCollapsed,
                            LayoutOrder = 10
                        })
                    },
                    Styling = scope:Button({
                        [OnEvent("Activated")] = function()
                            local categories = peek(collapsedCategories)
                            local category = peek(category)
                            if categories[category] then
                                categories[category] = nil
                            else
                                categories[category] = true
                            end
                            collapsedCategories:set(categories)
                        end
                    })
                })
            end
        },
        EventButton = {
            ItemHeight = 108,
            RenderItem = function(scope: Fusion.Scope, index: Fusion.UsedAs<number>)
                local scope = innerScope(scope, Fusion, State, Components)
                local layoutItem = scope:KeyOf(layout, index)

                local eventId = scope:KeyOf(layoutItem, "EventId")
                local isSelected = scope:IsEqual(selectedEvent, eventId)

                return scope:EventButton({
                    EventId = eventId,
                    Selected = isSelected,

                    [OnEvent("Activated")] = function()
                        selectedEvent:set(peek(eventId))
                    end
                })
            end
        }
    }

    -- Styling

    -- Functions
    scope:BindAction("PromptEventCalendar", function()
        scope:EventCalendarPrompt({
            HideUI = true
        })
    end)

    return scope:Block(Utils.merge(props, {
        [Children] = {
            props[Children],

            scope:New "UIPadding" {
                PaddingTop = scope:InsetPadding("Top", UDim.new(0, 8), true),
                PaddingLeft = scope:InsetPadding("Left", UDim.new(0, 8), true)
            },
            Header = scope:New "Frame" {
                Size = UDim2.fromOffset(440, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                BackgroundTransparency = 1,

                [Children] = {
                    scope:New "UIPadding" {
                        PaddingTop = UDim.new(0, 16)
                    },
                    scope:New "UIFlexItem" {
                        ItemLineAlignment = Enum.ItemLineAlignment.Stretch
                    },
                    scope:MenuHeader({
                        Text = "Events",
                        Gradient = eventStates.ActiveGradient
                    })
                }
            },
            scope:New "Frame" {
                Size = UDim2.fromOffset(440, 0),
                BackgroundTransparency = 1,
                LayoutOrder = 10,

                [Children] = {
                    scope:New "UIFlexItem" {
                        FlexMode = Enum.UIFlexMode.Fill,
                        ItemLineAlignment = Enum.ItemLineAlignment.Stretch
                    },
                    scope:StyledScrollingFrame({
                        Size = UDim2.new(1, -6, 1, 0),
                        CanvasSize = scope:Value(),
                        ScrollBarImageColor3 = scope:KeyOf(eventStates.ActiveGradient, "Keypoints", 1, "Value"),
                        ScrollBarThickness = 8,
                        ScrollingFrameConstructor = Components.VirtualMapScroller,
                        PaddingTop = UDim.new(0, 8),
                        PaddingLeft = UDim.new(0, 12),
                        PaddingRight = UDim.new(0, 12),
                        PaddingBottom = UDim.new(0, 12),
                        ZIndex = -10,

                        ItemPadding = 12,
                        ItemKeys = scope:Computed(function(use, scope: typeof(scope))
                            local layout = use(layout)
                            local output = {}

                            for index, info in layout do
                                output[index] = info.Type
                            end
                            return output
                        end),
                        ItemMap = ScrollerItems,

                        [Children] = scope:New "UIFlexItem" {
                            FlexMode = Enum.UIFlexMode.Fill
                        }
                    })
                }
            },
            Padding = scope:New "Frame" {
                Size = UDim2.fromOffset(0, 12),
                BackgroundTransparency = 1,
                LayoutOrder = 15
            },
            Footer = scope:Block({
                Size = UDim2.fromOffset(440, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                FillDirection = Enum.FillDirection.Horizontal,
                Padding = UDim.new(0, 12),
                LayoutOrder = 20,

                [Children] = {
                    scope:New "UIFlexItem" {
                        ItemLineAlignment = Enum.ItemLineAlignment.Stretch
                    },
                    scope:New "UIPadding" {
                        PaddingLeft = UDim.new(0, 24),
                        PaddingRight = UDim.new(0, 24),
                        PaddingBottom = UDim.new(0, 24)
                    },
                    scope:PrimaryButton({
                        Size = UDim2.fromOffset(0, 64),
                        Color = Colors.Gray,
                        Text = "Back",
                        TextSize = 24,

                        [OnEvent("Activated")] = function()
                            Actions.ToggleMenu("Events")
                        end,
                        [Children] = scope:New "UIFlexItem" {
                            FlexMode = Enum.UIFlexMode.Custom,
                            GrowRatio = 5
                        }
                    }),
                    scope:PrimaryButton({
                        Size = UDim2.fromOffset(0, 64),
                        Color = Colors.Blue,
                        Text = "Calendar",
                        TextSize = 24,

                        [OnEvent("Activated")] = Actions.PromptEventCalendar,

                        [Children] = scope:New "UIFlexItem" {
                            FlexMode = Enum.UIFlexMode.Custom,
                            GrowRatio = 4
                        }
                    })
                }
            })
        }
    }))
end
