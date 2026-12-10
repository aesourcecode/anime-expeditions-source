local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local EventProcessor = require(Package.Components.Processors.Event)
local Components = {
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    Stroke = require(Package.Components.Base.Stroke),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    VirtualScroller = require(Package.Components.Base.VirtualScroller),
    RewardScroller = require(Package.Components.Base.VirtualScroller.Rewards),
    StyledVirtualScroller = require(Package.Components.Base.VirtualScroller.StyledBase),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    ViewportModel = require(Package.Components.Base.ViewportGui.ViewportModel),
    MenuHeader = require(Package.Components.Base.Menu.Header),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    FlowLabel = require(Package.Components.Labels.FlowLabel),
    Shine = require(Package.Components.Effects.Shine),
    ElementIcon = require(Package.Components.Icons.Element),
    ItemProcessor = require(Package.Components.Processors.Asset.Item),
    ElementProcessor = require(Package.Components.Processors.Element),
    EventRewards = require(Package.Components.Menu.EventView.Shared.EventRewards)
}

type Properties = {
    EventStates: EventProcessor.State,
    [any]: any
}
local DefaultProperties = {
    CornerRadius = UDim.new(0, 8)
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local eventStates = props.EventStates

    local elementStates = scope:ElementProcessor({
        Element = scope:KeyOf(eventStates.Data, "Element")
    })
    local itemStates = scope:ItemProcessor({
        Asset = "EventCoin"
    })

    -- Styling
    local intro = scope:Intro(6)

    scope:Observer(eventStates.EventId):onChange(function()
        intro:setPosition(0)
    end)

    return {
        Info = scope:Block({
            Size = UDim2.fromScale(1, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            FillDirection = Enum.FillDirection.Horizontal,
            HorizontalAlignment = Enum.HorizontalAlignment.Center,
            Padding = UDim.new(0, 128),

            [Children] = {}
        })
    }
end
