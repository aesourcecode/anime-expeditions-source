local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local Keys = require(Package.Keys)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope

local TextBox = require(script.Parent)

local Components = {
    TextBox = TextBox,
    ButtonBase = require(Package.Components.Base.Button),
    Sizeless = require(Package.Components.Base.Sizeless),
    HoverStroke = require(Package.Components.Base.Stroke.Hover)
}

type Properties = TextBox.Properties

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    local button = scope:Value()
    local buttonStates = scope:ButtonStates(button)

    return scope:TextBox(Utils.merge(props, {
        [Children] = {
            props[Children],

            scope:Sizeless({
                [Children] = {
                    scope:HoverStroke({
                        Inset = 2,
                        Hovering = buttonStates.Hovering,
                        CornerRadius = UDim.new(0, 6)
                    }),
                    button:set(scope:ButtonBase({
                        Size = UDim2.fromScale(1, 1),
                        ZIndex = 1000,

                        [Keys.Tooltip] = props[Keys.Tooltip],
                        [Keys.TooltipPosition] = props[Keys.TooltipPosition],
                        [OnEvent("Activated")] = props[OnEvent("Activated")]
                    }))
                }
            })
        }
    }))
end
