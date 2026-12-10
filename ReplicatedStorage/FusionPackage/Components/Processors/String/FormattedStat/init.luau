local Package = script:FindFirstAncestor("FusionPackage")

local Constants = require(Package.Constants)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

local Components = {}

export type Properties = {
    Stat: Fusion.UsedAs<string>,
    Value: Fusion.UsedAs<any>?,
    ValueFormatter: Fusion.UsedAs<"formatNumber" | "convertNumber">?,
    TextFormat: Fusion.UsedAs<string>?,
    [any]: any
}

local STAT_DECIMALS = {
    SPA = 2,
    Range = 1,
    Damage = 0
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    local isPercentage = scope:KeyOf(Dependencies.Information.PercentageStats, props.Stat)
    local suffix = scope:Switch(isPercentage)({
        [true] = "%",
        Default = scope:Switch(props.Stat)(Constants.StatSuffixes)
    })
    local prefix = scope:Switch(props.Stat)(Constants.StatPrefixes)
    local formatterName = scope:Fallback(props.ValueFormatter, scope:Switch(props.Stat)(Constants.StatFormatters))
    local valueFormatter = scope:KeyOf(Utils, formatterName)

    return scope:Computed(function(use, scope: typeof(scope))
        local stat = use(props.Stat)
        local statValue = use(props.Value)
        local textFormat = use(props.TextFormat)
        local valueFormatter = use(valueFormatter)
        local valueType = type(statValue)
        local output = "???"

        if valueType == "number" then
            local decimals = STAT_DECIMALS[stat] or if statValue < 100 then 2 else 0
            local formatted = if valueFormatter then valueFormatter(statValue, decimals) else statValue
            local suffix = use(suffix) or ""
            local prefix = use(prefix) or ""
            output = `{prefix}{formatted}{suffix}`
        elseif valueType == "string" then
            output = statValue
        elseif valueType == "table" and statValue[1] then
            output = table.concat(statValue, ", ")
        end

        if textFormat then
            output = string.format(textFormat, output)
        end
        return output
    end)
end
