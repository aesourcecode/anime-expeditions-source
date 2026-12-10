local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local Components = {}

type Properties = {
    Layers: number,
    Transparency: Fusion.UsedAs<number>,
    Scale: Fusion.UsedAs<number>,
    [any]: any
}

local CORNER_RADIUS = UDim.new(1, 0)
local CENTER_POS = UDim2.fromScale(0.5, 0.5)
local CENTER_ANCHOR = Vector2.new(0.5, 0.5)

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    local osClock = scope:OsClock()

    return scope:New "Frame" {
        Position = props.Position or CENTER_POS,
        AnchorPoint = CENTER_ANCHOR,
        BackgroundTransparency = 1,
        ZIndex = props.ZIndex,

        [Children] = {
            scope:New "UIScale" {
                Scale = props.Scale
            },
            scope:ForPairs(table.create(props.Layers or 15, true), function(use, scope: typeof(scope), index: number)
                local initialSize = UDim2.fromOffset((index - 1) * 100, (index - 1) * 100)
                local finalSize = UDim2.fromOffset(index * 100, index * 100)

                return index,
                    scope:New "Frame" {
                        Size = scope:Computed(function(use, scope: typeof(scope))
                            local osClock = use(osClock)
                            return initialSize:Lerp(finalSize, osClock % 1)
                        end),
                        Position = CENTER_POS,
                        AnchorPoint = CENTER_ANCHOR,
                        BackgroundTransparency = 1,

                        [Children] = {
                            scope:New "UICorner" {
                                CornerRadius = CORNER_RADIUS
                            },
                            scope:New "UIStroke" {
                                Color = Colors.White,
                                Thickness = 4,
                                Transparency = props.Transparency
                            }
                        }
                    }
            end)
        }
    }
end
