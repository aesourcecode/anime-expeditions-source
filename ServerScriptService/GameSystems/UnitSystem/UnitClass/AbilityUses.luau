local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Abilities = require(ReplicatedStorage.Shared.Information.Abilities)

local AbilityUses = {}

export type UsesType = "Local" | "PerPlayer" | "Global"

-- Shared pools (Uses Type PerPlayer / Global): [GamePlayerClass or GameClass] = { [abilityName]:
-- remaining }. Every unit with the ability mirrors its pool in its replica's AbilityUses,
-- which the UI reads, so selling and placing again can't refill it
local sharedPools = setmetatable({}, { __mode = "k" })

function AbilityUses.GetMaximum(abilityName: string): number?
    local info = Abilities:GetInfo(abilityName)
    if not info then
        return nil
    end

    local maximum = info.Uses
    if maximum == nil then
        return nil
    end
    if type(maximum) ~= "number" or maximum ~= maximum or maximum == math.huge then
        return 0
    end
    return math.max(0, math.floor(maximum))
end

function AbilityUses.GetType(abilityName: string): UsesType
    local info = Abilities:GetInfo(abilityName)
    local usesType = info and info.UsesType
    if usesType == "PerPlayer" or usesType == "Global" then
        return usesType
    end
    return "Local"
end

-- The game player classes whose units share the pool, or nil for Local (or a unit outside
-- a game)
local function getSharingGamePlayers(unit, abilityName: string): { any }?
    local usesType = AbilityUses.GetType(abilityName)
    if usesType == "PerPlayer" then
        return if unit.GamePlayerClass then { unit.GamePlayerClass } else nil
    elseif usesType == "Global" then
        return unit.GameClass and unit.GameClass.GamePlayers
    end
    return nil
end

local function getPoolHolder(unit, abilityName: string): any?
    local usesType = AbilityUses.GetType(abilityName)
    if usesType == "PerPlayer" then
        return unit.GamePlayerClass
    elseif usesType == "Global" then
        return unit.GameClass
    end
    return nil
end

local function setReplicaUses(unit, abilityName: string, remaining: number)
    if not unit.Replica or not next(unit.Replica) then
        return
    end
    if not unit.Replica.Data.AbilityUses then
        unit.Replica:Set({ "AbilityUses" }, {})
    end
    if unit.Replica.Data.AbilityUses[abilityName] ~= remaining then
        unit.Replica:Set({ "AbilityUses", abilityName }, remaining)
    end
end

local function mirrorToSharingUnits(gamePlayers: { any }, abilityName: string, remaining: number)
    for _, gamePlayer in gamePlayers do
        for _, otherUnit in gamePlayer:GetUnits() do
            if not next(otherUnit) or not otherUnit:HasAbility(abilityName) then
                continue
            end
            setReplicaUses(otherUnit, abilityName, remaining)
        end
    end
end

-- A restart or the next match starts every pool full, like cooldowns
-- (CooldownClass.Apply)
local function getPool(unit, holder: any, gamePlayers: { any }): { [string]: number }
    local pool = sharedPools[holder]
    if pool then
        return pool
    end

    pool = {}
    sharedPools[holder] = pool

    local gameClass = unit.GameClass
    if gameClass and gameClass.GameStarted then
        gameClass.GameStarted:Once(function()
            if sharedPools[holder] ~= pool then
                return
            end
            sharedPools[holder] = nil

            for abilityName in pool do
                local maximum = AbilityUses.GetMaximum(abilityName)
                if maximum then
                    mirrorToSharingUnits(gamePlayers, abilityName, maximum)
                end
            end
        end)
    end
    return pool
end

function AbilityUses.Get(unit, abilityName: string): number?
    local maximum = AbilityUses.GetMaximum(abilityName)
    if maximum == nil then
        return nil
    end

    local remaining = nil
    local holder = getPoolHolder(unit, abilityName)
    if holder then
        local pool = sharedPools[holder]
        remaining = pool and pool[abilityName]
    else
        local uses = unit.Replica.Data.AbilityUses
        remaining = uses and uses[abilityName]
    end
    return math.clamp(if remaining == nil then maximum else remaining, 0, maximum)
end

function AbilityUses.Set(unit, abilityName: string, remaining: number): number?
    local maximum = AbilityUses.GetMaximum(abilityName)
    if maximum == nil then
        return nil
    end

    remaining = math.clamp(math.floor(remaining), 0, maximum)

    local holder = getPoolHolder(unit, abilityName)
    local gamePlayers = getSharingGamePlayers(unit, abilityName)
    if not holder or not gamePlayers then
        setReplicaUses(unit, abilityName, remaining)
        return remaining
    end

    local pool = getPool(unit, holder, gamePlayers)
    pool[abilityName] = remaining
    mirrorToSharingUnits(gamePlayers, abilityName, remaining)
    -- In case it isn't in its player's units yet (e.g. still being placed)
    setReplicaUses(unit, abilityName, remaining)
    return remaining
end

-- Shows the unit its uses: its own, or the shared pool as it stands (so a unit placed
-- after the pool ran out starts out of uses)
function AbilityUses.Initialize(unit, abilityName: string)
    local remaining = AbilityUses.Get(unit, abilityName)
    if remaining ~= nil then
        setReplicaUses(unit, abilityName, remaining)
    end
end

-- Reserve before running the ability, which may yield for player input.
function AbilityUses.Consume(unit, abilityName: string): boolean
    local remaining = AbilityUses.Get(unit, abilityName)
    if remaining == nil then
        return true
    end
    if remaining <= 0 then
        return false
    end

    AbilityUses.Set(unit, abilityName, remaining - 1)
    return true
end

-- Nil amount refills to the sheet maximum; returns the number actually restored.
function AbilityUses.Restore(unit, abilityName: string, amount: number?): number
    local remaining = AbilityUses.Get(unit, abilityName)
    local maximum = AbilityUses.GetMaximum(abilityName)
    if remaining == nil or maximum == nil then
        return 0
    end

    amount = if amount == nil then maximum else amount
    if type(amount) ~= "number" or amount ~= amount or math.abs(amount) == math.huge then
        return 0
    end
    local restored = math.min(maximum - remaining, math.max(0, math.floor(amount)))
    if restored > 0 then
        AbilityUses.Set(unit, abilityName, remaining + restored)
    end
    return restored
end

return AbilityUses
