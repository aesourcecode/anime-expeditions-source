local Package = script:FindFirstAncestor("FusionPackage")

local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

export type Properties = {
    Element: Fusion.UsedAs<string?>,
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
    Unit = function(element: string, gradient: ColorSequence)
        if gradient then
            element = Utils.transparency(Utils.color(`{element} Element`, gradient.Keypoints[1].Value), 0)
        end
        return `This unit deals {element} damage.`
    end,
    Enemy = function(element: string, gradient: ColorSequence)
        if gradient then
            element = Utils.transparency(Utils.color(`{element}`, gradient.Keypoints[1].Value), 0)
        end
        return `You will encounter {element} attuned enemies in this stage.`
    end
}

local SUB_DESCRIPTION_TYPES = {
    Unit = function(elementInfo)
        local advantaged, disadvantaged = {}, {}
        local advantageMultiplier, disadvantageMultiplier
        local advantageText, disadvantageText

        for affectedElement, multiplier in elementInfo.Multipliers do
            if multiplier > 1 then
                advantageMultiplier = multiplier
                table.insert(advantaged, `{affectedElement}`)
            else
                disadvantageMultiplier = multiplier
                table.insert(disadvantaged, `{affectedElement}`)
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

    Enemy = function(elementInfo)
        local advantaged, disadvantaged = {}, {}
        local advantageMultiplier, disadvantageMultiplier
        local advantageText, disadvantageText

        for affectedElement, multiplier in elementInfo.Multipliers do
            if multiplier > 1 then
                disadvantageMultiplier = 1 / multiplier
                table.insert(disadvantaged, `{affectedElement}`)
            else
                advantageMultiplier = 1 / multiplier
                table.insert(advantaged, `{affectedElement}`)
            end
        end

        -- Exception for Dark/Light elements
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

local function DescriptionStates(scope: Fusion.Scope, element: Fusion.UsedAs<string>, targetType: "Unit" | "Enemy")
    local scope = innerScope(scope, State)

    local elementInfo = scope:KeyOf(Dependencies.Information.Elements, "ElementData", element)

    local description = scope:KeyOf(elementInfo, "Description")
    local gradient = scope:KeyOf(elementInfo, "Gradient")

    local subDescriptions = scope:Computed(function(use, scope: typeof(scope))
        local targetType = use(targetType) or "Unit"

        if SUB_DESCRIPTION_TYPES[targetType] then
            local elementInfo = use(elementInfo)
            local advantageText, disadvantageText = SUB_DESCRIPTION_TYPES[targetType](elementInfo)

            return {
                Advantage = advantageText,
                Disadvantage = disadvantageText
            }
        else
            warn(`Unknown descriptionType {targetType}`)
        end
    end)

    return {
        Description = scope:Fallback(
            description,
            scope:Computed(function(use, scope: typeof(scope))
                local targetType = use(targetType) or "Unit"

                if DESCRIPTION_TYPES[targetType] then
                    local element = use(element)
                    local gradient = use(gradient)
                    return DESCRIPTION_TYPES[targetType](element, gradient)
                end
                warn(`Unknown descriptionType {targetType}`)
                return ""
            end)
        ),

        Advantage = scope:KeyOf(subDescriptions, "Advantage"),
        Disadvantage = scope:KeyOf(subDescriptions, "Disadvantage")
    }
end

local function processor(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State)

    local elementInfo = scope:KeyOf(Dependencies.Information.Elements, "ElementData", props.Element)

    return {
        Name = props.Element,
        Element = props.Element,
        HasElement = scope:IsValid(elementInfo),
        Icon = scope:KeyOf(elementInfo, "Image"),
        Gradient = scope:KeyOf(elementInfo, "Gradient"),
        Multipliers = scope:KeyOf(elementInfo, "Multipliers"),

        Unit = DescriptionStates(scope, props.Element, "Unit"),
        Enemy = DescriptionStates(scope, props.Element, "Enemy")
    }
end

export type State = typeof(processor())
return processor
