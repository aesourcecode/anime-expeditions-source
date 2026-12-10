local Fusion = require("@packages/Fusion")
local innerScope = Fusion.innerScope

export type Properties = {
    BottomLeftRadius: Fusion.UsedAs<UDim>?,
    BottomRightRadius: Fusion.UsedAs<UDim>?,
    CornerRadius: Fusion.UsedAs<UDim>?,
    TopLeftRadius: Fusion.UsedAs<UDim>?,
    TopRightRadius: Fusion.UsedAs<UDim>?,
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion)
    local useCornerRadiusState = props.BottomLeftRadius ~= nil
        or props.BottomRightRadius ~= nil
        or props.TopLeftRadius ~= nil
        or props.TopRightRadius ~= nil

    local uiCorner = scope:New "UICorner" {
        CornerRadius = if useCornerRadiusState
            then scope:Computed(function(use)
                local hasIndividualRadius = use(props.BottomLeftRadius) ~= nil
                    or use(props.BottomRightRadius) ~= nil
                    or use(props.TopLeftRadius) ~= nil
                    or use(props.TopRightRadius) ~= nil

                if hasIndividualRadius then
                    return UDim.new()
                end
                return use(props.CornerRadius)
            end)
            else props.CornerRadius
    }
    return scope:Hydrate(uiCorner) {
        BottomLeftRadius = props.BottomLeftRadius,
        BottomRightRadius = props.BottomRightRadius,
        TopLeftRadius = props.TopLeftRadius,
        TopRightRadius = props.TopRightRadius
    }
end
