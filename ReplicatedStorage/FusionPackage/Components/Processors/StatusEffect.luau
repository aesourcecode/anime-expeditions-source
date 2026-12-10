local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

type Properties = {
    Effect: Fusion.UsedAs<string?>,
    Data: Fusion.UsedAs<{}>?,
    [any]: any
}

local function formatDescription(description: string?, effectInfo)
    if not description or not effectInfo then
        return
    end
    for key, value in effectInfo do
        -- Rounded, since values summed from sheet percentages can come out like
        -- 0.30000000000000004
        local text = if typeof(value) == "number" then Utils.formatNumber(value, 3) else tostring(value)
        description = string.gsub(description, `${key}`, Utils.transparency(text, 0))
    end
    return description
end

local function processor(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State)

    local effectInfo = scope:KeyOf(Dependencies.StatusEffects, "Effects", props.Effect)
    local mergedInfo = scope:Computed(function(use, scope: typeof(scope))
        local effectInfo = use(effectInfo)
        local data = use(props.Data)

        if data and effectInfo then
            return Utils.merge(effectInfo, data)
        end
        return effectInfo
    end)

    local rawDescription = scope:KeyOf(mergedInfo, "Description")
    local formattedDescription = scope:Output(formatDescription, rawDescription, mergedInfo)

    -- Tags
    local tags = scope:KeyOf(mergedInfo, "Tags")
    local displayType = scope:Computed(function(use, scope: typeof(scope))
        local tags = use(tags) or {}
        if table.find(tags, "Mark") then
            return "Mark"
        end
        return "Status Effect"
    end)

    return {
        StatusEffect = props.Effect,
        Effect = props.Effect,
        Name = scope:Fallback(scope:KeyOf(mergedInfo, "DisplayName"), props.Effect),
        Type = displayType,
        Description = formattedDescription,
        Icon = scope:KeyOf(mergedInfo, "Icon"),
        Gradient = scope:Fallback(scope:KeyOf(mergedInfo, "Gradient"), Colors.Gradients.White),
        Tags = tags,

        Cooldown = scope:KeyOf(mergedInfo, "Cooldown"),
        ApplyCap = scope:KeyOf(mergedInfo, "ApplyCap"),

        Stun = scope:KeyOf(mergedInfo, "Stun"),
        Reverse = scope:KeyOf(mergedInfo, "Reverse"),

        Scaling = scope:KeyOf(mergedInfo, "Scaling"),
        Ticks = scope:KeyOf(mergedInfo, "Ticks"),
        Duration = scope:KeyOf(mergedInfo, "Duration"),
        SpeedScaling = scope:KeyOf(mergedInfo, "SpeedScaling")
    }
end

export type State = typeof(processor())
return processor
