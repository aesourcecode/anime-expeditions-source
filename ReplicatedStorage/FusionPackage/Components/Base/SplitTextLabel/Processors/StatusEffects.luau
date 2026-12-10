local Package = script:FindFirstAncestor("FusionPackage")

local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Keys = require(Package.Keys)
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

local SplitTextLabel = require(Package.Components.Base.SplitTextLabel)
local UnitProcessor = require(Package.Components.Processors.Asset.Unit)
local Components = {
    SplitTextLabel = require(Package.Components.Base.SplitTextLabel),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    StatusEffectProcessor = require(Package.Components.Processors.StatusEffect)
}

type Properties = {
    UnitStates: UnitProcessor.State?,
    TooltipProcessors: SplitTextLabel.ProcessorCollection,
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    assert(type(props.TooltipProcessors) == "table", "Status effect processors require a tooltip processor collection.")
    local scope = innerScope(scope, Fusion, State, Components)
    local unitStates = props.UnitStates or {}
    local unitStatusEffects = scope:KeyOf(unitStates.UpgradeInfo, unitStates.Upgrade, "StatusEffects")

    return scope:ForPairs(
        Dependencies.Information.StatusEffects.Effects,
        function(use, scope: typeof(scope), effect: string)
            return `${effect}`,
                function(scope: typeof(scope), textProps: SplitTextLabel.TextProperties)
                    local scope = innerScope(scope, Fusion, State, Components)
                    local statusEffectStates = scope:StatusEffectProcessor({
                        Effect = effect,
                        Data = scope:KeyOf(unitStatusEffects, effect)
                    })

                    return {
                        GuiObject = scope:StyledTextLabel({
                            AutomaticSize = Enum.AutomaticSize.XY,
                            Text = scope:Computed(function(use, scope: typeof(scope))
                                local name = use(statusEffectStates.Name)
                                return Utils.weight(Utils.underline(`{name}`), "ExtraBold")
                            end),
                            TextGradient = statusEffectStates.Gradient,
                            TextSize = textProps.TextSize,
                            FontFace = textProps.FontFace,

                            [Keys.Tooltip] = function(scope: typeof(scope))
                                local StatusEffectTooltip = require(Package.Components.Tooltips.Base.StatusEffect)
                                local scope = innerScope(scope, Fusion, State, Components)

                                return StatusEffectTooltip(scope, {
                                    StatusEffectStates = statusEffectStates,
                                    Processors = props.TooltipProcessors
                                })
                            end
                        })
                    }
                end
        end
    )
end
