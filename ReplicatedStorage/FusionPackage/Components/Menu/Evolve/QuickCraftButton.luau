local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local Keys = require(Package.Keys)
local State = require(Package.State)
local Utils = require(Package.Utils)
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope

local PrimaryButton = require(Package.Components.Base.PrimaryButton)
local RequirementProcessor = require(Package.Components.Processors.Requirements)
local Components = {
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    QuickCraftPrompt = require(Package.Components.Menu.Evolve.QuickCraftPrompt)
}

type Properties = PrimaryButton.Properties & {
    RequirementStates: RequirementProcessor.State?
}
local DefaultProperties: Properties = {
    Size = UDim2.new(1, 0, 0, 64),
    Text = "Quick Craft",
    TextSize = 24,
    Icon = Images.Icons_26px.Anvil,
    Gradient = Colors.Gradients.Blue,

    [Keys.TooltipPosition] = Vector2.new(0.5, 0)
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local requirementStates = props.RequirementStates

    -- Functions
    local function promptQuickCraft()
        scope:QuickCraftPrompt({
            RequirementStates = requirementStates
        })
    end

    return scope:PrimaryButton(Utils.merge(props, {
        Disabled = scope:Or(scope:IsInvalid(requirementStates.Requirements), requirementStates.HasSufficient),
        LayoutOrder = 20,

        [Keys.Tooltip] = scope:Switch(props.Text)({
            [""] = "Quick Craft"
        }),

        [OnEvent("Activated")] = promptQuickCraft
    }))
end
