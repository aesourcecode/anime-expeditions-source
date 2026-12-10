local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")

local PassiveUtils = require(ServerScriptService.GameSystems.UnitSystem.PassiveUtils)
local RockLeeKit = require(script.Parent.RockLeeKit)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

--[[
This unit's SPA cannot be affected by outside sources. This unit does not gain new attacks
through upgrades and can only access new attacks through $RockLeePassive2.

Every {1}s:
- Release a new Limit

$RockLeeGate1: Every {1}s:
- Target the strongest enemy on the map and perform $OneManLotus for {2}% damage
- Stun self for {3}s

$RockLeeGate2:
- Increase Damage by +{4}% for {5} seconds. Every {13}s:
- $Cleanse $StatusEffects and $Debuffs from self

$RockLeeGate3:
- This unit will release both the third and fourth gates at the same time.
- Disable $RockLeePassive1 and further decrease SPA by -{6}%
- Increase Damage by +{7}%
- Switch to $ReleaseofPain Every $Attack this unit performs in this state will:
- Increase SPA by +{8}%
- Decrease Damage by -{9}%
- Apply $Stun on hit for {10}s
- Hit every enemy in range After {11} $Attacks:
- Stuns self for {12} seconds
- Unrelease all Limits
- Reenable $RockLeePassive1
]]

