local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

local ButtonBase = require(Package.Components.Base.Button)
local ThemedBlock = require(Package.Components.Base.StyledBlock.Themed)
local Components = {
    ButtonBase = require(Package.Components.Base.Button),
    ThemedBlock = require(Package.Components.Base.StyledBlock.Themed)
}

export type Properties = ThemedBlock.Properties & ButtonBase.Properties & {}
local DefaultProperties: Properties = {
    Size = UDim2.fromOffset(64, 64),
    DisableScaling = true
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    local button = scope:Value()
    local buttonStates = scope:ButtonStates(button)

    return button:set(scope:ButtonBase(Utils.merge(props, {
        Content = {
            Fill = scope:ThemedBlock({
                Size = scope:Lerp(UDim2.fromScale(0, 0), UDim2.fromScale(1, 1), buttonStates.UIScale),
                AutomaticSize = Enum.AutomaticSize.None,
                Position = UDim2.fromScale(0.5, 0.5),
                AnchorPoint = Vector2.new(0.5, 0.5),
                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                VerticalAlignment = Enum.VerticalAlignment.Center,
                Padding = props.Padding,
                Theme = props.Theme,
                Gradient = props.Gradient,
                ZIndex = -100,

                Content = props.Content,
                Styling = props.Styling,
                Overlay = props.Overlay
            })
        }
    })))
end
