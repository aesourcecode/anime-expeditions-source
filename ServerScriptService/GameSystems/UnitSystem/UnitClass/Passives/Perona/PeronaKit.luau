local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local GeneralUtils = require(ReplicatedStorage.Shared.Utils)
local Maid = require("@packages/Maid")

local PassiveUtils = require(ServerScriptService.GameSystems.UnitSystem.PassiveUtils)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

-- Shared by Perona's passives, equipment passive and ability (not a passive itself)
local PeronaKit = {}

PeronaKit.Passives = {
    MysteriousFoursPrincess = "PeronaPassive1",
    GhostMasquerade = "PeronaPassive2"
}
PeronaKit.PhantomNetwork = "PeronaAbility1"

-- The unit tag behind "$OnePieceCategory" units
PeronaKit.OnePieceTag = "OnePieceCategory"

-- Applied by $PeronaPassive1 when a $OnePieceCategory unit attacks
PeronaKit.Gloom = "Gloom"

-- Applied by $PeronaPassive1 when she attacks an enemy with $Gloom
PeronaKit.Possession = "Possession"

-- Small Ghosts placed by $PeronaAbility1 count as part of this unit's range, count as
-- $OnePieceCategory units and count as this unit
PeronaKit.MaxSmallGhosts = 3

-- Assets added in Studio: the Small Ghost unit (sheet row, model, SkillInfo, VFX) and the
-- summon models (ServerStorage.Assets.Enemies)
PeronaKit.SmallGhostUnit = "PeronaSmallGhost"
PeronaKit.PossessionSummonModel = "PeronaZombie"
PeronaKit.SpecialGhostModel = "PeronaSpecialGhost"

-- VFX modules under UnitVisualEffects/Perona that aren't on an upgrade row
PeronaKit.Skills = {
    -- $PeronaPassive2's Special Ghost bursting, drawn with Skill3's explosion and sound
    SpecialGhostExplosion = "SpecialGhostExplosion"
}

-- // Small Ghosts Kept on the unit (not an ability maid), so a new cast doesn't forget
-- the ones already out
function PeronaKit.GetSmallGhosts(unit: UnitClass.Class): { UnitClass.Class }
    return unit.SmallGhosts or {}
end

-- Perona herself or one of her Small Ghosts
function PeronaKit.CountsAsPerona(unit: UnitClass.Class, otherUnit: UnitClass.Class): boolean
    return otherUnit == unit or table.find(PeronaKit.GetSmallGhosts(unit), otherUnit) ~= nil
end

-- // Range: hers plus every Small Ghost's
function PeronaKit.IsEnemyInRange(unit: UnitClass.Class, enemy: UnitClass.Enemy): boolean
    if PassiveUtils:IsEnemyInRangeBounds(unit, enemy) then
        return true
    end

    for _, ghost in PeronaKit.GetSmallGhosts(unit) do
        if PassiveUtils:IsValidUnit(ghost) and PassiveUtils:IsEnemyInRangeBounds(ghost, enemy) then
            return true
        end
    end
    return false
end

-- For enemies that just died (the bounds checks need them alive): horizontal distance,
-- like zones
function PeronaKit.IsPositionInRange(unit: UnitClass.Class, cframe: CFrame): boolean
    local function isWithin(rangeUnit: UnitClass.Class): boolean
        local unitCFrame = rangeUnit:GetCFrame()
        if not unitCFrame then
            return false
        end
        return GeneralUtils:GetMagnitude(cframe, unitCFrame, true) <= (rangeUnit:GetStat("Range") or 0)
    end

    if isWithin(unit) then
        return true
    end

    for _, ghost in PeronaKit.GetSmallGhosts(unit) do
        if PassiveUtils:IsValidUnit(ghost) and isWithin(ghost) then
            return true
        end
    end
    return false
end

-- // Gloom
export type GloomValues = {
    Duration: number,
    ImmobilizeDuration: number
}

-- Standard apply rules: an enemy that already has one (MaxInstances) or is on its
-- cooldown isn't Gloomed again, so each one lasts exactly its duration
function PeronaKit.InflictGloom(unit: UnitClass.Class, enemy: UnitClass.Enemy, values: GloomValues)
    unit:ApplyStatusEffect(enemy, PeronaKit.Gloom, {
        Duration = values.Duration,
        ImmobilizeDuration = values.ImmobilizeDuration
    })
end

-- // Attacks by any unit
type AttackListener = (attacker: UnitClass.Class, damageInfo: any) -> ()

type AttackTracking = {
    -- In the order the Peronas started listening
    Listeners: { AttackListener },
    Maid: Maid.Class
}

-- One hook per unit in the game however many Peronas listen, from the first one's passive
-- to the last's
local attackTrackingByGame: { [any]: AttackTracking } = {}

local function trackAttacks(gameClass): AttackTracking
    local listeners: { AttackListener } = {}
    local maid = Maid.new()

    local function trackUnit(otherUnit: UnitClass.Class)
        if not otherUnit or not next(otherUnit) or maid[otherUnit :: {}] then
            return
        end

        local unitMaid = Maid.new()
        maid[otherUnit :: {}] = unitMaid

        unitMaid:Add(PassiveUtils:ConnectAttack(otherUnit, "Default", function(damageInfo)
            -- A snapshot, in case a listener's passive is removed mid-hit
            for _, listener in table.clone(listeners) do
                local success, result = pcall(listener, otherUnit, damageInfo)
                if not success then
                    warn(result)
                end
            end
        end))
        unitMaid:Add(otherUnit.Destroying:Once(function()
            maid[otherUnit :: {}] = nil
        end))
    end

    for _, otherUnit in gameClass:GetGamePlayerUnits() do
        trackUnit(otherUnit)
    end
    maid:Add(gameClass.UnitAdded:Connect(trackUnit))
    maid:Add(gameClass.UnitRemoved:Connect(function(otherUnit)
        maid[otherUnit :: {}] = nil
    end))

    return { Listeners = listeners, Maid = maid }
end

-- Calls `callback(attacker, damageInfo)` for every basic-attack hit by any unit in the
-- game (Small Ghosts included), until `maid` is cleaned up
function PeronaKit.ConnectAnyAttack(unit: UnitClass.Class, maid: Maid.Class, callback: AttackListener)
    local gameClass = unit.GameClass
    if not gameClass then
        return
    end

    local tracking = attackTrackingByGame[gameClass]
    if not tracking then
        tracking = trackAttacks(gameClass)
        attackTrackingByGame[gameClass] = tracking
    end
    table.insert(tracking.Listeners, callback)

    maid:Add(function()
        PassiveUtils:RemoveFromArray(tracking.Listeners, callback)
        if #tracking.Listeners > 0 then
            return
        end

        if attackTrackingByGame[gameClass] == tracking then
            attackTrackingByGame[gameClass] = nil
        end
        tracking.Maid:Destroy()
    end)
end

return PeronaKit
