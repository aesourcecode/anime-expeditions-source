local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")
local TableUtils = require(ReplicatedStorage.Shared.Utils.Table)
local Types = require(ReplicatedStorage.Shared.Types)

local BuffClass = require(ServerScriptService.GameSystems.BuffSystem.BuffClass)
local DeepFreeze = require(ServerScriptService.GameSystems.StatusEffectSystem.StatusEffectClass.DeepFreeze)
local PassiveUtils = require(ServerScriptService.GameSystems.UnitSystem.PassiveUtils)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

-- Shared by Brook's passives (not a passive itself)
local BrookKit = {}

-- Ice Hell is on an upgrade row too; $BrookPassive3's $FollowUpAttack casts it after
-- every basic attack
BrookKit.Skills = {
    IceHell = "Skill2"
}

BrookKit.Passives = {
    SeafarerQuintet = "BrookPassive1",
    EverTravellingSuperstar = "BrookPassive2",
    DeathParadeIceHell = "BrookPassive3"
}

-- The unit tag behind "$OnePieceCategory" units
BrookKit.OnePieceTag = "OnePieceCategory"
BrookKit.UnboundTrait = "Unbound"

-- Applied by $BrookPassive2 (Hero's Melody) and $BrookPassive3 (Ice Hell area)
BrookKit.DeepFreeze = "DeepFreeze"

-- Each melody's buffs carry its name as SourceText, so the unit view shows which one is
-- playing
BrookKit.Melodies = {
    Hero = "BrookMelody1",
    Brew = "BrookMelody2"
}

-- Overlapping Brooks give a unit the same buffs, so each stat gets one StackId and only
-- one counts
BrookKit.StackIds = {
    SeafarerDamage = "BrookPassive1_Damage",
    SeafarerRange = "BrookPassive1_Range",
    CaptainCritChance = "BrookPassive1_CaptainCritChance",
    CaptainCritDamage = "BrookPassive1_CaptainCritDamage",
    BrewDamage = "BrookPassive2_BrewDamage",
    BrewRange = "BrookPassive2_BrewRange",
    BrewCritChance = "BrookPassive2_BrewCritChance"
}

BrookKit.IceHellPendingKey = "BrookIceHell"

-- // Units Any player's placed units count. Clones and summoned units (e.g. Small Ghosts,
-- Shadows) do not, matching Seafarer Quintet / Brew's Melody. Expedition phantoms can't
-- be buffed either
function BrookKit.IsCountedUnit(unit: UnitClass.Class, otherUnit: UnitClass.Class): boolean
    return otherUnit ~= unit
        and PassiveUtils:IsValidUnit(otherUnit)
        and not otherUnit.IsDestroying
        and not otherUnit:IsClone()
        and not otherUnit:IsSubUnit()
end

function BrookKit.IsOnePiece(otherUnit: UnitClass.Class): boolean
    local tags = otherUnit:GetTags() :: any
    return tags ~= nil and tags[BrookKit.OnePieceTag] == true
end

function BrookKit.IsUnbound(otherUnit: UnitClass.Class): boolean
    return otherUnit:GetTrait() == BrookKit.UnboundTrait
end

-- The closest counted unit on the map that passes `filter`, within `range` when given.
-- Nil when there's none
function BrookKit.GetClosestUnit(
    unit: UnitClass.Class,
    filter: ((otherUnit: UnitClass.Class) -> boolean)?,
    range: number?
): UnitClass.Class?
    local gameClass = unit.GameClass
    if not gameClass then
        return nil
    end

    local position = unit:GetPosition()
    local closest = nil
    local closestDistance = range or math.huge

    for _, otherUnit in gameClass:GetGamePlayerUnits() do
        if not BrookKit.IsCountedUnit(unit, otherUnit) then
            continue
        end
        if filter and not filter(otherUnit) then
            continue
        end

        local distance = (otherUnit:GetPosition() - position).Magnitude
        if distance <= closestDistance then
            closest = otherUnit
            closestDistance = distance
        end
    end
    return closest
end

-- // Auras Gives every counted unit in this unit's range the buffs `getBuffs` returns for
-- it, taken back when it leaves range or `maid` is cleaned up. Returns a function that
-- re-reads `getBuffs` for every unit in range
function BrookKit.ConnectAura(
    unit: UnitClass.Class,
    maid: Maid.Class,
    sourceText: string,
    getBuffs: (otherUnit: UnitClass.Class) -> { BuffClass.Parameters }
): () -> ()
    local buffMaids: { [UnitClass.Class]: Maid.Class } = {}

    local function giveBuffs(otherUnit: UnitClass.Class)
        local buffMaid = buffMaids[otherUnit]
        buffMaid:DoCleaning()

        for _, buffParams in getBuffs(otherUnit) do
            -- A veto (e.g. a stat lock) refuses only that buff and returns nil
            local buff = unit:ApplyBuff(otherUnit, TableUtils.Merge(buffParams, { SourceText = sourceText }))
            if buff then
                buffMaid:Add(buff)
            end
        end
    end

    local function onEntered(otherUnit: UnitClass.Class)
        if buffMaids[otherUnit] or not BrookKit.IsCountedUnit(unit, otherUnit) then
            return
        end

        buffMaids[otherUnit] = Maid.new()
        giveBuffs(otherUnit)
    end

    local function onLeft(otherUnit: UnitClass.Class)
        local buffMaid = buffMaids[otherUnit]
        if not buffMaid then
            return
        end

        buffMaids[otherUnit] = nil
        buffMaid:Destroy()
    end

    local rangeMaid = PassiveUtils:ConnectUnitsInRange(unit, { IncludePhantoms = false }, onEntered, onLeft)
    if rangeMaid then
        maid:Add(rangeMaid)
    end

    maid:Add(function()
        for _, buffMaid in buffMaids do
            buffMaid:Destroy()
        end
        table.clear(buffMaids)
    end)

    return function()
        for otherUnit in buffMaids do
            giveBuffs(otherUnit)
        end
    end
end

-- // Attacks A hit from one of this unit's attacks (its basic attack or Ice Hell), not an
-- extra damage instance
function BrookKit.IsAttackHit(damageInfo: Types.DamageInfo): boolean
    return damageInfo.AttackType == "Default" or damageInfo.AttackType == "FollowUp"
end

-- // DeepFreeze
function BrookKit.GetDeepFreeze(enemy: UnitClass.Enemy): DeepFreeze.Class?
    local deepFreeze = enemy:GetStatusEffectByName(BrookKit.DeepFreeze) :: any
    if deepFreeze and next(deepFreeze) and deepFreeze.IsActive then
        return deepFreeze
    end
    return nil
end

-- Its One Piece damage bonus is {5} of $BrookPassive2, whichever passive applies it
function BrookKit.GetDeepFreezeDamage(unit: UnitClass.Class): number
    local parameters = unit:GetPassiveParameters(BrookKit.Passives.EverTravellingSuperstar) or {}
    return parameters[5] and parameters[5] / 100 or 0.2
end

-- One DeepFreeze per enemy. A frozen enemy is left as it is: only $BrookPassive3's capped
-- Extend lengthens it, so every freeze ends and goes on lockout
function BrookKit.InflictDeepFreeze(unit: UnitClass.Class, enemy: UnitClass.Enemy, duration: number)
    if BrookKit.GetDeepFreeze(enemy) then
        return
    end

    unit:ApplyStatusEffect(enemy, BrookKit.DeepFreeze, {
        Duration = duration,
        OnePieceDamage = BrookKit.GetDeepFreezeDamage(unit)
    })
end

return BrookKit
