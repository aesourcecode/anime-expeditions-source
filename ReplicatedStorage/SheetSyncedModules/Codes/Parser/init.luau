local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Utils = require(ReplicatedStorage.Shared.Utils)

local ParseDate = require(script.ParseDate)

local function addRewardToCode(output: {}, codeName: string, reward: string, amount: number, shiny: boolean)
    if not output[codeName] or not reward or amount == nil then
        return
    end

    output[codeName].Rewards = output[codeName].Rewards or {}

    table.insert(output[codeName].Rewards, {
        Asset = reward,
        Amount = tonumber(amount) or 1,
        Shiny = shiny == true or nil
    })
end

return function(data: { [string]: {} })
    local output = {}
    local lastCode

    for _, row in data do
        local codeName = Utils:TrimString(row["Code"])
        local lvlReq = row["Level Requirement"]
        local fromDate = row["Active From"]
        local untilDate = row["Active Until"]
        local reward = row["Reward"]
        local amount = row["Amount"]
        local shiny = row["Shiny"]
        local requiredRole = row["Required Role"]

        if codeName and codeName ~= "" then
            lastCode = codeName
            output[codeName] = output[codeName] or {}

            -- fields
            local lvl = Utils:VerifyNumber(lvlReq) and lvlReq or nil
            if lvl then
                output[codeName].LevelRequirement = lvl
            end

            local fromTimestamp = ParseDate.parseUtcDateTime(fromDate)
            if fromTimestamp then
                output[codeName].ActiveFrom = fromTimestamp
            end

            local untilTimestamp = ParseDate.parseUtcDateTime(untilDate)
            if untilTimestamp then
                output[codeName].ActiveUntil = untilTimestamp
            end

            if reward then
                addRewardToCode(output, codeName, reward, amount, shiny)
            end

            if requiredRole then
                output[codeName].RequiredRole = requiredRole
            end
        else
            -- continuation for lastCode
            if lastCode and output[lastCode] and reward then
                addRewardToCode(output, lastCode, reward, amount, shiny)
            end
        end
    end

    return output
end
