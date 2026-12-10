local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Constants = require(Package.Constants)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

local GameUnitProcessor = require(Package.Components.Processors.GameUnit)
local GameUnitStatsProcessor = require(Package.Components.Processors.GameUnit.GameUnitStats)

local Components = {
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
local DefaultProperties = {
    Size = UDim2.new(1, 0, 0, 56),
    Color = Colors.Red,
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

    return scope:PrimaryButton(Utils.merge(props, {
        Text = scope:Switch(displayType)({
            UnitView = scope:Computed(function(use, scope: typeof(scope))
                local sellValue = use(unitStates.SellValue) or 0
                return `{Constants.Yen}{Utils.formatNumber(sellValue)}`
            end)
        }),
        Icon = scope:Switch(displayType)({
            UnitManager = Images.Icons_26px.Trash
        }),
        Label = scope:Computed(function(use, scope: typeof(scope))
            if use(unitStates.IsUnsellable) then
                return "Locked"
            end
            if use(displayType) == "UnitManager" then
                local sellValue = use(unitStates.SellValue) or 0
                return `{Constants.Yen}{Utils.convertNumber(sellValue)}`
            end
            return "Sell"
        end),
        Disabled = scope:Or(scope:Not(unitStates.IsOwner), unitStates.IsUnsellable, props.Locked),

        Overlay = {
            props.Overlay,

            Key = scope:Computed(function(use, scope: typeof(scope))
                if use(unitStates.IsOwner) and not use(props.HideKeybind) then
                    return scope:KeyLabel({
                        AnchorPoint = Vector2.new(0.2, 0.2),
                        Input = "SellGameUnit",
                        ZIndex = 20
                    })
                end
            end)
        }
    }))
end