-- Gates are cumulative: once released, a gate keeps running until all of them are
-- unreleased together. Everything a gate adds goes on the cycle maid, so unreleasing is
-- destroying it. A passive refresh (e.g. passives disabled by Cage) starts over from
-- sealed
return function(unit: UnitClass.Class, params: any, maid: Maid.Class)
    local parameters = params or {}
    local limitInterval = parameters[1] or 15
    local lotusDamage = parameters[2] and parameters[2] / 100 or 1
    local lotusStunDuration = parameters[3] or 2
    local gate2Damage = parameters[4] and parameters[4] / 100 or 0.5
    local gate2Duration = parameters[5] or 5
    local releaseSPA = parameters[6] and parameters[6] / 100 or 0.5
    local releaseDamage = parameters[7] and parameters[7] / 100 or 1
    local spaPerAttack = parameters[8] and parameters[8] / 100 or 0.1
    local damagePerAttack = parameters[9] and parameters[9] / 100 or 0.1
    local hitStunDuration = parameters[10] or 1
    local releaseAttacks = math.max(math.floor(parameters[11] or 5), 1)
    local exhaustionDuration = parameters[12] or 5
    local cleanseInterval = parameters[13] or limitInterval

    local skills = RockLeeKit.Skills
    local stackIds = RockLeeKit.StackIds
    local sourceText = "$" .. script.Name

    local cycleMaid = Maid.new()
    local cycle = 0 -- bumped on every unrelease, so late callbacks from an old cycle do nothing
    local gatesReleased = 0
    local releaseActive = false
    local releaseAttackCount = 0
    local releaseSPABuff: PassiveUtils.SelfBuffSlot? = nil
    local releaseDamageBuff: PassiveUtils.SelfBuffSlot? = nil
    local tearingDown = false

    local function isActive(): boolean
        return not tearingDown and next(unit) ~= nil and not unit.IsDestroying
    end

    maid:Add(unit:LockStat("SPA", RockLeeKit.IsKitSPABuff))
    unit:SetOverridedBaseStats({ SkillName = skills.Basic })

    -- The timer tooltip shows TooltipTitle (the passive's name by default), so each timer
    -- sets its own, or all three read the same
    local limitTimer = unit:GetTimer(script.Name, {
        Interval = limitInterval,
        DisplayName = "Limit Release",
        TooltipTitle = "Limit Release",
        TooltipDescription = "Releases the next Limit",
        Passive = parameters.Passive
    })
    maid:Add(limitTimer)

    -- Attacks left before Gates 3 & 4 wear off; only shown while they're released
    local releaseName = RockLeeKit.GetKeywordName("RockLeeGate3", "Gates 3 & 4")
    local releaseCounter = unit:GetCounter(`{script.Name}_Release`, {
        DisplayName = releaseName,
        TooltipTitle = releaseName,
        TooltipDescription = "Attacks left before all Limits are unreleased",
        Value = releaseAttacks,
        MaxValue = releaseAttacks,
        Hidden = true,
        FillGradient = "Red",
        Passive = parameters.Passive
    })
    maid:Add(releaseCounter)

    local function setAttacksLeft()
        if not next(releaseCounter) then
            return
        end
        releaseCounter:Set(releaseAttacks - releaseAttackCount)
    end

    -- // Gate 1
    local function performOneManLotus()
        local lotusCycle = cycle

        PassiveUtils:QueueSkillFollowUp(unit, {
            SkillName = skills.OneManLotus,
            Target = unit:GetStrongestEnemyInRange(RockLeeKit.MapRange),
            Range = RockLeeKit.MapRange,
            GetDamage = function()
                return unit:GetDamage() * lotusDamage
            end,
            PendingKey = RockLeeKit.OneManLotusPendingKey,
            Maid = cycleMaid,
            -- A regular stun: Gate 2's cleanse (or an ally) may remove it
            OnCompleted = function()
                if lotusCycle ~= cycle or not isActive() then
                    return
                end
                unit:Stun({
                    Duration = lotusStunDuration,
                    Source = unit.ID
                })
            end
        })
    end

    local function releaseGate1()
        local gateName = RockLeeKit.GetKeywordName("RockLeeGate1", "Gate 1")
        local lotusTimer = unit:GetTimer(`{script.Name}_Gate1`, {
            Interval = limitInterval,
            DisplayName = gateName,
            TooltipTitle = gateName,
            TooltipDescription = "Performs One-Man Lotus",
            Passive = parameters.Passive
        })
        cycleMaid:Add(lotusTimer)
        cycleMaid:Add(lotusTimer.Ticked:Connect(performOneManLotus))

        performOneManLotus()
    end

    -- // Gate 2
    local function releaseGate2()
        local damageBuff = unit:ApplyBuff(unit, {
            Stat = "Damage",
            Type = "Multiply",
            Value = gate2Damage,
            Duration = gate2Duration,
            SourceText = sourceText,
            StackId = stackIds.Gate2Damage
        })
        if damageBuff then
            cycleMaid:Add(damageBuff)
        end

        local gateName = RockLeeKit.GetKeywordName("RockLeeGate2", "Gate 2")
        local cleanseTimer = unit:GetTimer(`{script.Name}_Gate2`, {
            Interval = cleanseInterval,
            DisplayName = gateName,
            TooltipTitle = gateName,
            TooltipDescription = "Cleanses Status Effects and Debuffs",
            Passive = parameters.Passive
        })
        cycleMaid:Add(cleanseTimer)
        cycleMaid:Add(cleanseTimer.Ticked:Connect(function()
            PassiveUtils:CleanseSelf(unit)
        end))

        PassiveUtils:CleanseSelf(unit)
    end

    -- // Gates 3 & 4
    local function updateReleaseBuffs()
        if not releaseSPABuff or not releaseDamageBuff then
            return
        end
        releaseSPABuff:Set(-releaseSPA + releaseAttackCount * spaPerAttack)
        releaseDamageBuff:Set(releaseDamage - releaseAttackCount * damagePerAttack)
    end

    local function releaseGates3And4()
        releaseActive = true
        releaseAttackCount = 0
        limitTimer:Pause()
        limitTimer:Hide()
        setAttacksLeft()
        releaseCounter:Show()
        cycleMaid:Add(function()
            releaseActive = false
            releaseAttackCount = 0
            releaseSPABuff = nil
            releaseDamageBuff = nil
            if next(releaseCounter) then
                releaseCounter:Hide()
            end
        end)

        cycleMaid:Add(unit:SuppressPassive(RockLeeKit.Passives.TrainingWeights))

        -- Officially a Circle (its SkillInfo), which is what the indicator shows; each
        -- attack also hits every enemy in range, see BeforeAttackStarted
        local releaseHitbox = PassiveUtils:GetSkillHitbox(unit, skills.ReleaseOfPain)
        unit:SetOverridedBaseStats({
            SkillName = skills.ReleaseOfPain,
            HitboxType = releaseHitbox.HitboxType
        })
        cycleMaid:Add(function()
            if not isActive() then
                return
            end
            unit:ResetOverridedBaseStats({ HitboxType = true })
            unit:SetOverridedBaseStats({ SkillName = skills.Basic })
        end)

        -- Only Gates 3 & 4 are a real transformation (model swap, Transformed for e.g.
        -- Warrior Pole)
        unit:Transform({ TransformationName = RockLeeKit.TransformationName, Maid = cycleMaid })
        cycleMaid:Add(function()
            if not next(unit) or unit.IsDestroying then
                return
            end
            unit:ResetTransformation()
        end)

        releaseSPABuff = PassiveUtils:SelfBuffSlot(unit, cycleMaid, {
            Stat = "SPA",
            Type = "Multiply",
            SourceText = sourceText,
            StackId = stackIds.ReleaseSPA
        })
        releaseDamageBuff = PassiveUtils:SelfBuffSlot(unit, cycleMaid, {
            Stat = "Damage",
            Type = "Multiply",
            SourceText = sourceText,
            StackId = stackIds.ReleaseDamage
        })
        updateReleaseBuffs()
    end

    local function unreleaseAll()
        cycle += 1
        gatesReleased = 0
        cycleMaid:Destroy()
        if not isActive() then
            return
        end

        limitTimer:Show()
        limitTimer:Resume()
        limitTimer:ResetStartTime()
    end

    local gateReleases = { releaseGate1, releaseGate2, releaseGates3And4 }

    maid:Add(limitTimer.Ticked:Connect(function()
        if releaseActive then
            return
        end
        gatesReleased = math.min(gatesReleased + 1, #gateReleases)
        gateReleases[gatesReleased]()
    end))

    maid:Add(unit:BeforeAttackStarted(function(attackParams)
        if attackParams.AttackType and attackParams.AttackType ~= "Default" then
            return
        end

        if not releaseActive then
            local skillHitbox = PassiveUtils:GetSkillHitbox(unit, skills.Basic)
            attackParams.SkillName = skills.Basic
            attackParams.HitboxType = skillHitbox.HitboxType
            attackParams.HitboxSize = skillHitbox.HitboxSize
            return
        end

        -- Its own Circle, plus every enemy in range. An enemy only in range counts as hit
        -- by Full
        attackParams.SkillName = skills.ReleaseOfPain
        attackParams.ExtraHitboxes = RockLeeKit.ReleaseOfPainExtraHitboxes
        attackParams.RockLeeReleaseAttack = true

        local statusEffects = table.clone(attackParams.StatusEffects or unit:GetStatusEffects() or {})
        statusEffects.Stun = {
            Duration = hitStunDuration
        }
        attackParams.StatusEffects = statusEffects
    end))

    maid:Add(unit.AttackEnded:Connect(function(_, attackType, attackInfo)
        if not releaseActive or attackType ~= "Default" then
            return
        end
        if not attackInfo.AttackParams.RockLeeReleaseAttack then
            return
        end

        releaseAttackCount += 1
        setAttacksLeft()
        if releaseAttackCount < releaseAttacks then
            updateReleaseBuffs()
            return
        end

        unreleaseAll()
        -- Exhaustion: no unit can cleanse or prevent it
        unit:Stun({
            Duration = exhaustionDuration,
            Source = unit.ID,
            Uncleansable = true
        })
    end))

    -- One task, so the cycle always unwinds before the skill override is dropped
    maid:Add(function()
        tearingDown = true
        cycle += 1
        cycleMaid:Destroy()

        if not next(unit) or unit.IsDestroying then
            return
        end
        unit:ResetOverridedBaseStats({ SkillName = true, HitboxType = true })
    end)
end
