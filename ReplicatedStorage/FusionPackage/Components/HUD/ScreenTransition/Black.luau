local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local innerScope = Fusion.innerScope

local Components = {
    Frame = require(Package.Components.Base.Frame)
}

type Properties = {
    Enabled: Fusion.UsedAs<boolean>?,
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- States
    local isEnabled = props.Enabled or scope:Value(true)

    -- Styling
    local introSpeed = scope:Switch(isEnabled)({
        Default = 16,
        [false] = 40
    })
    local intro = scope:Intro(introSpeed, 1, nil, isEnabled)
    local transparency = scope:Lerp(1, 0, intro)

    return scope:Frame({
        Size = UDim2.fromScale(1, 1),
        BackgroundColor3 = Colors.Black,
        BackgroundTransparency = transparency,
        Active = scope:IsLessThan(transparency, 0.99)
    })
end
