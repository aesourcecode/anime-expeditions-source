local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local innerScope = Fusion.innerScope

export type Properties = {
    Trait: Fusion.UsedAs<string?>,
    [any]: any
}

local function processor(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State)

    local traitInfo = scope:KeyOf(Dependencies.Information.Traits.TraitData, props.Trait)
    local rarity = scope:KeyOf(traitInfo, "Rarity")
    local description = scope:KeyOf(traitInfo, "Description")
    local pity = scope:KeyOf(traitInfo, "Pity")

    -- Reroll Filter
    local isFiltered = scope:KeyOf(Dependencies.PlayerData, "Settings", "TraitFiltering", props.Trait)
    local isDefaultFiltered = scope:KeyOf(Dependencies.Information.Settings.Default.TraitFiltering, props.Trait)

    return {
        Trait = props.Trait,
        HasTrait = scope:IsValid(traitInfo),
        Info = traitInfo,

        Icon = scope:KeyOf(traitInfo, "Image"),
        Name = scope:Fallback(scope:KeyOf(traitInfo, "DisplayName"), props.Trait),
        Description = scope:Computed(function(use, scope: typeof(scope))
            local description = use(description) or ""
            if type(description) == "table" then
                return table.concat(description, ",")
            end
            return description
        end),
        Chance = scope:KeyOf(traitInfo, "Chance"),
        Pity = pity,
        HasPity = scope:IsValid(pity, "number"),
        Rarity = rarity,
        Gradient = scope:Switch(rarity)(Colors.Gradients, Colors.Gradients.TraitReroll),
        Filtered = scope:Fallback(isFiltered, isDefaultFiltered),

        -- Stats
        Damage = scope:KeyOf(traitInfo, "Damage"),
        Range = scope:KeyOf(traitInfo, "Range"),
        SPA = scope:KeyOf(traitInfo, "SPA"),
        CritChance = scope:KeyOf(traitInfo, "CritChance"),
        CritDamage = scope:KeyOf(traitInfo, "CritDamage"),
        CostDecrease = scope:KeyOf(traitInfo, "CostDecrease")
    }
end

export type State = typeof(processor())
return processor
