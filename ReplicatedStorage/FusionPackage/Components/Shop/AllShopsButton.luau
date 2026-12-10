local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local PrimaryButton = require(Package.Components.Base.PrimaryButton)
local State = require(Package.State)
local Utils = require(Package.Utils)
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope

local Components = {
    PrimaryButton = PrimaryButton
}

export type Properties = PrimaryButton.Properties & {
    OnOpen: (() -> ())?
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    local function open()
        if props.OnOpen then
            props.OnOpen()
        else
            Actions.ToggleMenu("Shops", true)
        end
    end

    return scope:PrimaryButton(Utils.merge(props, {
        Name = "AllShops",
        Text = "All Shops",
        TextSize = props.TextSize or 22,
        Gradient = props.Gradient or Colors.Gradients.Grey,

        [OnEvent("Activated")] = open
    }))
end
