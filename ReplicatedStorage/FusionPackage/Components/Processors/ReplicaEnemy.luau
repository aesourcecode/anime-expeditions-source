local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local ClientData = require(Package.ClientData)
local Fusion = require("@packages/Fusion")
local innerScope = Fusion.innerScope

export type Properties = {
    Enemy: Fusion.UsedAs<Instance | string | number>?
}

-- Collection membership and scalar values have separate dependencies. Each item owns its
-- view, so removing an item also releases its output.
local function scalarFields(scope, enemy, path)
    local view = ClientData.Enemies:View(scope, enemy)
    return scope:ForPairs(view:Keys(path), function(use, scope, key)
        local field = ClientData.Enemies:At(scope, enemy, path, key)
        return key, field:Value("")
    end)
end

local function sameStacks(left, right)
    if left == right then
        return true
    end
    if not left or not right then
        return false
    end
    return left.Stacks == right.Stacks and left.Factor == right.Factor and left.Capped == right.Capped
end

-- [effectName] = { Stacks, Factor, Capped } snapshot, for effects that stack in place
local function stackFields(scope, enemy)
    local view = ClientData.Enemies:View(scope, enemy)
    return scope:ForPairs(view:Keys("StatusEffectStacks"), function(use, scope, key)
        local field = ClientData.Enemies:At(scope, enemy, "StatusEffectStacks", key)
        return key,
            field:Select({ "Stacks", "Factor", "Capped" }, function(stacks, factor, capped)
                if stacks == nil then
                    return nil
                end
                return table.freeze({
                    Stacks = stacks,
                    Factor = factor or 0,
                    Capped = capped == true
                })
            end, sameStacks)
    end)
end

-- [tag] = true, from the replica's Tags array
local function tagSet(scope, enemy)
    local tags = scalarFields(scope, enemy, "Tags")
    return scope:Computed(function(use)
        local output = {}
        for _, tag in use(tags) do
            -- Leaves read nil while the replica is being removed
            local value = use(tag)
            if value ~= nil then
                output[value] = true
            end
        end
        return output
    end)
end

local function firstDefined(primary, fallback)
    return if primary ~= nil then primary else fallback
end

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion)
    local view = ClientData.Enemies:View(scope, props.Enemy)

    local statusEffects = scalarFields(scope, props.Enemy, "StatusEffects")
    local modifiers = scalarFields(scope, props.Enemy, "Modifiers")
    local isRegenDisabled = view:Value("Attributes.RegenDisabled")
    local modifiersSuppressed = view:Value("ModifiersSuppressed")

    -- Modifiers that currently do nothing, shown greyed out
    -- (EnemyUtils:GetDisabledModifiers)
    local disabledModifiers = scope:Computed(function(use)
        local modifierNames = {}
        for key, modifier in use(modifiers) do
            modifierNames[key] = use(modifier)
        end

        return Actions.GetDisabledEnemyModifiers({
            Modifiers = modifierNames,
            StatusEffects = use(statusEffects),
            Attributes = { RegenDisabled = use(isRegenDisabled) },
            ModifiersSuppressed = use(modifiersSuppressed)
        })
    end)

    return {
        Name = view:Select({ "Name", "ModelName", "Attributes.Rarity" }, function(name, modelName, rarity)
            local displayName = firstDefined(name, modelName)
            if displayName and type(rarity) == "string" and rarity ~= "" then
                return `[{rarity}] {displayName}`
            end
            return displayName
        end),
        DisplayName = view:Value("Name"),
        EnemyType = view:Value("Type"),
        ModelName = view:Value("ModelName"),
        Health = view:Value("Health"),
        MaxHealth = view:Value("MaxHealth"),
        Shield = view:Value("Shield"),
        Overhealth = view:Value("Overhealth"),
        MaxOverhealth = view:Select({ "MaxOverhealth", "Overhealth" }, firstDefined),
        DecayedHealth = view:Value("DecayedHealth"),
        BattlepassEXP = view:Value("BattlepassEXP"),
        StatusEffects = statusEffects,
        StatusEffectStacks = stackFields(scope, props.Enemy),
        Modifiers = modifiers,
        DisabledModifiers = disabledModifiers,
        Resistances = scalarFields(scope, props.Enemy, "Resistances"),
        Thresholds = scalarFields(scope, props.Enemy, "Thresholds"),
        DisplayedAssets = view:Keys("DisplayedAssets"),
        Tags = tagSet(scope, props.Enemy),
        Subtitle = view:Value("Subtitle")
    }
end
