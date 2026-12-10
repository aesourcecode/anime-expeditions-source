local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Utils = require(Package.Utils)
local peek = Fusion.peek

local DropdownActionsPrompt = require(Package.Components.Prompts.DropdownWindow.Actions)
type Properties = DropdownActionsPrompt.Properties & {
    Current: Fusion.UsedAs<{}>?,
    UpgradeInfo: Fusion.UsedAs<{}>?,
    TargetPriority: Fusion.UsedAs<string>?,
    GameUnitID: Fusion.UsedAs<string>?,

    OnSelect: ((priority: string) -> ())?
}

return function(scope: Fusion.Scope, props: Properties)
    local props = table.clone(props)
    props.Gradient = nil

    local upgradeInfo = peek(props.UpgradeInfo) or {}
    local currentStats = peek(props.Current) or upgradeInfo[1] or {}
    local allowedTargetPriorities = Actions.GetAllowedUnitTargeting(currentStats) or {}
    if #allowedTargetPriorities < 2 then
        return
    end

    local actions = {}
    local currentTargeting = peek(props.TargetPriority)

    local onSelect = props.OnSelect
        or function(targeting: string)
            Actions.UnitManagerChangeTargetType(peek(props.GameUnitID), targeting)
        end

    for _, targeting in allowedTargetPriorities do
        table.insert(actions, {
            Text = targeting,
            Color = if targeting == currentTargeting then Colors.Blue else Colors.Gray,
            OnActivated = function()
                onSelect(targeting)
            end
        })
    end

    return DropdownActionsPrompt(
        scope,
        Utils.merge(props, {
            Actions = actions
        })
    )
end
