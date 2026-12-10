local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope

local QueueDataProcessor = require(Package.Components.Processors.QueueData)
local Components = {
    PrimaryButton = require(Package.Components.Base.PrimaryButton)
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
        Buttons = {
            Map = scope:PrimaryButton({
                Size = UDim2.new(1, 0, 0, 48),
                Text = "Controls",
                TextSize = 22,
                Color = Colors.Green,
                LayoutOrder = 20,

                [OnEvent("Activated")] = function()
                    Actions.ToggleMenu("SandboxControls")
                end
            })
        }
    }
end
