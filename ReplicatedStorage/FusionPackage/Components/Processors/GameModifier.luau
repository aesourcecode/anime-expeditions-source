local Package = script:FindFirstAncestor("FusionPackage")

local Constants = require(Package.Constants)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local innerScope = Fusion.innerScope

local Components = {}

export type Properties = {
    Modifier: Fusion.UsedAs<string>,
    Value: Fusion.UsedAs<number | { [string]: number }>,
    [any]: any
}

local function processor(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    local modifierInfo = scope:KeyOf(Dependencies.Information.GameModifiers.List, props.Modifier)
    local value = scope:Fallback(props.Value, scope:KeyOf(modifierInfo, "DefaultValue"))

    local displayName = scope:KeyOf(modifierInfo, "DisplayName")
    local icon = scope:Fallback(scope:KeyOf(modifierInfo, "Icon"), "")
    local hasIcon = scope:IsValid(icon)

    local gradient = scope:Switch(props.Modifier)(Constants.ModifierGradients)

    local description = scope:KeyOf(modifierInfo, "Description")
    local hasDescription = scope:IsValid(description)
    local formattedDescription = scope:Computed(function(use, scope: typeof(scope))
        local description = use(description) or ""
        local value = use(value) or 0
        return string.format(description, value)
    end)

    return {
        Modifier = props.Modifier,
        Value = value,

        Icon = icon,
        HasIcon = hasIcon,
        Gradient = gradient,
        DisplayName = displayName,
        Description = formattedDescription,
        HasDescription = hasDescription
    }
end

export type State = typeof(processor())
return processor
