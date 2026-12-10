local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local Block = require(Package.Components.Base.Block)
local Components = {
    Block = require(Package.Components.Base.Block),
    KeybindLabel = require(Package.Components.Labels.KeybindLabel)
}

type Properties = Block.Properties & {
    Inputs: Fusion.UsedAs<{ string }>?
}
local DefaultProperties: Properties = {
    Size = UDim2.fromScale(1, 0),
    AutomaticSize = Enum.AutomaticSize.Y,
    FillDirection = Enum.FillDirection.Horizontal,
    HorizontalAlignment = Enum.HorizontalAlignment.Center,
    VerticalAlignment = Enum.VerticalAlignment.Center,
    Padding = UDim.new(0, 16)
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    local inputs = scope:Fallback(props.Inputs, {})
    local stableKeys = scope:StableKeys(inputs)

    return scope:Block(Utils.merge(props, {
        [Children] = {
            props[Children],

            scope:ForPairs(stableKeys, function(use, scope: typeof(scope), index: number)
                local input = scope:KeyOf(inputs, index)

                return index,
                    scope:KeybindLabel({
                        Input = input,
                        LayoutOrder = index,

                        [Children] = scope:New "UIScale" {
                            Scale = 1.6
                        }
                    })
            end)
        }
    }))
end
