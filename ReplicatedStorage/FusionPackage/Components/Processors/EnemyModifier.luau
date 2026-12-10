local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

local Components = {}

export type Properties = {
    Modifier: Fusion.UsedAs<string>,
    Values: Fusion.UsedAs<number | { [string]: number }>,
    [any]: any
}

local function processor(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    local modifierInfo = scope:KeyOf(Dependencies.Information.EnemyModifiers.List, props.Modifier)
    local values = scope:Computed(function(use, scope: typeof(scope))
        local modifierInfo = use(modifierInfo)
        local values = use(props.Values)

        if typeof(values) == "table" then
            return Utils.merge(modifierInfo, values)
        end
        return modifierInfo
    end)

    local displayName = scope:Fallback(scope:KeyOf(modifierInfo, "DisplayName"), props.Modifier)
    local icon = scope:KeyOf(modifierInfo, "Icon")
    local hasIcon = scope:IsValid(icon)

    local gradient = scope:Switch(props.Modifier)({
        Boss = Colors.Gradients.BrightYellow,
        Elite = Colors.Gradients.BrightYellow,
        Sprinter = Colors.Gradients.Green,
        Tank = Colors.Gradients.Grey,
        Summoner = Colors.Gradients.BrightPurple,
        Explosive = Colors.Gradients.BrightYellow,
        Splitter = Colors.Gradients.Cyan,
        Armored = Colors.Gradients.Grey,
        Reinforced = Colors.Gradients.Grey,
        ["Regen1"] = Colors.Gradients.Red,
        ["Regen2"] = Colors.Gradients.Red,
        ["Regen3"] = Colors.Gradients.Red,
        ["Regen4"] = Colors.Gradients.Red,
        Shield = Colors.Gradients.BrightBlue,
        Immunity = Colors.Gradients.Yellow,
        Momentum = Colors.Gradients.Blue,
        Burrowing = Colors.Gradients.Burrowing,
        Zombie = Colors.Gradients.Zombie,
        Zombify = Colors.Gradients.Zombify,
        Zombified = Colors.Gradients.Zombified,
        Commander = Colors.Gradients.BrightYellow,
        Soldier = Colors.Gradients.BrightYellow,
        Veil = Colors.Gradients.Veil,
        Default = Colors.Gradients.White,
        Tartaros = Colors.Gradients.Green,
        Sword = Colors.Gradients.BrightBlue,
        Death = Colors.Gradients.BrightPurple,
        Dawn = Colors.Gradients.Light,
        Cage = Colors.Gradients.Orange,
        Fear = Colors.Gradients.DarkPurple,
        Warlock = Colors.Gradients.Green
    })

    local description = scope:KeyOf(Dependencies.Keywords, "Keywords", props.Modifier, "Description")
    local hasDescription = scope:IsValid(description)
    local formattedDescription = description

    return {
        Modifier = props.Modifier,
        Info = modifierInfo,
        Values = values,

        Icon = icon,
        HasIcon = hasIcon,
        Gradient = scope:Output(Utils.overlay, gradient, Colors.White, 0.5),
        DisplayName = displayName,
        Description = formattedDescription,
        HasDescription = hasDescription
    }
end

export type State = typeof(processor())
return processor
