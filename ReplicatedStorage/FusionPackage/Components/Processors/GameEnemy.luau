local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local innerScope = Fusion.innerScope

local Components = {}

export type Properties = {
    Data: Fusion.UsedAs<{}>,

    [any]: any
}

local function processor(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    local modelName = scope:KeyOf(props.Data, "ModelName")

    -- Modifiers that currently do nothing, shown greyed out
    -- (EnemyUtils:GetDisabledModifiers)
    local modifiers = scope:KeyOf(props.Data, "Modifiers")
    local statusEffects = scope:KeyOf(props.Data, "StatusEffects")
    local isRegenDisabled = scope:KeyOf(props.Data, "Attributes", "RegenDisabled")
    local modifiersSuppressed = scope:KeyOf(props.Data, "ModifiersSuppressed")
    local disabledModifiers = scope:Computed(function(use, scope: typeof(scope))
        return Actions.GetDisabledEnemyModifiers({
            Modifiers = use(modifiers),
            StatusEffects = use(statusEffects),
            Attributes = { RegenDisabled = use(isRegenDisabled) },
            ModifiersSuppressed = use(modifiersSuppressed)
        })
    end)

    return {
        Name = scope:Fallback(scope:KeyOf(props.Data, "Name"), modelName),
        Subtitle = scope:KeyOf(props.Data, "Subtitle"),
        ModelName = modelName,
        Type = scope:KeyOf(props.Data, "Type"),

        Health = scope:KeyOf(props.Data, "Health"),
        MaxHealth = scope:KeyOf(props.Data, "MaxHealth"),
        Shield = scope:KeyOf(props.Data, "Shield"),
        Overhealth = scope:KeyOf(props.Data, "Overhealth"),
        MaxOverhealth = scope:TKeyOf(props.Data, { "MaxOverhealth" }, scope:KeyOf(props.Data, "Overhealth")),
        Thresholds = scope:KeyOf(props.Data, "Thresholds"),
        DisplayedAssets = scope:KeyOf(props.Data, "DisplayedAssets"),
        DecayedHealth = scope:KeyOf(props.Data, "DecayedHealth"),
        StatusEffects = statusEffects,
        StatusEffectStacks = scope:KeyOf(props.Data, "StatusEffectStacks"),
        Modifiers = modifiers,
        DisabledModifiers = disabledModifiers,
        Resistances = scope:KeyOf(props.Data, "Resistances"),
        BattlepassEXP = scope:KeyOf(props.Data, "BattlepassEXP")
    }
end
export type State = typeof(processor())
return processor
