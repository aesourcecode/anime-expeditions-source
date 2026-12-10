local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope

local PrimaryButton = require(Package.Components.Base.PrimaryButton)
local PromptTrialEntry = require(script.Parent.PromptTrialEntry)
local Components = { PrimaryButton = PrimaryButton }

export type Properties = PrimaryButton.Properties & {
    TrialUnit: Fusion.UsedAs<string>?,
    TrialName: Fusion.UsedAs<string>?,
    OnActivated: (() -> ())?
}
local DefaultProperties: Properties = {
    Size = UDim2.fromOffset(160, 40),
    Gradient = Colors.Gradients.Yellow,
    TextSize = 24
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    local function promptEnterTrial()
        if props.OnActivated then
            props.OnActivated()
            return
        end
        PromptTrialEntry(scope, props)
    end

    return scope:PrimaryButton(Utils.merge(props, {
        [OnEvent("Activated")] = promptEnterTrial
    }))
end
