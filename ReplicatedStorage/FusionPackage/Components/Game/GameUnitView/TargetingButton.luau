local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

local GameUnitProcessor = require(Package.Components.Processors.GameUnit)
local GameUnitStatsProcessor = require(Package.Components.Processors.GameUnit.GameUnitStats)

local Components = {
    FirstMatchGuideHint = require(Package.Components.Game.FirstMatchGuide.HintOutline),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    KeyLabel = require(Package.Components.Labels.Key),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    UnitProcessor = require(Package.Components.Processors.Asset.Unit),
    UnitStatsProcessor = require(Package.Components.Processors.Asset.UnitStats)
}

type Properties = {
    UnitStates: GameUnitProcessor.State & GameUnitStatsProcessor.State,
    DisplayType: Fusion.UsedAs<"UnitView" | "UnitManager">?,
    HideLabel: Fusion.UsedAs<boolean>?,
    HideKeybind: Fusion.UsedAs<boolean>?,
    Locked: Fusion.UsedAs<boolean>?,
    [any]: any
}
local DefaultProperties: Properties = {
    Size = UDim2.new(1, 0, 0, 56),
    Color = Colors.Blue,
    Text = "Upgrade",
    TextSize = 22,
    DisplayType = "UnitView",
    Locked = false
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)
    local unitStates = props.UnitStates

    local displayType = props.DisplayType
    local isDisabled = scope:Or(scope:Not(scope:And(unitStates.IsOwner, unitStates.HasTargetPriorities)), props.Locked)

    return scope:PrimaryButton(Utils.merge(props, {
        Text = unitStates.TargetPriority,
        Label = scope:Switch(unitStates.HasTargetPriorities)({
            [true] = "Priority",
            [false] = "Locked"
        }),
        Disabled = isDisabled,

        Overlay = {
            props.Overlay,
            scope:FirstMatchGuideHint({
                Action = "Targeting",
                UnitId = unitStates.GameUnitID
            }),

            Key = scope:Computed(function(use, scope: typeof(scope))
                if use(unitStates.IsOwner) and not use(props.HideKeybind) then
                    return scope:KeyLabel({
                        AnchorPoint = Vector2.new(0.2, 0.2),
                        Input = "ChangeGameUnitPriority",
                        ZIndex = 20
                    })
                end
            end)
        }
    }))
end
