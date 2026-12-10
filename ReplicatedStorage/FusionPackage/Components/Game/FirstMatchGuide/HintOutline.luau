-- A scope-owned hint attached to the existing hotbar, unit view and passives controls.
local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local Components = {
    Stroke = require(Package.Components.Base.Stroke)
}

type Properties = {
    Action: string,
    SlotIndex: Fusion.UsedAs<number>?,
    UnitId: Fusion.UsedAs<string>?,
    CornerRadius: UDim?
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local guide = scope:GetState("FirstMatchGuide")
    local target = scope:GetState("FirstMatchGuideTarget")

    return scope:Computed(function(use, scope: typeof(scope))
        local current = use(guide)
        if not current or current.Action ~= props.Action then
            return
        end
        if props.Action == "Place" and current.SlotIndex ~= use(props.SlotIndex) then
            return
        end
        if props.UnitId ~= nil and tostring(current.UnitId) ~= tostring(use(props.UnitId)) then
            return
        end

        -- An invisible anchor the guide overlay tracks.
        local frame = scope:Stroke({
            Color = Colors.White,
            Thickness = 1,
            Transparency = 1,
            CornerRadius = props.CornerRadius,
            ZIndex = 30
        })
        frame.Name = "FirstMatchGuideOutline"
        target:set(frame)
        table.insert(scope, function()
            if peek(target) == frame then
                target:set(nil)
            end
        end)
        return frame
    end)
end
