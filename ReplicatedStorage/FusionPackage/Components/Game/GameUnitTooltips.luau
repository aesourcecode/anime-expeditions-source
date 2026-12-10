local Package = script:FindFirstAncestor("FusionPackage")

local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Shared = require(Package.Shared)
local State = require(Package.State)
local TooltipState = require(Package.Shared.TooltipState)
local peek = Fusion.peek
local innerScope = Fusion.innerScope

local Components = {
    GameUnitTooltip = require(Package.Components.Tooltips.GameUnit),
    ViewportInput = require(Package.Components.Base.ViewportInput)
}

type Properties = {
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    local stableKeys = scope:StableKeys(Dependencies.GameUnits)

    local activeTooltips = {}
    local tooltip = scope:GameUnitTooltip({
        UnitStates = Shared.HoveringGameUnitStates
    })

    scope:Observer(Dependencies.GameUnits):onChange(function()
        local gameUnits = peek(Dependencies.GameUnits) or {}
        local tooltipState = peek(TooltipState)
        local changed = false

        for unitModel in activeTooltips do
            if not gameUnits[unitModel] then
                activeTooltips[unitModel], tooltipState[unitModel] = nil, nil
                tooltipState[unitModel] = nil
                changed = true
            end
        end
        for unitModel in gameUnits do
            if not activeTooltips[unitModel] then
                activeTooltips[unitModel], tooltipState[unitModel] = tooltip, tooltip
                changed = true
            end
        end

        if changed then
            TooltipState:set(tooltipState)
        end
    end)
    table.insert(scope, function()
        local tooltipState = peek(TooltipState)

        for unitModel in activeTooltips do
            tooltipState[unitModel] = nil
        end
        table.clear(activeTooltips)
        TooltipState:set(tooltipState)
    end)

    scope
        :Observer(scope:ForPairs(stableKeys, function(use, scope: typeof(scope), unitModel: Model)
            local isHovering = scope:IsEqual(Dependencies.HoveringInstance, unitModel)

            scope:Observer(isHovering):onChange(function()
                if peek(isHovering) then
                    tooltip.Visible = false
                    table.insert(
                        scope,
                        task.delay(0, function()
                            tooltip.Visible = true
                        end)
                    )
                end
            end)

            return unitModel, true
        end))
        :onChange(function() end)
end
