--[[

TournamentsCore

Implements tournament season rules while keeping child-module discovery on the public
Tournaments module. Aggregate data is resolved only for methods that consume it.

--]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
const Resolver = require("./Resolver")
const publicModule = ReplicatedStorage.Shared.Information:WaitForChild("Tournaments")

local Tournaments = {}

function Tournaments:GetTournamentModule(tournamentId): {}?
    if tournamentId and publicModule:FindFirstChild(tournamentId) then
        return require(publicModule[tournamentId])
    end
end

function Tournaments:GetSeasonDisplayName(tournamentInfo: {}, season: number): number | string
    local tournament = Tournaments:GetTournamentModule(tournamentInfo.Identifier)
    if tournament and tournament.GetSeasonDisplayName then
        return tournament:GetSeasonDisplayName(tournamentInfo, season)
    end
    return season
end

function Tournaments:Seasonal(reward: {}, season: number): {}?
    local index = ((season - 1) % #reward.Seasonal) + 1
    return reward.Seasonal[index]
end

function Tournaments:GetSeasonMaps(seasonMaps: { [number]: {} }, seasonNum: number): {}?
    if not seasonMaps then
        return nil
    end

    if seasonMaps[seasonNum] then
        return seasonMaps[seasonNum]
    end

    local latestSeason = nil
    for definedSeason in seasonMaps do
        if definedSeason <= seasonNum and (not latestSeason or definedSeason > latestSeason) then
            latestSeason = definedSeason
        end
    end

    return latestSeason and seasonMaps[latestSeason]
end

-- Return's latest season rewards
function Tournaments:GetSeasonRewards(tournamentInfo: {}, seasonNum: number): ({}, number)
    local key = `S{seasonNum}`
    local rewards
    local latestSeason = 1

    local seasonMaps = tournamentInfo.SeasonMaps

    local function resolveReward(reward: {}, season: number): {}?
        if reward.Seasonal then
            reward = self:Seasonal(reward, season)
        end
        if reward.Data and reward.Data.Season then
            reward = table.clone(reward)
            reward.Data = table.clone(reward.Data)
            if reward.Data.Map ~= true then
                reward.Data.Map = reward.Data.Map and tournamentInfo.MapName or nil
            end
            reward.Data.Season = season or 1
        end
        return reward
    end

    local function resolveRewards(rewards: {}, season: number): {}
        local resolved = {}
        for _, reward in rewards do
            local result = resolveReward(reward, season)
            if result then
                table.insert(resolved, result)
            end
        end
        return resolved
    end

    if tournamentInfo.Rewards[key] then
        rewards = tournamentInfo.Rewards[key].Rewards
        latestSeason = seasonNum
    else
        for name in tournamentInfo.Rewards do
            local fileSeasonNum = tonumber(name:match("S(%d+)"))
            if fileSeasonNum and fileSeasonNum <= seasonNum and fileSeasonNum > latestSeason then
                latestSeason = fileSeasonNum
            end
        end
        if not tournamentInfo.Rewards[`S{latestSeason}`] then
            return nil
        end
        rewards = tournamentInfo.Rewards[`S{latestSeason}`].Rewards
    end

    if not rewards then
        return nil
    end

    local resolved = {}
    for tierName, tierList in rewards do
        resolved[tierName] = {}
        for _, tier in tierList do
            local newTier = table.clone(tier)
            newTier.Rewards = tier.Rewards and resolveRewards(tier.Rewards, seasonNum) or {}
            table.insert(resolved[tierName], newTier)
        end
    end

    return { Rewards = resolved }, latestSeason
end

-- Resistances, Modifiers

function Tournaments:IsTraitless(season: number): boolean
    return season % 2 ~= 0
end

function Tournaments:GetModifierValue_Resistance(seed: number): number
    local random = Random.new(seed)
    return random:NextInteger(80, 120)
end

function Tournaments:GetModifierValue_UpgradeCap(seed: number): number
    local random = Random.new(seed)
    return random:NextInteger(20, 30)
end

function Tournaments:GetModifierValue_Mirror(seed: number): number
    local random = Random.new(seed)
    local resistances = {}
    for i = 1, 2 do
        table.insert(resistances, random:NextInteger(50, 75))
    end
    return resistances
end

function Tournaments:ComputeResistances(tournamentInfo, seed)
    if tournamentInfo.Resistances then
        return tournamentInfo.Resistances
    end

    const Information = Resolver.get()
    local params = tournamentInfo.Info
    local random = Random.new(seed)
    local elements, usedElements = {}, { "Farm", "Neutral" }

    for i = 1, 4 do
        local isDebuff = (i <= 2)
        local isSecondary = (i % 2 == 0)
        local range = isSecondary and (isDebuff and params.DebuffRanges[2] or params.BuffRanges[2])
            or (isDebuff and params.DebuffRanges[1] or params.BuffRanges[1])
        local percentage = random:NextInteger(range.Min, range.Max)
        local randomElement = Information.Elements:GetRandomElement(nil, usedElements, nil, random)
        table.insert(usedElements, randomElement)
        elements[randomElement] = percentage
    end

    return elements
end

function Tournaments:ComputeModifiers(tournamentInfo, seed, prevSeed)
    if tournamentInfo.Modifiers then
        return tournamentInfo.Modifiers
    end

    const Information = Resolver.get()
    local params = tournamentInfo.Info
    local prevSeed = prevSeed or tournamentInfo.PrevSeed or (seed - 1)
    local allModifiers = { "Resistance", "NoFarms", "UpgradeCap", "ShortRange", "Speedy", "BossWaves" }
    local totalModifiers = #allModifiers

    local random = Random.new(seed)
    local prevRandom = Random.new(prevSeed)

    local prevSet = {}
    local tempModifiers = table.clone(allModifiers)
    for i = 1, math.min(params.ModifierCount, totalModifiers) do
        local index = prevRandom:NextInteger(1, #tempModifiers)
        local modifier = table.remove(tempModifiers, index)
        prevSet[modifier] = true
    end

    local output = {}
    local pickedModifiers = {}
    local available = table.clone(allModifiers)

    for i = 1, math.min(params.ModifierCount, totalModifiers) do
        if #available <= 0 then
            break
        end

        local index = random:NextInteger(1, #available)
        local modifier = available[index]

        local rerollCount = 0
        while prevSet[modifier] and rerollCount < 5 do
            index = random:NextInteger(1, #available)
            modifier = available[index]
            rerollCount += 1
        end

        table.insert(pickedModifiers, modifier)
        table.remove(available, index)
        available = Information.GameModifiers:FilterExclusive(pickedModifiers, available)

        local modifierValue
        local valueGetter = `GetModifierValue_{modifier}`
        if self[valueGetter] then
            modifierValue = self[valueGetter](self, seed)
        else
            modifierValue = Information.GameModifiers.List[modifier].DefaultValue or true
        end
        output[modifier] = modifierValue
    end

    local isTraitless = tournamentInfo.IsTraitless
    if isTraitless == nil then
        isTraitless = self:IsTraitless(tournamentInfo.Season)
    end

    if isTraitless then
        output["Traitless"] = true
    end

    print("modifiers", output)
    return output
end

function Tournaments:GetBracketSeed(bracketName: string, season: number, tournamentSeed: number?): number
    local hash = 0
    for i = 1, #bracketName do
        hash = hash + string.byte(bracketName, i) * i
    end
    return hash + season + (tournamentSeed or 0)
end

function Tournaments:GetRandomMapFromSeed(
    season: number,
    floor: number?,
    orderedMapType: string?,
    blacklistedMaps: { string }?
)
    const Information = Resolver.get()
    local allMaps = Information.Maps:GetOrderedMaps(orderedMapType or "Infinite")
    for _, mapName in blacklistedMaps or {} do
        local index = table.find(allMaps, mapName)
        if index then
            table.remove(allMaps, index)
        end
    end

    local mapCount = #allMaps
    assert(mapCount > 0, "No eligible tournament maps remain after filtering.")
    if mapCount == 1 then
        return allMaps[1]
    end

    local function getIndex(f)
        local seed = season * 1000 + f
        local random = Random.new(seed)
        local index = random:NextInteger(1, mapCount)

        if f > 1 then
            local prevIndex = getIndex(f - 1)
            while index == prevIndex do
                index = (index % mapCount) + 1
            end
        end

        return index
    end

    local floor = floor or 1
    return allMaps[getIndex(floor)]
end

function Tournaments:GetRandomActFromSeed(season: number, floor: number, actProgression: { string }): string?
    local count = #actProgression
    if count == 0 then
        return nil
    end
    local random = Random.new((season * 1000 + floor) * 31 + 17)
    return actProgression[random:NextInteger(1, count)]
end

--[[
    Get bracket name from numbers
    1 will return AA and itll do some algorithm that supports enough combinations
]]

local ALPHABET = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz"
local BASE = #ALPHABET
local CHAR_TO_INDEX = {}
for i = 1, #ALPHABET do
    CHAR_TO_INDEX[string.sub(ALPHABET, i, i)] = i - 1
end

local function encodeFixedBase(index: number, length: number): string
    -- encodes 0 <= index < BASE^length into exactly `length` chars
    local chars = table.create(length)

    for i = length, 1, -1 do
        local digit = index % BASE
        index = math.floor(index / BASE)

        chars[i] = string.sub(ALPHABET, digit + 1, digit + 1)
    end

    return table.concat(chars)
end

function Tournaments:GetBracketDisplayName(bracketNum: number): string
    bracketNum = math.max(1, math.floor(bracketNum))

    local index = bracketNum - 1 -- 0-based
    local twoLetterCapacity = BASE ^ 2 -- 2704

    if index < twoLetterCapacity then
        return encodeFixedBase(index, 2)
    else
        index -= twoLetterCapacity
        return encodeFixedBase(index, 3)
    end
end

function Tournaments:GetBracketNumberFromDisplayName(name: string): number?
    local length = #name
    if length ~= 2 and length ~= 3 then
        return nil -- invalid length
    end

    local index = 0
    for i = 1, length do
        local char = string.sub(name, i, i)
        local digit = CHAR_TO_INDEX[char]
        if not digit and digit ~= 0 then
            return nil -- invalid character
        end
        index = index * BASE + digit
    end

    if length == 2 then
        return index + 1
    else
        return index + BASE ^ 2 + 1
    end
end

return Tournaments
