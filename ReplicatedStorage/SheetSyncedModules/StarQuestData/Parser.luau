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

return function(data: { [number]: {} })
    local totalQuests = {}

    for _, questData in data do
        local mapName = questData.MapName
        local difficulty = questData.Difficulty
        local actNumber = questData.ActNumber
        local gamemode = questData.Gamemode
        local starIndex = questData.Star

        -- Hueco Mundo currently has only three playable story acts.
        if gamemode == "Story" and mapName == "HuecoMundo" and (tonumber(actNumber) or 0) > 3 then
            continue
        end

        local questId = `{gamemode}{mapName}{difficulty}Act{actNumber}Star{starIndex}`
        local objectiveValue = tonumber(questData.ObjectiveRequiredValue) or questData.ObjectiveRequiredValue
        local objectiveValueName = questData.ObjectiveValueName
        local description = convertToString(questData.QuestDescription)
        if
            objectiveValueName == "TotalUnitsPlaced"
            and questData.ObjectiveCheckType == "AtMost"
            and type(objectiveValue) == "number"
            and description
            and description:match("^Win with only %d+ units placed$")
        then
            description = `Win after placing at most {objectiveValue} units total (sold units still count)`
        end

        totalQuests[questId] = {
            DisplayName = `Star Mission #{starIndex}`,

            Rewards = {
                { Asset = "TraitReroll", Amount = 1 }
            },

            Objectives = {
                questId = {
                    Type = "FinishMap",
                    Description = description,
                    Goal = 1,

                    Conditions = {
                        { CheckType = "Equals", Value = true, ValueName = "IsVictory" },
                        { CheckType = "Equals", Value = gamemode, ValueName = "Gamemode" },
                        { CheckType = "Equals", Value = mapName, ValueName = "MapName" },
                        { CheckType = "Equals", Value = difficulty, ValueName = "Difficulty" },
                        { CheckType = "Equals", Value = `Act {actNumber}`, ValueName = "ActName" },
                        {
                            CheckType = questData.ObjectiveCheckType,
                            Value = objectiveValue,
                            ValueName = objectiveValueName
                        }
                    }
                }
            }
        }

        local firstStarQuestId = `{gamemode}{mapName}{difficulty}Act{actNumber}Star{1}`
        if not totalQuests[firstStarQuestId] then
            totalQuests[firstStarQuestId] = {
                DisplayName = `Star Mission #{1}`,

                Rewards = {
                    { Asset = "TraitReroll", Amount = 1 }
                },

                Objectives = {
                    firstStarQuestId = {
                        Description = `Win the stage`,
                        Type = "FinishMap",
                        Goal = 1,

                        Conditions = {
                            { CheckType = "Equals", Value = true, ValueName = "IsVictory" },
                            { CheckType = "Equals", Value = gamemode, ValueName = "Gamemode" },
                            { CheckType = "Equals", Value = mapName, ValueName = "MapName" },
                            { CheckType = "Equals", Value = difficulty, ValueName = "Difficulty" },
                            { CheckType = "Equals", Value = `Act {actNumber}`, ValueName = "ActName" }
                        }
                    }
                }
            }
        end
    end
    return totalQuests
end
