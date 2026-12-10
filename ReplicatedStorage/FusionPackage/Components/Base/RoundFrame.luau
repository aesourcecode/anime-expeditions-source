local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local Keys = require(Package.Keys)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local Components = {
    Sizeless = require(Package.Components.Base.Sizeless)
}

export type Properties = {
    Size: Fusion.UsedAs<UDim2>?,
    AutomaticSize: Fusion.UsedAs<Enum.AutomaticSize>?,
    Position: Fusion.UsedAs<UDim2>?,
    AnchorPoint: Fusion.UsedAs<Vector2>?,
    BackgroundTransparency: Fusion.UsedAs<number>?,
    BackgroundColor3: Fusion.UsedAs<Color3>?,
    Image: Fusion.UsedAs<string>?,
    ImageColor3: Fusion.UsedAs<Color3>?,
    ImageTransparency: Fusion.UsedAs<number>?,
    ScaleType: Fusion.UsedAs<Enum.ScaleType>?,
    TileSize: Fusion.UsedAs<UDim2>?,
    LayoutOrder: Fusion.UsedAs<number>?,
    ZIndex: Fusion.UsedAs<number>?,

    CornerRadius: Fusion.UsedAs<UDim>,
    CornerPosition: Fusion.UsedAs<Vector2>,
    DirectChildren: Fusion.Child?,
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, Components)

    return scope:New "Frame" {
        Size = props.Size or UDim2.fromScale(1, 1),
        AutomaticSize = props.AutomaticSize,
        Position = props.Position,
        AnchorPoint = props.AnchorPoint,
        Rotation = props.Rotation,
        BackgroundTransparency = 1,
        ClipsDescendants = props.ClipsDescendants,
        Visible = props.Visible,
        LayoutOrder = props.LayoutOrder,
        ZIndex = props.ZIndex,

        [Keys.Tooltip] = props[Keys.Tooltip],
        [Keys.TooltipPosition] = props[Keys.TooltipPosition],

        [Children] = {
            props.DirectChildren,

            scope:Sizeless({
                ZIndex = -100,

                [Children] = scope:New "Frame" {
                    Size = UDim2.fromScale(1, 1),
                    BackgroundTransparency = 1,
                    ClipsDescendants = true,

                    [Children] = scope:New "ImageLabel" {
                        Size = scope:Computed(function(use, scope: typeof(scope))
                            local cornerPosition = use(props.CornerPosition) or Vector2.zero
                            local cornerRadius = use(props.CornerRadius) or UDim.new()
                            local offset = cornerRadius.Offset
                            local x = math.abs(cornerPosition.X * 2 - 1)
                            local y = math.abs(cornerPosition.Y * 2 - 1)
                            return UDim2.new(1, x * offset, 1, y * offset)
                        end),
                        Position = scope:Computed(function(use, scope: typeof(scope))
                            local cornerPosition = use(props.CornerPosition) or Vector2.zero
                            local x = math.min(math.floor(cornerPosition.X + 0.5), 1)
                            local y = math.min(math.floor(cornerPosition.Y + 0.5), 1)
                            return UDim2.fromScale(x, y)
                        end),
                        AnchorPoint = scope:Computed(function(use, scope: typeof(scope))
                            local cornerPosition = use(props.CornerPosition) or Vector2.zero
                            local x = math.min(math.floor(cornerPosition.X + 0.5), 1)
                            local y = math.min(math.floor(cornerPosition.Y + 0.5), 1)
                            return Vector2.new(x, y)
                        end),
                        BackgroundTransparency = props.BackgroundTransparency or 0,
                        BackgroundColor3 = props.BackgroundColor3,
                        Image = props.Image,
                        ImageColor3 = props.ImageColor3,
                        ImageTransparency = props.ImageTransparency,
                        ScaleType = props.ScaleType or Enum.ScaleType.Crop,
                        TileSize = props.TileSize,

                        [Children] = {
                            props[Children],

                            scope:New "UICorner" {
                                CornerRadius = props.CornerRadius or UDim.new()
                            }
                        }
                    }
                }
            })
        }
    }
end
