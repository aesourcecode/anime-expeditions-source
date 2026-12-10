local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")

local BrookKit = require(script.Parent.BrookKit)
local PassiveUtils = require(ServerScriptService.GameSystems.UnitSystem.PassiveUtils)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

--[[
Seafarer Quintet: To units in range with the $Unbound trait:
- +{1}% Damage
- +{2}% Range To units in range without the $Unbound trait:
- +{3}% Damage
- +{4}% Range

The first $OnePieceCategory unit placed in this unit's range is designated as the
$BrookCaptain The $BrookCaptain gains:
- +{5}% Critical Chance
- +{6}% Critical Damage If the $BrookCaptain is removed from the map:
- Designate the closest $OnePieceCategory unit as the $BrookCaptain

Any player's units count (see BrookKit.IsCountedUnit). A unit in range of two Brooks gets
each buff once.

One rule picks the $BrookCaptain whenever there's none: the closest $OnePieceCategory unit
in range, or if there's none, the next one to come into range. It stays the $BrookCaptain
until it's removed from the map, even if it leaves range, and is kept when this passive is
re-added (passives disabled then enabled).

$BrookEquipmentPassive1 is this same module
]]

-- [unit] = its Captain, so re-adding the passive doesn't pick a new one
local captainsByUnit = setmetatable({}, { __mode = "k" })

return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    local parameters = parameters or {}
    local unboundDamage = parameters[1] and parameters[1] / 100 or 0.05
    local unboundRange = parameters[2] and parameters[2] / 100 or 0.05
    local damage = parameters[3] and parameters[3] / 100 or 0.15
    local range = parameters[4] and parameters[4] / 100 or 0.15
    local captainCritChance = parameters[5] or 15
    local captainCritDamage = parameters[6] or 20

    local sourceText = "$" .. (parameters.Passive or script.Name)

    -- // Aura
    BrookKit.ConnectAura(unit, maid, sourceText, function(otherUnit)
        local isUnbound = BrookKit.IsUnbound(otherUnit)
        return {
            {
                Stat = "Damage",
                Type = "Multiply",
                Value = if isUnbound then unboundDamage else damage,
                StackId = BrookKit.StackIds.SeafarerDamage
            },
            {
                Stat = "Range",
                Type = "Multiply",
                Value = if isUnbound then unboundRange else range,
                StackId = BrookKit.StackIds.SeafarerRange
            }
        }
    end)

    -- // Captain
    local captainMaid = Maid.new()
    maid:Add(captainMaid)

    local function isCandidate(otherUnit: UnitClass.Class): boolean
        return BrookKit.IsCountedUnit(unit, otherUnit) and BrookKit.IsOnePiece(otherUnit)
    end

    local function getCaptain(): UnitClass.Class?
        local captain = captainsByUnit[unit]
        return if captain and isCandidate(captain) then captain else nil
    end

    local function getClosestCandidate(): UnitClass.Class?
        return BrookKit.GetClosestUnit(unit, isCandidate, unit:GetStat("Range"))
    end

    local function designate(captain: UnitClass.Class?)
        captainMaid:DoCleaning()
        captainsByUnit[unit] = captain
        if not captain then
            return
        end

        for _, buffParams in
            {
                { Stat = "CritChance", Value = captainCritChance, StackId = BrookKit.StackIds.CaptainCritChance },
                { Stat = "CritDamage", Value = captainCritDamage, StackId = BrookKit.StackIds.CaptainCritDamage }
            }
        do
            local buff = unit:ApplyBuff(captain, {
                Stat = buffParams.Stat,
                Type = "Add",
                Value = buffParams.Value,
                StackId = buffParams.StackId,
                SourceText = sourceText
            })
            if buff then
                captainMaid:Add(buff)
            end
        end

        -- Removed from the map (it's already IsDestroying, so it can't be picked again).
        -- Deferred so that clearing the whole map doesn't designate each unit in turn as
        -- the ones before it go
        captainMaid:Add(captain.Destroying:Once(function()
            maid.CaptainRepick = task.defer(function()
                if getCaptain() then
                    return
                end
                designate(getClosestCandidate())
            end)
        end))
    end

    designate(getCaptain() or getClosestCandidate())

    -- While there's no Captain, the next One Piece unit to come into range becomes it
    local rangeMaid = PassiveUtils:ConnectUnitsInRange(unit, { IncludePhantoms = false }, function(otherUnit)
        if getCaptain() or not isCandidate(otherUnit) then
            return
        end
        designate(otherUnit)
    end)
    if rangeMaid then
        maid:Add(rangeMaid)
    end
end
