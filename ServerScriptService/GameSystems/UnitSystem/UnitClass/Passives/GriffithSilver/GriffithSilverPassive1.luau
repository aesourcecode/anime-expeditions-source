local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Information = require(ReplicatedStorage.Shared.Information)
local Maid = require("@packages/Maid")
local UnitUtils = require(ReplicatedStorage.Shared.UnitUtils)

local SharedBuffClass = require(ServerScriptService.GameSystems.BuffSystem.SharedBuffClass)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

--[[
On Placement:
- Increase all players' units' base damage by {1}% (+{2}% per upgrade)
- Increase all players' $Physical $Archetype units' damage by {3}% (+{4}% per upgrade)
- Increase all players' $Magical $Archetype units' damage by {5}% (+{6}% per upgrade)

The player's most equipped $Archetype gains an additional {7}% damage. $Buffs from
$GriffithSilverPassive1 do not stack.
]]

local SharedDamageKey = "GriffithSilverPassive1_Damage"

return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    local parameters = parameters or {}
    local gameClass = unit.GameClass
    local gamePlayer = unit.GamePlayerClass
    local targetRecords = {}

    local majorityIncrease = parameters[7] or 10

    unit.SilverP1Buffed = unit.SilverP1Buffed or {}

    if not gameClass or not gamePlayer then
        return
    end

    local function getScaledRaw(baseIndex: number, perUpgradeIndex: number, fallback: number): number
        local base = unit:GetPassiveValue(parameters, baseIndex, false, fallback)
        local perUpgrade = unit:GetPassiveValue(parameters, perUpgradeIndex, false, 0)
        return base + perUpgrade * unit:GetUpgrade()
    end

    local function getArchetypeBuffs()
        local physicalCount = 0
        local magicalCount = 0

        for _, unitName in gamePlayer:GetEquippedUnits() do
            local unitInfo = Information:GetAsset(unitName)
            if not unitInfo then
                continue
            end
            if UnitUtils:IsUnitNameFarm(unitName) then
                continue
            end

            if unitInfo.Archetype == "Physical" then
                physicalCount += 1
            elseif unitInfo.Archetype == "Magical" then
                magicalCount += 1
            end
        end

        local archetypeBuffs = {
            Physical = getScaledRaw(3, 4, 10),
            Magical = getScaledRaw(5, 6, 10)
        }

        local majorityArchetype = if physicalCount >= magicalCount then "Physical" else "Magical"
        if archetypeBuffs[majorityArchetype] then
            archetypeBuffs[majorityArchetype] += majorityIncrease
        end
        return archetypeBuffs
    end

    local function getDamageValue(targetUnit: UnitClass.Class): number
        local damageValue = getScaledRaw(1, 2, 10)
        local archetypeValue = getArchetypeBuffs()[targetUnit:GetArchetype()]
        if archetypeValue then
            damageValue += archetypeValue
        end
        return damageValue / 100
    end

    local function cleanupTarget(targetUnit: UnitClass.Class)
        local record = targetRecords[targetUnit]
        if not record then
            return
        end

        targetRecords[targetUnit] = nil
        record.Maid:Destroy()
    end

    local function applyBuffs(targetUnit: UnitClass.Class)
        if targetUnit == unit then
            return
        end
        local damageValue = getDamageValue(targetUnit)

        local record = targetRecords[targetUnit]
        if not record then
            local targetMaid = Maid.new()
            local maidTaskId = maid:Add(targetMaid)
            record = { Maid = targetMaid }
            targetRecords[targetUnit] = record

            local buffedCounts = unit.SilverP1Buffed
            buffedCounts[targetUnit] = (buffedCounts[targetUnit] or 0) + 1
            if buffedCounts[targetUnit] == 1 then
                (unit:GetSignal("SilverP1BuffChanged") :: UnitClass.Signal<UnitClass.Class, boolean>):Fire(
                    targetUnit,
                    true
                )
            end

            targetMaid:Add(targetUnit.Destroying:Once(function()
                cleanupTarget(targetUnit)
            end))

            -- The archetype bonus depends on its archetype
            if targetUnit.ArchetypeChanged then
                targetMaid:Add(targetUnit.ArchetypeChanged:Connect(function()
                    applyBuffs(targetUnit)
                end))
            end

            targetMaid:Add(function()
                targetRecords[targetUnit] = nil
                local counts = unit.SilverP1Buffed
                local count = counts and counts[targetUnit]
                if count then
                    if count <= 1 then
                        counts[targetUnit] = nil
                        (unit:GetSignal("SilverP1BuffChanged") :: UnitClass.Signal<UnitClass.Class, boolean>):Fire(
                            targetUnit,
                            false
                        )
                    else
                        counts[targetUnit] = count - 1
                    end
                end
                maid[maidTaskId] = nil
            end)
        end

        -- One shared buff per target so weaker Falcons don't spawn extra overhead
        -- indicators. Lifetime is owned by SharedBuff's host, not this record's maid.
        record.Buff = unit:ApplySharedBuff(targetUnit, {
            Stat = "Damage",
            Type = "Multiply",
            Value = damageValue,
            SourceText = "$" .. script.Name,
            StackId = SharedDamageKey,
            SharedKey = SharedDamageKey
        })
    end

    local function applyBuffsToAll()
        for _, targetUnit in gameClass:GetGamePlayerUnits() do
            if targetUnit == unit then
                continue
            end
            applyBuffs(targetUnit)
        end
    end

    applyBuffsToAll()

    maid:Add(unit.Upgraded:Connect(applyBuffsToAll))
    maid:Add(gameClass.UnitAdded:Connect(applyBuffs))
    maid:Add(SharedBuffClass.Released:Connect(function(releasedHost, target, sharedKey)
        if sharedKey ~= SharedDamageKey then
            return
        end
        if releasedHost == unit then
            return
        end
        if not target or not next(target) then
            return
        end
        applyBuffs(target)
    end))
    maid:Add(function()
        table.clear(targetRecords)
    end)
end
