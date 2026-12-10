local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

local ButtonBase = require(Package.Components.Base.Button)
local KeyLabel = require(script.Parent)
local Components = {
    KeyLabel = KeyLabel,
    ButtonBase = require(Package.Components.Base.Button),
    Sizeless = require(Package.Components.Base.Sizeless),
    HoverStroke = require(Package.Components.Base.Stroke.Hover)
}
local DefaultProperties: Properties = {
    Size = UDim2.fromOffset(64, 64),
    CornerRadius = UDim.new(0, 8)
}

type Properties = KeyLabel.Properties & ButtonBase.Properties

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    local button = scope:Value()
    local buttonStates = scope:ButtonStates(button)

    return scope:KeyLabel(Utils.merge(props, {
        Styling = {
            scope:HoverStroke({
                Hovering = buttonStates.Hovering,
                CornerRadius = props.CornerRadius
            }),
            button:set(scope:ButtonBase(Utils.merge(props, {
                Size = UDim2.fromScale(1, 1),
                AutomaticSize = Enum.AutomaticSize.None,
                Position = UDim2.new(),
                AnchorPoint = Vector2.zero,
                DisableScaling = true,
                ZIndex = 1000
            })))
        }
    }))
end
