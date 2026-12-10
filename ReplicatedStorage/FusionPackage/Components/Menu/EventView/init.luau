local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Shared = require(Package.Shared)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local peek = Fusion.peek
local innerScope = Fusion.innerScope

local Block = require(Package.Components.Base.Block)
local Components = {
    Block = require(Package.Components.Base.Block),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    MenuHeader = require(Package.Components.Base.Menu.Header),
    VirtualScroller = require(Package.Components.Base.VirtualScroller),
    EventProcessor = require(Package.Components.Processors.Event),
    EventPage = require(Package.Components.Menu.EventView.EventPage),
    EventButton = require(Package.Components.Menu.EventView.EventButton),
    EventNavigation = require(Package.Components.Menu.EventView.EventNavigation)
}

type Properties = Block.Properties & {
    Event: Fusion.UsedAs<string>?,
    Page: Fusion.UsedAs<string>?,

    OnInitialize: Fusion.UsedAs<() -> ()>?
}
local DefaultProperties: Properties = {
    Size = UDim2.fromScale(1, 1),
    AutomaticSize = Enum.AutomaticSize.None
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local selectedEvent = scope:Value(peek(props.Event) or peek(Shared.OrderedEvents)[1])
    local eventStates = scope:EventProcessor({
        EventId = selectedEvent
    })
    scope:Observer(props.Event):onChange(function()
        local event = peek(props.Event)
        if event then
            selectedEvent:set(event)
        end
    end)

    -- Styling
    local transitionIntro = scope:Intro(6)
    local deviceScale = scope:DeviceScale()

    scope:Observer(selectedEvent):onChange(function()
        transitionIntro:setPosition(0)
    end)

    local component = scope:Block(Utils.merge(props, {
        [Children] = {
            props[Children],

            scope:StyledBlock(Utils.merge(props, {
                Size = UDim2.fromScale(1, 1),
                AutomaticSize = Enum.AutomaticSize.None,
                FillDirection = Enum.FillDirection.Horizontal,

                Content = {
                    Left = scope:EventNavigation({
                        SelectedEvent = selectedEvent,
                        EventStates = eventStates
                    }),
                    scope:EventPage(Utils.merge(props, {
                        EventStates = eventStates
                    }))
                },
                Styling = {
                    scope:New "Frame" {
                        Size = UDim2.fromScale(1, 1),
                        BackgroundColor3 = Colors.Black,
                        BackgroundTransparency = transitionIntro,
                        ZIndex = 100
                    }
                },
                [Children] = {
                    scope:New "UIScale" {
                        Scale = deviceScale
                    },
                    scope:New "UIFlexItem" {
                        FlexMode = Enum.UIFlexMode.Fill
                    }
                }
            }))
        }
    }))

    local onInitialize = peek(props.OnInitialize)
    if onInitialize then
        table.insert(scope, task.spawn(onInitialize))
    end

    return component
end
