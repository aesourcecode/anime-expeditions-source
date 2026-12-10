local Package = script:FindFirstAncestor("FusionPackage")

local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Types = require(Package.Types)
local innerScope = Fusion.innerScope

local searchFuzzy = require(script.Parent.searchFuzzy)
local Components = {}

type Properties = {
    QuestArray: Fusion.UsedAs<{ Types.QuestArrayEntry }>,
    Text: Fusion.UsedAs<string>,
    [any]: any
}

local function processor(index: number, questEntry: Types.QuestArrayEntry)
    local output = { questEntry.Quest, questEntry.Category }
    local toSplit = {}

    if questEntry.Info.DisplayName then
        toSplit[string.lower(questEntry.Info.DisplayName)] = true
    end
    if questEntry.Info.Description then
        toSplit[string.lower(questEntry.Info.Description)] = true
    end

    -- Objectives
    local objectives = questEntry.Info.Objectives or {}
    for _, objectiveInfo: Types.ObjectiveInfo in objectives do
        if objectiveInfo.Description then
            toSplit[string.lower(objectiveInfo.Description)] = true
        end
    end

    -- Rewards
    local rewards = questEntry.Info.Rewards or {}
    for _, rewardEntry: Types.RewardEntry in rewards do
        local assetName = rewardEntry.Asset
        local assetInfo = Dependencies.Information:GetAsset(assetName) or {}
        local displayName = assetInfo.DisplayName or assetName

        toSplit[string.lower(assetName)] = true
        toSplit[string.lower(displayName)] = true
    end

    for value in toSplit do
        local words = string.split(value, " ")
        if words and #words >= 1 then
            local combined = ""
            for index, word in words do
                table.insert(output, word)

                combined ..= words[index - 1] and " " .. word or word
                if not table.find(output, combined) then
                    table.insert(output, combined)
                end
            end
        end
    end
    return output
end

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    local processedEntries = scope:Computed(function(use, scope: typeof(scope))
        local questArray = use(props.QuestArray) or {}
        local output = {}

        for key, value in questArray do
            output[key] = processor(key, value)
        end
        return output
    end)

    return scope:Computed(function(use, scope: typeof(scope))
        local text = use(props.Text) or ""
        local questArray = use(props.QuestArray) or {}
        local processedEntries = use(processedEntries)
        local searchedEntries = searchFuzzy(questArray, text, processedEntries)
        local output = {}

        for index, entry in questArray do
            if searchedEntries[index] then
                table.insert(output, entry)
            end
        end
        return output
    end)
end
