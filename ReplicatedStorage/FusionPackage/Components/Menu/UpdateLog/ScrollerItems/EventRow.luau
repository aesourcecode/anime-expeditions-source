local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local UpdateLogProcessor = require(Package.Components.Processors.UpdateLog)
local VirtualMapScroller = require(Package.Components.Base.VirtualMapScroller)
local Components = {
    Slot = require(Package.Components.Base.Slot),
    Offset = require(Package.Components.Base.Offset),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    EventButton = require(Package.Components.Menu.EventView.EventButton)
}
type Properties = {
    Layout: VirtualMapScroller.Layout,
    LogStates: UpdateLogProcessor.State,
    [any]: any
}

return function(props: Properties)
    return {
        ItemHeight = 108,
        RenderItem = function(scope: Fusion.Scope, index: Fusion.UsedAs<number>)
            local scope = innerScope(scope, Fusion, State, Components)

            -- States
            local layoutItem = scope:KeyOf(props.Layout, index)
            local rowEvents = scope:KeyOf(layoutItem, "Events")

            return scope:Block({
                Size = UDim2.new(1, 0, 0, 108),
                AutomaticSize = Enum.AutomaticSize.None,
                FillDirection = Enum.FillDirection.Horizontal,
                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                Padding = UDim.new(0, 8),

                [Children] = {
                    scope:New "UIPadding" {
                        PaddingLeft = UDim.new(0, 32),
                        PaddingRight = UDim.new(0, 32)
                    },
                    scope:ForPairs(scope:StableKeys(rowEvents), function(use, scope: typeof(scope), index: number)
                        local eventId = scope:KeyOf(rowEvents, index)

                        return index,
                            scope:EventButton({
                                Size = UDim2.new(0.5, -4, 1, 0),
                                EventId = eventId,
                                LayoutOrder = index,

                                [OnEvent("Activated")] = function()
                                    Actions.ViewEvent(peek(eventId))
                                end
                            })
                    end)
                }
            })
        end
    }
end
