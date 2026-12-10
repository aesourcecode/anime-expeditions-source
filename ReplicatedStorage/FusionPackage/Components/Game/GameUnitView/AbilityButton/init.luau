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

local AbilityProcessor = require(Package.Components.Processors.Ability)
local ButtonBase = require(Package.Components.Base.Button)
local GameUnitProcessor = require(Package.Components.Processors.GameUnit)
local StyledBlock = require(Package.Components.Base.StyledBlock)
local Themes = Utils.getComponents(script.Themes)
local Components = {
    Stroke = require(Package.Components.Base.Stroke),
    HoverStroke = require(Package.Components.Base.Stroke.Hover),
    ButtonBase = require(Package.Components.Base.Button),
    ToggleSwitch = require(Package.Components.Base.Button.ToggleSwitch),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    ShineSwipe = require(Package.Components.Effects.ShineSwipe),
    AbilityTooltip = require(Package.Components.Tooltips.Ability)
}

type Properties = ButtonBase.Properties & StyledBlock.Properties & {
    AbilityStates: AbilityProcessor.State,
    UnitStates: GameUnitProcessor.State,
    HideLabel: Fusion.UsedAs<boolean>?,
    HideAuto: Fusion.UsedAs<boolean>?,
    Detailed: Fusion.UsedAs<boolean>?,
    ParentID: Fusion.UsedAs<string?>,
    [any]: any
}
local DefaultProperties: Properties = {
    Size = UDim2.fromOffset(88, 88),
    HideLabel = false,
    DisableScaling = true,
    Detailed = true,

    AutomaticSize = Enum.AutomaticSize.None,
    HorizontalAlignment = Enum.HorizontalAlignment.Center,
    VerticalAlignment = Enum.VerticalAlignment.Bottom,

    [Keys.TooltipPosition] = Vector2.new(1, 0.5)
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local abilityStates: AbilityProcessor.State = props.AbilityStates
    local unitStates: GameUnitProcessor.State = props.UnitStates or {}
    local cooldownStates = abilityStates.CooldownStates
    local isAutoEnabled =
        scope:KeyOf(Dependencies.GamePlayerState, "AutoAbilities", unitStates.GameUnitID, abilityStates.Ability)

    local theme = scope:TKeyOf(abilityStates.Info, { "Theme" }, "Default")
    local themeConstructor = scope:Switch(theme)(Themes, Themes.Default)

    -- Styling
    local button = scope:Value()
    local buttonStates = scope:ButtonStates(button)

    local usesCounter = scope:Computed(function(use, scope: typeof(scope))
        if not use(abilityStates.HasUses) then
            return
        end

        return scope:StyledTextLabel({
            Name = "UsesCounter",
            AutomaticSize = Enum.AutomaticSize.XY,
            Position = UDim2.new(1, -8, 0, 8),
            AnchorPoint = Vector2.new(1, 0),
            Text = scope:Computed(function(use)
                return tostring(use(abilityStates.RemainingUses) or 0)
            end),
            TextSize = 14,
            FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
            TextGradient = scope:Switch(abilityStates.IsOutOfUses)({
                [true] = Colors.Gradients.Red,
                Default = Colors.Gradients.White
            }),
            ZIndex = 30
        })
    end)

    -- Functions
    local function onToggleAuto()
        Actions.ToggleAutoAbility(peek(abilityStates.Ability))
    end

    return scope:StyledBlock(Utils.merge(props, {
        Styling = {
            props.Styling,

            scope:Construct(
                themeConstructor,
                Utils.merge(props, {
                    ButtonStates = buttonStates,
                    UsesCounter = usesCounter
                })
            )
        },
        Overlay = {
            props.Overlay,

            AutoOverlay = scope:Computed(function(use, scope: typeof(scope))
                if use(isAutoEnabled) then
                    local osClock = scope:OsClock(1 / 30)

                    return scope:Icon_26px({
                        Position = UDim2.fromScale(0.5, 0.5),
                        AnchorPoint = Vector2.new(0.5, 0.5),
                        Icon = Images.Icons_26px.Change,
                        ImageTransparency = 0.25,
                        Rotation = scope:Computed(function(use, scope: typeof(scope))
                            local osClock = use(osClock)
                            return osClock * 180
                        end),
                        ZIndex = 10
                    })
                end
            end),
            button:set(scope:ButtonBase(Utils.merge(props, {
                Size = UDim2.fromScale(1, 1),
                Position = UDim2.new(),
                AnchorPoint = Vector2.zero,

                [Keys.Tooltip] = function(scope: typeof(scope))
                    local scope = innerScope(scope, Fusion, State, Components)

                    return scope:AbilityTooltip({
                        AbilityStates = abilityStates,
                        HideUpgrade = true
                    })
                end,

                [OnEvent("Activated")] = function()
                    if peek(cooldownStates.HasCooldown) or peek(abilityStates.IsOutOfUses) then
                        return
                    end

                    if props[OnEvent("Activated")] then
                        props[OnEvent("Activated")]()
                    end
                end
            }))),
            AutoToggle = scope:Computed(function(use, scope: typeof(scope))
                if use(abilityStates.AutoUseAllowed) and not use(props.HideAuto) then
                    return scope:ToggleSwitch({
                        Position = UDim2.new(1, 12, 0.5, 0),
                        AnchorPoint = Vector2.new(0, 0.5),
                        Value = isAutoEnabled,
                        Orientation = "Vertical",

                        [Keys.TooltipPosition] = Vector2.new(1, 0.5),
                        [Keys.Tooltip] = scope:Switch(isAutoEnabled)({
                            Default = "Auto Disabled",
                            [true] = "Auto Enabled"
                        }),
                        [OnEvent("Activated")] = onToggleAuto
                    })
                end
            end)
        },
        [Children] = {
            props[Children],

            scope:New "UIAspectRatioConstraint" {}
        }
    }))
end
