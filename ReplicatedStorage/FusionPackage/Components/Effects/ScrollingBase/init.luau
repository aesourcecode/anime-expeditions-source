local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local Frame = require(Package.Components.Base.Frame)
local Components = {
    Frame = require(Package.Components.Base.Frame)
}

export type Properties = Frame.Properties & {
    Speed: Fusion.UsedAs<number>?,
    Offset: Fusion.UsedAs<UDim2>?,
    Scale: Fusion.UsedAs<number>?,
    Constructor: (scope: Fusion.Scope) -> GuiObject
}
local DefaultProperties: Properties = {
    BackgroundTransparency = 1,
    Offset = UDim2.fromScale(1, 0),
    Speed = 1,
    Scale = 1
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local osClock = scope:OsClock(false)
    local clockOffset = math.random()

    local position = scope:Computed(function(use, scope: typeof(scope))
        local _scrollingDirection = use(props.ScrollingDirection)
        local offset = use(props.Offset)
        local speed = use(props.Speed)
        local osClock = use(osClock)

        local alpha = osClock * speed % 1 + clockOffset
        local initialPosition: UDim2 = UDim2.new()
        return initialPosition:Lerp(offset, alpha)
    end)

    return scope:Frame(Utils.merge(props, {
        [Children] = {
            scope:New "UIScale" {
                Scale = props.Scale
            },

            scope:Frame({
                Size = UDim2.fromScale(1, 1),
                Position = position,
                BackgroundTransparency = 1,

                [Children] = {
                    props[Children]
                }
            })
        }
    }))
end
