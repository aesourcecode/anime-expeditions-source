local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local Keys = require(Package.Keys)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local GameUnitProcessor = require(Package.Components.Processors.GameUnit)
local GameUnitStatsProcessor = require(Package.Components.Processors.GameUnit.GameUnitStats)

local Components = {
    FirstMatchGuideHint = require(Package.Components.Game.FirstMatchGuide.HintOutline),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    KeyLabel = require(Package.Components.Labels.Key),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    UnitProcessor = require(Package.Components.Processors.Asset.Unit),
    UnitStatsProcessor = require(Package.Components.Processors.Asset.UnitStats),
    DropdownActionsPrompt = require(Package.Components.Prompts.DropdownWindow.Actions),
    InputBindingProcessor = require(Package.Components.Processors.InputBinding)
}

type Properties = {
    UnitStates: GameUnitProcessor.State & GameUnitStatsProcessor.State,
    HideKeybind: Fusion.UsedAs<boolean>?,
    Locked: Fusion.UsedAs<boolean>?,
    [any]: any
}
local DefaultProperties = {
    Size = UDim2.fromScale(1, 1),
    TextSize = 22,
    Locked = false
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local unitStates = props.UnitStates
    local inputStates = scope:InputBindingProcessor("AutoUpgradeGameUnit")

    -- Auto Upgrade
    local button = scope:Value()
    local buttonStates = scope:ButtonStates(button)
    local isActivatedDisabled = scope:Value(false)
    local pressThread

    local function handleHoldToDisable(isPressing: boolean)
        task.defer(function()
            isActivatedDisabled:set(false)
        end)

        if pressThread then
            task.cancel(pressThread)
            pressThread = nil
        end
        if peek(unitStates.IsAutoUpgradeEnabled) and isPressing then
            pressThread = task.delay(0.5, function()
                Actions.UnitManagerDisableAutoUpgrade(peek(unitStates.GameUnitID))
                isActivatedDisabled:set(true)
                pressThread = nil
            end)
        end
    end

    scope:BindInput("AutoUpgradeGameUnit", handleHoldToDisable)
    scope:Observer(buttonStates.Pressing):onChange(function()
        handleHoldToDisable(peek(buttonStates.Pressing))
    end)

    local function promptAutoUpgradeDropdown()
        local currentPriority = peek(unitStates.AutoUpgradePriority)
        local actions = {}

        for priority in table.create(Dependencies.Information.MaxHotbarSlots, true) do
            table.insert(actions, {
                Text = `Priority {priority}`,
                Color = if currentPriority == priority then Colors.ShieldBlue else Colors.Gray,
                OnActivated = function()
                    Actions.UnitManagerToggleAutoUpgrade(peek(unitStates.GameUnitID), priority)
                end
            })
        end
        table.insert(actions, {
            Text = "Disabled",
            Color = if currentPriority == nil then Colors.ShieldBlue else Colors.Gray,
            OnActivated = function()
                Actions.UnitManagerDisableAutoUpgrade(peek(unitStates.GameUnitID))
            end
        })

        return scope:DropdownActionsPrompt({
            Actions = actions
        })
    end

    return button:set(scope:PrimaryButton(Utils.merge(props, {
        Icon = scope:Switch(unitStates.IsAutoUpgradeEnabled)({
            [false] = Images.Icons_26px.Change
        }),
        Text = scope:Switch(unitStates.IsAutoUpgradeEnabled)({
            [true] = unitStates.AutoUpgradePriority
        }),
        Color = scope:Switch(unitStates.IsAutoUpgradeEnabled)({
            [true] = Colors.ShieldBlue,
            [false] = scope:Switch(unitStates.HasUpgrade)({
                [true] = Colors.Gray,
                [false] = Colors.DarkGray
            })
        }),
        Disabled = scope:Or(scope:Not(unitStates.HasUpgrade), props.Locked),

        [OnEvent("Activated")] = function()
            if peek(isActivatedDisabled) or peek(props.Locked) then
                return
            end
            Actions.UnitManagerToggleAutoUpgrade(peek(unitStates.GameUnitID))
        end,
        [OnEvent("MouseButton2Click")] = promptAutoUpgradeDropdown,

        [Keys.Tooltip] = scope:Computed(function(use, scope: typeof(scope))
            if not use(unitStates.HasUpgrade) then
                return `Max Upgrade`
            end
            local isAutoUpgradeEnabled = use(unitStates.IsAutoUpgradeEnabled)
            if isAutoUpgradeEnabled then
                local autoUpgradePriority = use(unitStates.AutoUpgradePriority)

                if autoUpgradePriority < 6 then
                    return `Decrease Priority {Utils.transparency("(Hold to Disable)", 0.5)}`
                end

                return `Disable Auto Upgrade`
            end

            return `Enable Auto Upgrade {Utils.transparency("(Right-click for Priorities)", 0.5)}`
        end),

        [Children] = {
            scope:New "UIAspectRatioConstraint" {
                AspectRatio = 1.25
            },
            scope:New "UIFlexItem" {
                FlexMode = Enum.UIFlexMode.Fill
            },
            scope:FirstMatchGuideHint({
                Action = "AutoUpgrade",
                UnitId = unitStates.GameUnitID
            }),
            scope:Computed(function(use, scope: typeof(scope))
                if use(unitStates.IsOwner) and use(inputStates.HasBinding) and not use(props.HideKeybind) then
                    return scope:KeyLabel({
                        AnchorPoint = Vector2.new(0.2, 0.2),
                        Input = "AutoUpgradeGameUnit",
                        ZIndex = 20
                    })
                end
            end)
        }
    })))
end
