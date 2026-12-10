local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope

local AssetBuffsProcessor = require(Package.Components.Processors.AssetBuffs)
local MapProcessor = require(Package.Components.Processors.Map)
local PrimaryButton = require(Package.Components.Base.PrimaryButton)
local Components = {
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    AssetBuffsProcessor = require(Package.Components.Processors.AssetBuffs),
    AssetBuffsPrompt = require(Package.Components.Prompts.AssetBuffs)
}

type Properties = PrimaryButton.Properties & {
    MapStates: MapProcessor.State,
    AssetBuffStates: AssetBuffsProcessor.State?,
    StackOrder: number?
}
local DefaultProperties: Properties = {
    Size = UDim2.fromOffset(0, 72),
    Text = "Stage Buffs",
    TextSize = 24,
    Gradient = Colors.Gradients.Grey,
    StackOrder = 1
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local mapStates: MapProcessor.State = props.MapStates
    local assetBuffStates: AssetBuffsProcessor.State = props.AssetBuffStates or scope:AssetBuffsProcessor(mapStates)

    return scope:PrimaryButton(Utils.merge(props, {
        [OnEvent("Activated")] = function()
            scope:AssetBuffsPrompt({
                AssetBuffStates = assetBuffStates,
                StackOrder = props.StackOrder + 5
            })
        end
    }))
end
