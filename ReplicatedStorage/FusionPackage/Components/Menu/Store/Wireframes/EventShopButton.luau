local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local PrimaryButton = require(Package.Components.Base.PrimaryButton)
local State = require(Package.State)
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope

local Components = {
    PrimaryButton = PrimaryButton
}

export type Properties = {
    OnOpen: () -> (),
    LayoutOrder: number?
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    return scope:PrimaryButton({
        Name = "EventShop",
        Size = UDim2.fromOffset(184, 52),
        Text = "Event Shop",
        TextSize = 22,
        Gradient = Colors.Gradients.Purple,
        LayoutOrder = props.LayoutOrder,

        [OnEvent("Activated")] = props.OnOpen
    })
end
