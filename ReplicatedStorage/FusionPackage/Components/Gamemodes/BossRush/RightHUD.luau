local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

local QueueDataProcessor = require(Package.Components.Processors.QueueData)
local Components = {
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    AugmentPortalPrompt = require(Package.Components.Prompts.AugmentPortal),
    BossRushPortalIndicator = require(Package.Components.Gamemodes.BossRush.BossRushPortalIndicator)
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

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    return {
        Top = {
            scope:BossRushPortalIndicator({
                LayoutOrder = 10
            })
        }
    }
end
