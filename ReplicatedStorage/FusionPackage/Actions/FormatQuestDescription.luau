local Package = script:FindFirstAncestor("FusionPackage")
local Fusion = require("@packages/Fusion")
local Utils = require(Package.Utils)
local peek = Fusion.peek

return function(description: string, objectiveInfo: { [string]: any }?, progress: number?)
    if not description or not objectiveInfo then
        return description
    end

    local Dependencies = require(Package.Dependencies)
    local Information = peek(Dependencies.Information) or {}
    local Assets = Information.Assets or {}

    local objectiveValues = {}
    local conditionValues = {}
    local conditions = objectiveInfo.Conditions or {}
    local goal = objectiveInfo.Goal or 1

    local function getDisplayValue(value: any, key: string?)
        local valueType = type(value)

        -- TODO for different nameType values, add specific handling
        if valueType == "string" then
            local assetInfo = Assets[value]
            if assetInfo then
                value = assetInfo.DisplayName
            end
        elseif valueType == "number" then
            value = Utils.formatNumber(value)
        end
        return value
    end

    for _, key in { "Goal" } do
        objectiveValues[key] = objectiveInfo[key]
    end
    for _, conditionInfo in conditions do
        local valueName = conditionInfo.ValueName
        if not valueName then
            continue
        end

        conditionValues[valueName] = conditionInfo.Value
    end

    for _, values in { objectiveValues, conditionValues } do
        for key, value in values do
            local displayValue

            description = string.gsub(description, `${key}`, function()
                if not displayValue then
                    displayValue = getDisplayValue(value, key)
                end
                return displayValue
            end)
        end
    end

    if progress then
        description ..= ` ({Utils.formatNumber(progress)}/{Utils.formatNumber(goal)})`
    end
    return description
end
