local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")

local ByakuyaKit = require(script.Parent.ByakuyaKit)
local PassiveUtils = require(ServerScriptService.GameSystems.UnitSystem.PassiveUtils)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

--[[
When this unit attacks an enemy afflicted with $Dismember, gains:

- +{1}% Damage
- +{2}% Range

If $Dismember was applied by a $BleachCategory unit, instead gains:

- +{3}% Damage
- +{4}% Range
]]

local MAX_TIER = 2

return function(unit: UnitClass.Class, parameters, maid: Maid.Class, sourceName: string?)
    local parameters = parameters or {}
    local damageIncrease = parameters[1] and parameters[1] / 100 or 0
    local rangeIncrease = parameters[2] and parameters[2] / 100 or 0
    local bleachDamageIncrease = parameters[3] and parameters[3] / 100 or 0
    local bleachRangeIncrease = parameters[4] and parameters[4] / 100 or 0
    local sourceText = "$" .. (sourceName or script.Name)
    local state = ByakuyaKit.GetState(unit)
    local appliedTier = 0

    local damageBuff = PassiveUtils:SelfBuffSlot(unit, maid, {
        Stat = "Damage",
        Type = "Multiply",
        SourceText = sourceText,
        StackId = ByakuyaKit.StackIds.PrecipiceDamage
    })
    local rangeBuff = PassiveUtils:SelfBuffSlot(unit, maid, {
        Stat = "Range",
        Type = "Multiply",
        SourceText = sourceText,
        StackId = ByakuyaKit.StackIds.PrecipiceRange
    })

    local function applyTier(tier: number)
        if tier <= appliedTier then
            return
        end

        local isBleach = tier >= MAX_TIER
        local damageApplied = damageBuff:Set(if isBleach then bleachDamageIncrease else damageIncrease)
        local rangeApplied = rangeBuff:Set(if isBleach then bleachRangeIncrease else rangeIncrease)
        if not damageApplied or not rangeApplied then
            return
        end

        appliedTier = tier
        state.PrecipiceTier = math.max(state.PrecipiceTier, tier)
    end

    -- Permanent: a tier reached before this passive was last re-added comes back right
    -- away
    applyTier(state.PrecipiceTier)

    maid:Add(unit:BeforeDamageDealt(function(damageInfo)
        if appliedTier >= MAX_TIER then
            return
        end
        if damageInfo.AttackType ~= "Default" and damageInfo.AttackType ~= "FollowUp" then
            return
        end

        local enemy = damageInfo.Enemy
        if not PassiveUtils:IsValidEnemy(enemy) then
            return
        end

        applyTier(math.max(ByakuyaKit.GetDismemberTier(enemy), state.PrecipiceTier))
    end))
end
