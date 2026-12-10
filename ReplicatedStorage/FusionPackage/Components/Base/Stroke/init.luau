local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local UICorner = require(Package.Components.Base.UICorner)
local Components = {
    UICorner = require(Package.Components.Base.UICorner)
}

export type Properties = {
    BottomLeftRadius: index<UICorner.Properties, "BottomLeftRadius">,
    BottomRightRadius: index<UICorner.Properties, "BottomRightRadius">,
    Color: Fusion.UsedAs<Color3>?,
    CornerRadius: index<UICorner.Properties, "CornerRadius">,
    Inset: Fusion.UsedAs<number>?,
    LineJoinMode: Fusion.UsedAs<Enum.LineJoinMode>?,
    StrokeSizingMode: Fusion.UsedAs<Enum.StrokeSizingMode>?,
    Thickness: Fusion.UsedAs<number>?,
    TopLeftRadius: index<UICorner.Properties, "TopLeftRadius">,
    TopRightRadius: index<UICorner.Properties, "TopRightRadius">,
    Transparency: Fusion.UsedAs<number>?,
    ZIndex: Fusion.UsedAs<number>?,
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, Components)

    local hasCornerRadius = scope:Computed(function(use, scope: typeof(scope))
        return props.BottomLeftRadius ~= nil
            or props.BottomRightRadius ~= nil
            or props.TopLeftRadius ~= nil
            or props.TopRightRadius ~= nil
            or typeof(use(props.CornerRadius)) == "UDim"
    end)

    return scope:New "Frame" {
        Size = scope:Computed(function(use, scope: typeof(scope))
            local size = use(props.Size) or UDim2.fromScale(1, 1)
            local inset = use(props.Inset) or 0
            return UDim2.new(size.X.Scale, size.X.Offset - inset * 2, size.Y.Scale, size.Y.Offset - inset * 2)
        end),
        Position = props.Position or UDim2.fromScale(0.5, 0.5),
        Rotation = props.Rotation,
        AnchorPoint = props.AnchorPoint or Vector2.new(0.5, 0.5),
        BackgroundTransparency = 1,
        Interactable = false,
        ZIndex = props.ZIndex,
        Parent = props.Parent,

        [Children] = {
            UICorner = scope:Computed(function(use, scope: typeof(scope))
                if not use(hasCornerRadius) then
                    return
                end

                return scope:UICorner({
                    CornerRadius = scope:Computed(function(use, scope: typeof(scope))
                        local inset = use(props.Inset) or 0

                        if inset ~= 0 then
                            local cornerRadius: UDim = use(props.CornerRadius)
                            return UDim.new(cornerRadius.Scale, cornerRadius.Offset - inset)
                        end
                        return use(props.CornerRadius)
                    end),
                    BottomLeftRadius = props.BottomLeftRadius,
                    BottomRightRadius = props.BottomRightRadius,
                    TopLeftRadius = props.TopLeftRadius,
                    TopRightRadius = props.TopRightRadius
                })
            end),
            scope:New "UIStroke" {
                Color = props.Color,
                Thickness = props.Thickness,
                Transparency = props.Transparency,
                LineJoinMode = props.LineJoinMode,
                StrokeSizingMode = props.StrokeSizingMode,

                [Children] = props[Children]
            }
        }
    }
end
