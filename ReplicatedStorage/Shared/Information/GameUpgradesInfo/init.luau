local GameUpgradesInfo = {}

GameUpgradesInfo.Cards = require(script.Cards)
GameUpgradesInfo.CardSets = require(script.CardSets)
GameUpgradesInfo.CardSetBonuses = require(script.CardSetBonuses)

function GameUpgradesInfo:GetCard(key: string)
    local output = GameUpgradesInfo.Cards[key]
    if not output then
        warn(`Could not find card with key: {key}`)
        return
    end
    return output
end

function GameUpgradesInfo:GetSet(key: string)
    local output = GameUpgradesInfo.CardSets[key]
    if not output then
        warn(`Could not find set with key: {key}`)
        return
    end
    return output
end

function GameUpgradesInfo:GetBonus(key: string?)
    local output = GameUpgradesInfo.CardSetBonuses[key]
    if not output then
        warn(`Could not find bonus with key: {key}`)
        return
    end
    return output
end

-- Count the number of cards
function GameUpgradesInfo:GetCardsAmount(owned: { string }): { [string]: {} }
    local output = {}
    for _, key in owned do
        output[key] = (output[key] or 0) + 1
    end
    return output
end

-- Count the number of cards per set
function GameUpgradesInfo:GetSetsAmount(owned: { string }): { [string]: {} }
    local output = {}
    for _, key in owned do
        local info = GameUpgradesInfo.Cards[key]
        if not info then
            continue
        end
        for _, set in info.Sets or {} do
            output[set] = (output[set] or 0) + 1
        end
    end
    return output
end

-- Return's if the bonusKey is unlocked via cards
function GameUpgradesInfo:IsBonusUnlocked(bonusKey: string, owned: { string }): boolean
    local bonusInfo = GameUpgradesInfo.CardSetBonuses[bonusKey]
    if not bonusInfo then
        return false
    end

    if bonusInfo.RequiredCards then
        -- Every specific card must be owned
        local cardAmounts = GameUpgradesInfo:GetCardsAmount(owned)
        for _, requiredKey in bonusInfo.RequiredCards do
            if not cardAmounts[requiredKey] or cardAmounts[requiredKey] < 1 then
                return false
            end
        end
    end

    if bonusInfo.RequiredSet then
        local setCounts = GameUpgradesInfo:GetSetsAmount(owned)
        local required = bonusInfo.RequiredAmount or 1
        if (setCounts[bonusInfo.RequiredSet] or 0) < required then
            return false
        end
    end

    return true
end

-- Returns all bonus keys that are currently unlocked
function GameUpgradesInfo:GetUnlockedSetBonuses(owned: { string }, allowedBonuses: { string }?): { string }
    local output = {}
    for bonusKey in GameUpgradesInfo.CardSetBonuses do
        if allowedBonuses and not table.find(allowedBonuses, bonusKey) then
            continue
        end
        if GameUpgradesInfo:IsBonusUnlocked(bonusKey, owned) then
            table.insert(output, bonusKey)
        end
    end
    return output
end

-- Returns newly unlocked bonuses after adding a single card key
function GameUpgradesInfo:GetNewBonuses(
    ownedBefore: { string },
    newKey: string,
    allowedBonuses: { string }?
): { string }
    local ownedAfter = table.clone(ownedBefore)

    if not table.find(ownedAfter, newKey) then
        table.insert(ownedAfter, newKey)
    end

    local before = {}
    for _, key in GameUpgradesInfo:GetUnlockedSetBonuses(ownedBefore, allowedBonuses) do
        before[key] = true
    end
    local output = {}
    for _, bonusKey in GameUpgradesInfo:GetUnlockedSetBonuses(ownedAfter, allowedBonuses) do
        if not before[bonusKey] then
            table.insert(output, bonusKey)
        end
    end
    return output
end

-- Returns total value of a given modifier across all owned cards
function GameUpgradesInfo:GetStatTotal(owned: { string }, statName: string): number
    local total = 0
    for _, key in owned do
        local info = GameUpgradesInfo.Cards[key]
        if not info then
            continue
        end
        if info.Stat ~= statName then
            continue
        end
        total += info.Value or 0
    end
    return total
end

-- Returns all cards belonging to a specific set from the owned list
function GameUpgradesInfo:GetCardsBySet(owned: { string }, set: string): { string }
    local output = {}
    for _, key in owned do
        local info = GameUpgradesInfo.Cards[key]
        if not info then
            continue
        end

        if table.find(info.Sets or {}, set) then
            table.insert(output, key)
        end
    end
    return output
end

-- All set bonuses belonging to a specific set, in dictionary format Returns: { [BonusKey:
-- string]: RequiredAmount: number }
function GameUpgradesInfo:GetSetBonuses(set: string): { [string]: number }
    local output = {}
    for bonusKey, bonusInfo in GameUpgradesInfo.CardSetBonuses do
        if bonusInfo.RequiredSet ~= set then
            continue
        end
        output[bonusKey] = bonusInfo.RequiredAmount or 1
    end
    return output
end

-- First bonus key and required card amount of the specified set Returns: BonusKey:
-- string, RequiredAmount: number
function GameUpgradesInfo:GetFirstSetBonus(set: string): { string }
    local setBonuses = GameUpgradesInfo:GetSetBonuses(set)
    local amount, output = math.huge, nil

    for bonusKey, requiredAmount in setBonuses do
        if requiredAmount < amount then
            amount, output = requiredAmount, bonusKey
        end
    end
    return output, amount
end

-- How far a set is toward its next bonus threshold Returns: current count, next
-- threshold, bonus key for that threshold (or nil if maxed)
function GameUpgradesInfo:GetSetData(set: string, cardCount: number)
    local setBonuses = GameUpgradesInfo:GetSetBonuses(set)
    local currentThreshold, nextThreshold = -math.huge, math.huge
    local currentBonusKey, nextBonusKey = nil, nil

    for bonusKey, requiredAmount in setBonuses do
        if requiredAmount > currentThreshold and cardCount >= requiredAmount then
            currentThreshold, currentBonusKey = requiredAmount, bonusKey
        end
    end
    for bonusKey, requiredAmount in setBonuses do
        if bonusKey == currentBonusKey then
            continue
        end

        if requiredAmount < nextThreshold and requiredAmount >= cardCount then
            nextThreshold, nextBonusKey = requiredAmount, bonusKey
        end
    end

    if not math.isfinite(nextThreshold) then
        nextThreshold = if math.isfinite(currentThreshold) then currentThreshold else cardCount
    end
    if not math.isfinite(currentThreshold) then
        currentThreshold = 0
    end

    print(cardCount, currentThreshold, nextThreshold, nextBonusKey, currentBonusKey)

    return {
        CardCount = cardCount,
        CurrentThreshold = currentThreshold,
        NextThreshold = nextThreshold,
        NextBonusKey = nextBonusKey,
        CurrentBonusKey = currentBonusKey
    }
end

return GameUpgradesInfo
