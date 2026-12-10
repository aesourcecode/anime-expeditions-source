local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local innerScope = Fusion.innerScope

local QueueDataProcessor = require(Package.Components.Processors.QueueData)
local Components = {
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    AugmentPortalPrompt = require(Package.Components.Prompts.AugmentPortal),
    HordeTimer = require(Package.Components.Gamemodes.Summer2026Event.HordeTimer)
}

type Properties = {
    MapStates: QueueDataProcessor.State,
    [any]: any
}
local DefaultProperties: Properties = {
    Size = UDim2.fromScale(1, 0),
    AutomaticSize = Enum.AutomaticSize.None,
    HorizontalAlignment = Enum.HorizontalAlignment.Left,
    VerticalAlignment = Enum.VerticalAlignment.Center,
    Padding = UDim.new(0, 12)
}

return function(outerScope: Fusion.Scope, props: Properties)
    local scope = innerScope(outerScope, Fusion, State, Components)
    -- local props = Utils.merge(DefaultProperties, props)

    return {
        Top = {
            scope:HordeTimer({
                LayoutOrder = 10
            })
        }
    }
end
