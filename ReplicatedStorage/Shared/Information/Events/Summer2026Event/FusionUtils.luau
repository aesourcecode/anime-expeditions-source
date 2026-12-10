local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Information = require(ReplicatedStorage.Shared.Information)
local UnitUtils = require(ReplicatedStorage.Shared.UnitUtils)
local FusionInfo = require(script.Parent.FusionInfo)

export type MergeUnit = {
    ID: string,
    GetUnitName: (self: any) -> string,
    GetCFrame: (self: any) -> CFrame,
    GetStat: (self: any, statName: string) -> number?,
    GetAttribute: (self: any, attributeName: string) -> any?,
    IsLocked: (self: any) -> boolean,
    IsClone: (self: any) -> boolean
}

export type MergeCandidateResult = {
    CanMerge: boolean,
    Reason: string?,
    PartnerIds: { string }?
}

-- leeway so borderline "exactly at range" placements still count.
local RangeLeeway = 0.01

local function getFusionStar(unit: MergeUnit): number
    return unit:GetAttribute("FusionStar") or 1
end

-- ignore Y so height differences don't block merges.
local function getHorizontalDistance(unitA: MergeUnit, unitB: MergeUnit): number
    local positionA = unitA:GetCFrame().Position
    local positionB = unitB:GetCFrame().Position
    local delta = Vector3.new(positionA.X, 0, positionA.Z) - Vector3.new(positionB.X, 0, positionB.Z)
    return delta.Magnitude
end

local FusionUtils = {}

function FusionUtils.IsRarityEligible(rarity: string): boolean
    return FusionInfo.EligibleRarities[rarity] == true
end

-- farms / buffers are out. everything else needs Mythic+.
function FusionUtils.IsUnitEligible(unitName: string): boolean
    if UnitUtils:IsUnitNameSupport(unitName) then
        return false
    end

    local unitInfo = Information:GetAsset(unitName)
    if not unitInfo then
        return false
    end

    return FusionUtils.IsRarityEligible(unitInfo.Rarity)
end

-- each unit has to be inside the other's Range, not a shared radius.
function FusionUtils.AreUnitsInMergeRange(unitA: MergeUnit, unitB: MergeUnit): boolean
    local distance = getHorizontalDistance(unitA, unitB)
    local rangeA = unitA:GetStat("Range") or 0
    local rangeB = unitB:GetStat("Range") or 0
    return distance <= rangeA + RangeLeeway and distance <= rangeB + RangeLeeway
end

function FusionUtils.AreAllUnitsInMergeRange(units: { MergeUnit }): boolean
    for firstIndex = 1, #units do
        for secondIndex = firstIndex + 1, #units do
            if not FusionUtils.AreUnitsInMergeRange(units[firstIndex], units[secondIndex]) then
                return false
            end
        end
    end
    return true
end

-- picks partners for the selected host. closest matching copies win if there's extras.
function FusionUtils.GetMergeCandidates(gameUnits: { [string]: MergeUnit }, hostUnit: MergeUnit): MergeCandidateResult
    if hostUnit:IsClone() then
        return { CanMerge = false, Reason = "Clones cannot merge." }
    end
    if hostUnit:IsLocked() then
        return { CanMerge = false, Reason = "This unit is locked." }
    end

    local hostStar = getFusionStar(hostUnit)
    if hostStar >= FusionInfo.MaxStar then
        return { CanMerge = false, Reason = "This unit is already max star." }
    end

    if not FusionUtils.IsUnitEligible(hostUnit:GetUnitName()) then
        return { CanMerge = false, Reason = "This unit cannot be merged." }
    end

    local hostPosition = hostUnit:GetCFrame().Position
    local hostXY = Vector3.new(hostPosition.X, 0, hostPosition.Z)
    local matchingUnits = {}

    for _, unit in gameUnits do
        if unit.ID == hostUnit.ID then
            continue
        end
        -- same name + same star, unlocked, in host range.
        if unit:IsClone() or unit:IsLocked() then
            continue
        end
        if unit:GetUnitName() ~= hostUnit:GetUnitName() then
            continue
        end
        if getFusionStar(unit) ~= hostStar then
            continue
        end
        if not FusionUtils.AreUnitsInMergeRange(hostUnit, unit) then
            continue
        end

        local unitPosition = unit:GetCFrame().Position
        local unitXY = Vector3.new(unitPosition.X, 0, unitPosition.Z)
        table.insert(matchingUnits, {
            Unit = unit,
            Distance = (hostXY - unitXY).Magnitude
        })
    end

    -- prefer the closest duplicates when more than we need are available.
    table.sort(matchingUnits, function(leftEntry, rightEntry)
        return leftEntry.Distance < rightEntry.Distance
    end)

    -- need 2 partners (host + 2 = 3 total).
    if #matchingUnits < FusionInfo.RequiredDuplicates then
        return {
            CanMerge = false,
            Reason = `Need {FusionInfo.RequiredDuplicates} matching units in range.`
        }
    end

    local partnerIds = {}
    for index = 1, FusionInfo.RequiredDuplicates do
        partnerIds[index] = matchingUnits[index].Unit.ID
    end

    -- host being in range of each partner isn't enough; partners also need to reach each
    -- other.
    local mergeGroup = { hostUnit }
    for _, partnerId in partnerIds do
        table.insert(mergeGroup, gameUnits[partnerId])
    end

    if not FusionUtils.AreAllUnitsInMergeRange(mergeGroup) then
        return { CanMerge = false, Reason = "All merge units must be in range of each other." }
    end

    return {
        CanMerge = true,
        PartnerIds = partnerIds
    }
end

return FusionUtils
