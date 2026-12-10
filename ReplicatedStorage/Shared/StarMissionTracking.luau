-- Shared display metadata. Quest conditions remain the authority for every limit.
local StarMissionTracking = {}

export type Condition = {
    ValueName: string,
    CheckType: string,
    Value: number
}

StarMissionTracking.Metrics = {
    TotalYenSpent = { Label = "Yen spent", Currency = true },
    TotalUpgrades = { Label = "Upgrades" },
    TotalUnitsPlaced = { Label = "Total units placed", Source = "Player" },
    TotalUniqueUnitsPlaced = { Label = "Unique units placed" },
    TotalMagicalPlaced = { Label = "Magical units placed" },
    TotalPhysicalPlaced = { Label = "Physical units placed" },
    TotalPsychicPlaced = { Label = "Psychic units placed" },
    TotalEvolvedPlaced = { Label = "Evolved units placed" },
    TotalFarmsPlaced = { Label = "Farms placed" },
    TotalDarkPlaced = { Label = "Dark units placed" },
    TotalTerraPlaced = { Label = "Terra units placed" },
    TotalFlamePlaced = { Label = "Flame units placed" },
    TotalSecretPlaced = { Label = "Secret units placed" },
    TotalMythicPlaced = { Label = "Mythic units placed" },
    TotalLegendaryPlaced = { Label = "Legendary units placed" },
    TotalDebuffs = { Label = "Enemies debuffed" },
    Stocks = { Label = "Stocks", Source = "Game", Key = "BaseHealth" }
}

local parameterKeys = {
    Gamemode = true,
    MapName = true,
    ActName = true,
    Difficulty = true
}

function StarMissionTracking.GetConditions(objective: {}?): { Condition }
    local output = {}
    if not objective or objective.Type ~= "FinishMap" then
        return output
    end

    for _, condition in objective.Conditions or {} do
        local checkType = condition.CheckType
        local value = condition.Value
        if
            StarMissionTracking.Metrics[condition.ValueName]
            and (checkType == "AtMost" or checkType == "AtLeast" or checkType == "Equals")
            and type(value) == "number"
            and value >= 0
            and value < math.huge
        then
            table.insert(output, condition)
        end
    end
    return output
end

function StarMissionTracking.MatchesParameters(objective: {}, parameters: {}?): boolean
    if not parameters or not parameters.Gamemode or not parameters.MapName then
        return false
    end

    for _, condition in objective.Conditions or {} do
        if parameterKeys[condition.ValueName] then
            if condition.CheckType ~= "Equals" or parameters[condition.ValueName] ~= condition.Value then
                return false
            end
        end
    end
    return true
end

function StarMissionTracking.GetPlayerStats(quests: {}, parameters: {}, actIndex: number): { [string]: boolean }
    local output = {}
    local prefix = `{parameters.Gamemode}{parameters.MapName}{parameters.Difficulty}Act{actIndex}Star`

    -- Only inspect the three missions for this stage, once per initialization/reset.
    for index = 1, 3 do
        local quest = quests[prefix .. index]
        for _, objective in if quest then quest.Objectives or {} else {} do
            if not StarMissionTracking.MatchesParameters(objective, parameters) then
                continue
            end
            for _, condition in StarMissionTracking.GetConditions(objective) do
                local metric = StarMissionTracking.Metrics[condition.ValueName]
                if metric.Source == nil then
                    output[condition.ValueName] = true
                end
            end
        end
    end
    return output
end

function StarMissionTracking.GetStatus(condition: Condition, current: number?): (string, number, number)
    if type(current) ~= "number" or current ~= current or math.abs(current) == math.huge then
        return "Waiting", 0, 0
    end

    local goal = condition.Value
    local progress = if goal > 0 then math.clamp(current / goal, 0, 1) else 1
    local difference = current - goal

    -- Match the server's inclusive AtMost/AtLeast checks, including zero limits.
    if condition.CheckType == "AtMost" or condition.CheckType == "Equals" then
        if difference > 0 then
            return "Exceeded", progress, difference
        end
        if difference == 0 then
            return "AtLimit", progress, 0
        end
        if condition.CheckType == "AtMost" then
            return "WithinLimit", progress, -difference
        end
    end
    if difference < 0 then
        return "Needed", progress, -difference
    end
    return "Met", progress, 0
end

return StarMissionTracking
