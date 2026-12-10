local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

local Components = {}

export type Properties = {
    Upgrade: Fusion.UsedAs<string>?,
    Data: Fusion.UsedAs<{}>,
    DisplayStack: Fusion.UsedAs<boolean>?,
    Stack: Fusion.UsedAs<number>?,
    [any]: any
}

local function processor(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    local upgrade = scope:Fallback(props.Upgrade, scope:KeyOf(props.Data, "Upgrade"))
    local data = scope:Merge(scope:KeyOf(Dependencies.Information.GameUpgradesInfo.Cards, upgrade), props.Data)

    local rarity = scope:KeyOf(data, "Rarity")
    local sets = scope:KeyOf(data, "Sets")
    local isStackable = scope:KeyOf(data, "IsStackable")
    local stack = scope:Fallback(props.Stack, scope:KeyOf(Dependencies.GameState, "Cards", upgrade, "Stack"))

    local stars = scope:Fallback(
        scope:KeyOf(data, "Stars"),
        scope:Switch(rarity)({
            Rare = 1,
            Epic = 2,
            Legendary = 3,
            Mythic = 4,
            Secret = 5
        })
    )

    -- Description
    local description = scope:KeyOf(data, "Description")
    local modifier = scope:KeyOf(data, "Modifier")
    local modifierValue = scope:KeyOf(data, "Value")
    local modifiers = scope:Fallback(
        scope:KeyOf(data, "Modifiers"),
        scope:Computed(function(use, scope: typeof(scope))
            local modifierValue = use(modifierValue)
            local modifier = use(modifier)
            return { [modifier] = modifierValue }
        end)
    )
    local formattedDescription = scope:Computed(function(use, scope: typeof(scope))
        local description = use(description) or ""
        local data = use(data) or {}

        for key, value in data do
            if key == "Value" and data.IsStackable and use(props.DisplayStack) then
                local stack = use(stack) or 1
                value *= stack
            end

            description = Utils.gsub(description, `${key}`, function(prefix, spacing, suffix)
                local output = `{prefix}{spacing}{value}{suffix}`
                local formattedOutput = Utils.weight(Utils.color(output, Colors.NeonGreen), "ExtraBold")
                return formattedOutput
            end)
        end
        return description
    end)

    return {
        Upgrade = upgrade,
        Data = data,
        Name = scope:KeyOf(data, "Name"),
        Icon = scope:KeyOf(data, "Icon"),
        Gradient = scope:KeyOf(data, "Gradient"),

        Stack = stack,
        IsStackable = isStackable,

        Description = description,
        FormattedDescription = formattedDescription,
        Modifiers = modifiers,
        Rarity = rarity,
        Stars = stars,
        Sets = sets,
        HasSets = scope:IsFilled(sets)
    }
end

export type State = typeof(processor())
return processor
