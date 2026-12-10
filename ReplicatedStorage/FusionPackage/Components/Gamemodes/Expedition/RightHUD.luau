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
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    GamemodeProcessor = require(Package.Components.Gamemodes.Expedition.GamemodeProcessor),
    NodeMapMenuPrompt = require(Package.Components.Gamemodes.Expedition.NodeMapMenu)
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

    -- States
    local mapStates = props.MapStates
    local gamemodeStates = scope:GamemodeProcessor()
    local _isAtCheckpoint = scope:IsEqual(gamemodeStates.Status, "Checkpoint")

    -- Styling
    local _intro = scope:Intro(12)

    return {
        Buttons = {
            Map = scope:PrimaryButton({
                Size = UDim2.new(1, 0, 0, 48),
                Text = "Expedition Map",
                TextSize = 22,
                Color = Colors.Green,
                LayoutOrder = 20,

                [OnEvent("Activated")] = Actions.Expedition_PromptNodeMap
            })
        }
    }
end
