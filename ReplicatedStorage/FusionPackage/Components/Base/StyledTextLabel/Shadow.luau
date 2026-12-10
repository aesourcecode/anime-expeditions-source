local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local StyledTextLabel = require(Package.Components.Base.StyledTextLabel)
local Components = {
    Sizeless = require(Package.Components.Base.Sizeless),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel)
}

type Properties = StyledTextLabel.Properties & {
    ShadowOffset: Fusion.UsedAs<Vector2>?
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    return scope:StyledTextLabel(Utils.merge(props, {
        TextTransparency = 1,

        [Children] = {
            props[Children],

            scope:Sizeless({
                [Children] = {
                    scope:StyledTextLabel(Utils.merge(props, {
                        Size = UDim2.fromScale(1, 1),
                        AutomaticSize = Enum.AutomaticSize.None,
                        Position = scope:Computed(function(use, scope: typeof(scope))
                            local shadowOffset = use(props.ShadowOffset) or Vector2.new(0, 2)
                            return UDim2.fromOffset(-shadowOffset.X, -shadowOffset.Y)
                        end),
                        AnchorPoint = Vector2.zero
                    }))
                }
            })
        }
    }))
end
