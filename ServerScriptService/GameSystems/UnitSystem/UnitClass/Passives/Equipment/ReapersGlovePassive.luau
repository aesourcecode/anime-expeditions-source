local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")

local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

type Parameters = { read [number]: (number | false)? }

--[[
After this unit receives a negative status effect:
- This unit's next attack deals {1}% extra damage
]]

-- Stats where a higher value is worse (mirrors the UI's Constants.NegativeStats)
local HIGHER_IS_WORSE = { SPA = true }

-- A real stat buff the unit put on itself
local function isOwnStatBuff(unit: UnitClass.Class, buff: UnitClass.Buff): boolean
    if buff.Source ~= unit.ID then
        return false
    end

    local data = buff.Replica.Data
    return not data.DisplayOnly and typeof(data.Value) == "number"
end

-- Positive when this stat's buff going from one value to the other makes the unit worse
local function getWorsening(stat: string, from: number, to: number): number
    if HIGHER_IS_WORSE[stat] then
        return to - from
    end
    return from - to
end

-- A stat penalty the unit put on itself (e.g. Starrk's rhythm slowdown, Emerald Fist's
-- training weights) counts as a debuff, though it isn't flagged as one
local function isSelfPenalty(unit: UnitClass.Class, buff: UnitClass.Buff): boolean
    if not isOwnStatBuff(unit, buff) then
        return false
    end

    local data = buff.Replica.Data
    return getWorsening(data.Stat, 0, data.Value) > 0
end

return function(unit: UnitClass.Class, parameters: Parameters | false | nil, maid: Maid.Class)
    const values: Parameters = parameters or {}
    const amount = values[1]
    const damageIncrease = amount and amount / 100 or 0
    local isArmed = false
    local boostedAttackId: string? = nil

    local function arm()
        isArmed = true
    end

    maid:Add(unit:BeforeBuffReceived(function(data)
        if data.Canceled then
            return
        end

        if data.IsDebuff then
            if not data.Source or data.Source == "Game" then
                return
            end
            arm()
        elseif isSelfPenalty(unit, data.Buff) then
            arm()
        end
    end))

    -- So does one of its own buffs getting worse in place (e.g. Starrk's slowdown
    -- stacking each attack, Emerald Fist losing SPA and damage every attack in Gates 3 & 4)
    local trackedValues: { [UnitClass.Buff]: number } = {}
    local trackedMaid = Maid.new()
    maid:Add(trackedMaid)

    local function trackSelfBuff(buff: UnitClass.Buff)
        if trackedValues[buff] or not isOwnStatBuff(unit, buff) then
            return
        end
        trackedValues[buff] = buff.Replica.Data.Value

        trackedMaid[buff] = buff.Updated:Connect(function()
            local data = buff.Replica.Data
            local value = data.Value
            if typeof(value) ~= "number" then
                return
            end

            local previous = trackedValues[buff]
            trackedValues[buff] = value
            if previous and getWorsening(data.Stat, previous, value) > 0 then
                arm()
            end
        end)
        buff.Destroying:Once(function()
            trackedValues[buff] = nil
            trackedMaid[buff] = nil
        end)
    end
    maid:Add(unit.BuffReceived:Connect(trackSelfBuff :: (UnitClass.Buff, UnitClass.Class) -> ()))

    -- A penalty already on the unit when this is equipped (e.g. weights applied on
    -- placement)
    local hasPenalty = false
    for _, buff in unit.ReceivedBuffs do
        if not buff or not next(buff) then
            continue
        end
        trackSelfBuff(buff)
        hasPenalty = hasPenalty or isSelfPenalty(unit, buff)
    end
    if hasPenalty then
        arm()
    end

    maid:Add(unit.Stunned:Connect(function(stunInfo)
        if not stunInfo or not stunInfo.Source or stunInfo.Source == "Game" then
            return
        end

        arm()
    end))

    maid:Add(unit:BeforeDamageDealt(function(damageInfo)
        local attackId = damageInfo.AttackId
        if not attackId or damageInfo.AttackType ~= "Default" then
            return nil
        end

        if isArmed and attackId ~= boostedAttackId then
            isArmed = false
            boostedAttackId = attackId
        end
        if attackId ~= boostedAttackId then
            return nil
        end
        if not damageInfo.Damage or damageInfo.Damage <= 0 then
            return nil
        end

        damageInfo.Damage += damageInfo.Damage * damageIncrease
        return nil
    end))

    maid:Add(function()
        isArmed = false
        boostedAttackId = nil
    end)
end
