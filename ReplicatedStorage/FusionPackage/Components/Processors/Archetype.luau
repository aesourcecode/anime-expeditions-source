local Package = script:FindFirstAncestor("FusionPackage")

local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

export type Properties = {
    Archetype: Fusion.UsedAs<string?>,
    [any]: any
}

local function arrayToCommaAndString(array)
    local len = #array
    if len == 0 then
        return ""
    elseif len == 1 then
        return array[1]
    else
        return table.concat(array, ", ", 1, len - 1) .. ", and " .. array[len]
    end
end

local DESCRIPTION_TYPES = {
    Unit = function(archetype: string, gradient: ColorSequence)
        if gradient then
            archetype = Utils.transparency(Utils.color(`{archetype} Archetype`, gradient.Keypoints[1].Value), 0)
        end
        return `This unit deals {archetype} damage.`
    end,
    Enemy = function(archetype: string, gradient: ColorSequence)
        if gradient then
            archetype = Utils.transparency(Utils.color(`{archetype}`, gradient.Keypoints[1].Value), 0)
        end
        return `You will encounter {archetype} attuned enemies in this stage.`
    end
}

local SUB_DESCRIPTION_TYPES = {
    Unit = function(archetypeInfo)
        local advantaged, disadvantaged = {}, {}
        local advantageMultiplier, disadvantageMultiplier
        local advantageText, disadvantageText

        for affectedArchetype, multiplier in archetypeInfo.Multipliers do
            if multiplier > 1 then
                advantageMultiplier = multiplier
                table.insert(advantaged, `{affectedArchetype}`)
            else
                disadvantageMultiplier = multiplier
                table.insert(disadvantaged, `{affectedArchetype}`)
            end
        end

        if advantageMultiplier then
            advantageText =
                `Deals {advantageMultiplier * 100}% damage to {arrayToCommaAndString(advantaged)} attuned enemies.`
        end

        if disadvantageMultiplier then
            disadvantageText = `Deals {math.round(disadvantageMultiplier * 100)}% damage to {arrayToCommaAndString(
                disadvantaged
            )} attuned enemies.`
        end
        return advantageText, disadvantageText
    end,

    Enemy = function(archetypeInfo)
        local advantaged, disadvantaged = {}, {}
        local advantageMultiplier, disadvantageMultiplier
        local advantageText, disadvantageText

        for affectedArchetype, multiplier in archetypeInfo.Multipliers do
            if multiplier > 1 then
                disadvantageMultiplier = 1 / multiplier
                table.insert(disadvantaged, `{affectedArchetype}`)
            else
                advantageMultiplier = 1 / multiplier
                table.insert(advantaged, `{affectedArchetype}`)
            end
        end

        -- Exception for Dark/Light archetypes
        if disadvantageMultiplier and not advantageMultiplier then
            advantageMultiplier, disadvantageMultiplier = disadvantageMultiplier, advantageMultiplier
            advantaged, disadvantaged = disadvantaged, advantaged
            advantageMultiplier = 1 / advantageMultiplier
        end

        if advantageMultiplier then
            advantageText = `Receives {math.round(advantageMultiplier * 100)}% damage from {arrayToCommaAndString(
                advantaged
            )} units.`
        end
        if disadvantageMultiplier then
            disadvantageText = `Receives {math.round(disadvantageMultiplier * 100)}% damage from {arrayToCommaAndString(
                disadvantaged
            )} units.`
        end
        return advantageText, disadvantageText
    end
}

local function DescriptionStates(scope: Fusion.Scope, archetype: Fusion.UsedAs<string>, targetType: "Unit" | "Enemy")
    local scope = innerScope(scope, State)

    local archetypeInfo = scope:KeyOf(Dependencies.Information.Archetypes, "ArchetypeData", archetype)
    local gradient = scope:KeyOf(archetypeInfo, "Gradient")

    local subDescriptions = scope:Computed(function(use, scope: typeof(scope))
        local targetType = use(targetType) or "Unit"

        if SUB_DESCRIPTION_TYPES[targetType] then
            local archetypeInfo = use(archetypeInfo)
            local advantageText, disadvantageText = SUB_DESCRIPTION_TYPES[targetType](archetypeInfo)

            return {
                Advantage = advantageText,
                Disadvantage = disadvantageText
            }
        else
            warn(`Unknown descriptionType {targetType}`)
        end
    end)

    return {
        Description = scope:Computed(function(use, scope: typeof(scope))
            local targetType = use(targetType) or "Unit"

            if DESCRIPTION_TYPES[targetType] then
                local archetype = use(archetype)
                local gradient = use(gradient)
                return DESCRIPTION_TYPES[targetType](archetype, gradient)
            end
            warn(`Unknown descriptionType {targetType}`)
            return ""
        end),

        Advantage = scope:KeyOf(subDescriptions, "Advantage"),
        Disadvantage = scope:KeyOf(subDescriptions, "Disadvantage")
    }
end

local function processor(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State)

    local archetypeInfo = scope:KeyOf(Dependencies.Information.Archetypes, "ArchetypeData", props.Archetype)

    return {
        Name = props.Archetype,
        Archetype = props.Archetype,
        HasArchetype = scope:IsValid(archetypeInfo),
        Icon = scope:KeyOf(archetypeInfo, "Image"),
        Gradient = scope:KeyOf(archetypeInfo, "Gradient"),
        Multipliers = scope:KeyOf(archetypeInfo, "Multipliers"),

        Unit = DescriptionStates(scope, props.Archetype, "Unit"),
        Enemy = DescriptionStates(scope, props.Archetype, "Enemy")
    }
end

export type State = typeof(processor())
return processor
