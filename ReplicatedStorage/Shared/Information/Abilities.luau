export type AbilityInfo = {
    Name: string,
    DisplayName: string,
    Description: string,
    AutoUseAllowed: boolean?,

    Cooldown: number,
    CooldownType: "Local" | "Global" | "PerPlayer",
    Uses: number?,
    -- Who shares the Uses: each unit (Local, the default), each player's units, or every
    -- unit in the game
    UsesType: "Local" | "PerPlayer" | "Global",

    Overrides: { string },
    Parameters: {
        [number]: {
            Min: number,
            Max: number,
            Decimals: number?
        }
    }
}

local Abilities = {}
Abilities.Abilities = {}

local function round(input: number, decimals: number)
    local mult = math.pow(10, decimals)
    return math.round(input * mult) / mult
end

function Abilities:GetInfo(abilityName: string): AbilityInfo?
    return Abilities.Abilities[abilityName]
end

function Abilities:GetRequiredUpgrade(abilityName: string): number
    return Abilities.Abilities[abilityName] and Abilities.Abilities[abilityName].Upgrade or 0
end

function Abilities:GetParameterValues(
    abilityName: string,
    parameterRolls: { [number]: number }?,
    maxRolls: boolean?
): { number }
    local abilityInfo = Abilities:GetInfo(abilityName) or {}
    local abilityParameters = abilityInfo.Parameters or {}
    local parameterRolls = parameterRolls or {}
    local output = {}

    for index, parameterInfo in abilityParameters do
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

function Abilities:GetParameterRollsFromValues(abilityName: string, parameterValues: { number }): { number }
    local abilityInfo: AbilityInfo = Abilities:GetInfo(abilityName) or {}
    local abilityParameters = abilityInfo.Parameters or {}
    local parameterValues = parameterValues or {}
    local outputRolls = {}

    for index, parameterInfo in abilityParameters do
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

function Abilities:HasRandomizedParameters(abilityName: string): boolean
    local abilityInfo: AbilityInfo = Abilities:GetInfo(abilityName) or {}
    local abilityParameters = abilityInfo.Parameters or {}

    for index, parameterInfo in abilityParameters do
        if parameterInfo.Min ~= parameterInfo.Max then
            return true
        end
    end
    return false
end

function Abilities:GetRerollableValues(abilityName: string, parameterValues: { number }?): { number }
    local abilityInfo: AbilityInfo = Abilities:GetInfo(abilityName) or {}
    local abilityParameters = abilityInfo.Parameters or {}
    local parameterValues = parameterValues or {}
    local output = {}

    for index, value in parameterValues do
        local parameterInfo = abilityParameters[index] or {}
        if parameterInfo.Min ~= parameterInfo.Max then
            table.insert(output, value)
        end
    end
    return output
end

return Abilities
