local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local innerScope = Fusion.innerScope

local Components = {
    UnitPlacement = require(script.UnitPlacement),
    PathPlacement = require(script.PathPlacement),
    FreePlacement = require(script.FreePlacement),
    UnitSelection = require(script.UnitSelection),
    HybridPlacement = require(script.HybridPlacement)
}

type Properties = {
    Parameters: Fusion.UsedAs<{
        InputType: string,
        [any]: any
    }>,
    OnInput: (...any) -> (),
    OnCancel: () -> (),
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State)

    local inputType = scope:KeyOf(props.Parameters, "InputType")
    local constructor = scope:KeyOf(Components, inputType)

    local componentScope: Fusion.Scope?
    return scope:Computed(function(use)
        local constructor = use(constructor)

        -- Release the previous placement before the next one captures camera/input state.
        if componentScope then
            componentScope:doCleanup()
            componentScope = nil
        end

        if constructor then
            componentScope = innerScope(scope)
            return constructor(componentScope, props)
        end
    end)
end
