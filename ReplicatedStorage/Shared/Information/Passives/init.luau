export type PassiveInfo = {
    Name: string,
    DisplayName: string,
    Description: string,
    OnGameStart: boolean?,

    Overrides: { string },
    Parameters: {
        [number]: {
            Min: number,
            Max: number,
            Decimals: number?
        }
    }
}

local Passives = {}

Passives.Passives = {}

local function round(input: number, decimals: number)
    local mult = math.pow(10, decimals)
    return math.round(input * mult) / mult
end

function Passives:GetInfo(passiveName: string): PassiveInfo?
    return Passives.Passives[passiveName]
end

function Passives:GetParameterValues(
    passiveName: string,
    parameterRolls: { [number]: number }?,
    maxRolls: boolean?
): { number }
    local passiveInfo: PassiveInfo = Passives:GetInfo(passiveName) or {}
    local passiveParameters = passiveInfo.Parameters or {}
    local parameterRolls = parameterRolls or {}
    local output = {}

    for index, parameterInfo in passiveParameters do
        local parameterMin = parameterInfo.Min
        local parameterMax = parameterInfo.Max

        local range = parameterMax - parameterMin
        local parameterRoll = parameterRolls[index] or 0
        local rolledValue = if maxRolls then parameterMax else parameterMin + (range * parameterRoll)

        if parameterInfo.Decimals then
            rolledValue = round(rolledValue, parameterInfo.Decimals)
        end
        table.insert(output, rolledValue)
    end
    return output
end

function Passives:GetParameterRollsFromValues(passiveName: string, parameterValues: { number }): { number }
    local passiveInfo: PassiveInfo = Passives:GetInfo(passiveName) or {}
    local passiveParameters = passiveInfo.Parameters or {}
    local parameterValues = parameterValues or {}
    local outputRolls = {}

    for index, parameterInfo in passiveParameters do
        local parameterMin = parameterInfo.Min
        local parameterMax = parameterInfo.Max

        local range = parameterMax - parameterMin
        local rolledValue = parameterValues[index] or 0

        local parameterRoll = 0
        if range ~= 0 then
            parameterRoll = math.clamp((rolledValue - parameterMin) / range, 0, 1)
        end

        table.insert(outputRolls, parameterRoll)
    end
    return outputRolls
end

function Passives:HasRandomizedParameters(passiveName: string): boolean
    local passiveInfo: PassiveInfo = Passives:GetInfo(passiveName) or {}
    local passiveParameters = passiveInfo.Parameters or {}

    for index, parameterInfo in passiveParameters do
        if parameterInfo.Min ~= parameterInfo.Max then
            return true
        end
    end
    return false
end

function Passives:GetRerollableValues(passiveName: string, parameterValues: { number }?): { number }
    local passiveInfo: PassiveInfo = Passives:GetInfo(passiveName) or {}
    local passiveParameters = passiveInfo.Parameters or {}
    local parameterValues = parameterValues or {}
    local output = {}

    for index, value in parameterValues do
        local parameterInfo = passiveParameters[index] or {}
        if parameterInfo.Min ~= parameterInfo.Max then
            table.insert(output, value)
        end
    end
    return output
end

for _, moduleScript in script:QueryDescendants("ModuleScript") do
    local success, result = pcall(require, moduleScript)
    if not success then
        continue
    end

    for key, value in result do
        Passives.Passives[key] = value
    end
end

return Passives
