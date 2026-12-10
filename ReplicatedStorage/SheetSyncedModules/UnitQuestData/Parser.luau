local function convertToString(input: {} | string | number)
    local output = ""

    if typeof(input) == "table" then
        for i, text in input do
            local nextText = input[i + 1]
            local isNumber = nextText and tonumber(string.split(nextText, "")[1])
            local separator = ""

            if isNumber then
                separator = ","
            elseif nextText then
                separator = ", "
            end

            output = output .. text .. separator
        end
    elseif typeof(input) == "string" then
        output = input
    elseif typeof(input) == "number" then
        output = tostring(input)
    end

    if output ~= "" then
        return output
    end
end

local function convertObjectiveValue(value: string | {})
    local output = ""

    return output
end

-- local function convertToValue(value:string) print(value) print(typeof(value))

--  if typeof(value) == "table" then for _, innerValue in value do innerValue =
--  convertToValue(innerValue) end return value end

--  if tonumber(value) then return tonumber(value) end if value == "true" then return true
--  end if value == "false" then return false end return tostring(value) end

return function(data: { [number]: {} })
    local quests = {}
    local currentQuest = nil
    local currentObjective = nil
    local currentConditions = {}
    local lastQuestId = nil

    for _, row in data do
        local questId = row.QuestId or lastQuestId
        local questName = convertToString(row.QuestName)

        if questId and questId ~= lastQuestId then
            if currentQuest and currentObjective then
                currentObjective.Conditions = currentConditions
                currentQuest.Objectives[currentObjective.ObjectiveId] = currentObjective
                currentObjective, currentConditions = nil, {}
            end
            currentObjective, currentConditions = nil, {}
            lastQuestId = questId
        end

        if questId and not quests[questId] then
            quests[questId] = {
                DisplayName = questName or "Unknown Quest",
                Update = tonumber(row.Update),
                Repeatable = true,
                Objectives = {},
                Rewards = {}
            }
        end

        currentQuest = quests[questId]

        if row.ObjectiveId then
            if currentObjective then
                currentObjective.Conditions = currentConditions
                currentQuest.Objectives[currentObjective.ObjectiveId] = currentObjective
                currentConditions = {}
            end

            currentObjective = {
                ObjectiveId = row.ObjectiveId,
                Type = row.ObjectiveType or "Unknown",
                Description = convertToString(row.ObjectiveDescription),
                Hint = convertToString(row.ObjectiveHint),
                Goal = row.ObjectiveGoal or 1
            }

            if row.ObjectiveRequiredValue and row.ObjectiveValueName then
                table.insert(currentConditions, {
                    CheckType = row.ObjectiveCheckType,
                    Value = row.ObjectiveRequiredValue,
                    ValueName = row.ObjectiveValueName
                })
            end
        else
            if currentObjective then
                table.insert(currentConditions, {
                    CheckType = row.ObjectiveCheckType,
                    Value = row.ObjectiveRequiredValue,
                    ValueName = row.ObjectiveValueName
                })
            end
        end

        -- Rewards
        local reward = row.RewardAsset or ""
        if reward ~= "" then
            local amount = row.RewardAmount or 1

            table.insert(currentQuest.Rewards, { Asset = reward, Amount = amount })
        end
    end

    if currentQuest and currentObjective then
        currentObjective.Conditions = currentConditions
        currentQuest.Objectives[currentObjective.ObjectiveId] = currentObjective
    end
    return quests
end
