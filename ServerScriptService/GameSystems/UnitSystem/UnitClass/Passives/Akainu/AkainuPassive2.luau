local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@game/ReplicatedStorage/Packages/Maid")
local UnitUtils = require(ReplicatedStorage.Shared.UnitUtils)

local PassiveUtils = require(ServerScriptService.GameSystems.UnitSystem.PassiveUtils)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

local METEOR_RAIN = "Skill3"
local MOLTEN = "Molten"
local BURN = "Fire"
local NO_TARGETING = "None"

return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    local parameters = parameters or {}
    local locationCount = parameters[1] or 3
    local allyWeakening = (parameters[2] or 35) / 100
    local allyWeakeningDuration = parameters[3] or 10
    local moltenFactorIncrease = (parameters[4] or 25) / 100
    local consumedBurnDamage = (parameters[5] or 50) / 100
    local enhancementCapRaise = (parameters[6] or 50) / 100

    local random = Random.new()
    local targetingSettings = {}
    for _, setting in UnitUtils.TargetPriorities do
        if setting ~= NO_TARGETING then
            table.insert(targetingSettings, setting)
        end
    end

    local hasConsumedBurn = false
    local consumedBurn = PassiveUtils:SelfBuffSlot(unit, maid, {
        Stat = "Damage",
        Type = "Multiply",
        SourceText = "$" .. script.Name
    })

    local function isMeteorRain(): boolean
        return unit:GetTargetPriority() == NO_TARGETING
    end

    local function findOtherEnemy(targetedIds: { [string]: true }): UnitClass.Enemy?
        local settings = table.clone(targetingSettings)
        random:Shuffle(settings)

        for _, setting in settings do
            local targetId = unit:FindTargetID(setting)
            if not targetId or targetedIds[targetId] then
                continue
            end

            local enemy = unit:GetEnemyFromId(targetId)
            if PassiveUtils:IsValidEnemy(enemy) then
                return enemy
            end
        end

        return nil
    end

    local function showMeteorRain()
        if not isMeteorRain() then
            unit:SetShownSkill(nil)
            return
        end

        local skillHitbox = PassiveUtils:GetSkillHitbox(unit, METEOR_RAIN)
        unit:SetShownSkill(METEOR_RAIN, skillHitbox.HitboxType, skillHitbox.HitboxSize)
    end

    local function onTargetingChanged()
        if PassiveUtils:IsDefaultAttackSearching(unit) then
            unit:StopAttack()
        end
        if not isMeteorRain() then
            hasConsumedBurn = false
            consumedBurn:Set(0)
        end
        showMeteorRain()
    end

    maid:Add(unit.TargetPriorityChanged:Connect(onTargetingChanged))
    maid:Add(unit.Upgraded:Connect(showMeteorRain))
    maid:Add(function()
        if next(unit) and not unit.IsDestroying then
            unit:SetShownSkill(nil)
        end
    end)
    onTargetingChanged()

    maid:Add(unit:BeforeAttackStarted(function(attackParams)
        local isDefaultAttack = attackParams.AttackType == nil or attackParams.AttackType == "Default"
        if not isMeteorRain() or not isDefaultAttack then
            return
        end

        local skillHitbox = PassiveUtils:GetSkillHitbox(unit, METEOR_RAIN)
        attackParams.SkillName = METEOR_RAIN
        attackParams.HitboxType = skillHitbox.HitboxType
        attackParams.HitboxSize = skillHitbox.HitboxSize
        attackParams.TargetingType = targetingSettings[random:NextInteger(1, #targetingSettings)]
    end))

    maid:Add(unit:BeforeAttackDamage(function(attackParams, targetId)
        if not isMeteorRain() or attackParams.SkillName ~= METEOR_RAIN then
            return
        end

        local otherLocations = {}

        local targetedIds = { [targetId] = true }
        for _ = 1, locationCount - 2 do
            local otherEnemy = findOtherEnemy(targetedIds)
            if not otherEnemy then
                break
            end

            targetedIds[otherEnemy:GetId()] = true
            table.insert(otherLocations, { TargetCFrame = otherEnemy:GetCFrame() })
        end

        local ally = unit:GetRandomUnitsInRange(1)[1]
        if PassiveUtils:IsValidUnit(ally) then
            table.insert(otherLocations, { TargetCFrame = ally:GetCFrame() })
            unit:ApplyBuff(ally, {
                Stat = "Damage",
                Type = "Multiply",
                Value = -allyWeakening,
                Duration = allyWeakeningDuration,
                IsDebuff = true,
                StackId = script.Name,
                SourceText = "$" .. script.Name
            })
        end

        attackParams.ExtraHitboxes = otherLocations
    end))

    maid:Add(unit:BeforeStatusEffectApplied(function(effectParams)
        if effectParams.EffectName ~= MOLTEN or not isMeteorRain() then
            return
        end

        effectParams.Scaling = (effectParams.Scaling or 0) + moltenFactorIncrease
        if hasConsumedBurn then
            effectParams.EnhancementCap = (effectParams.EnhancementCap or 0) + enhancementCapRaise
        end
    end))

    maid:Add(unit.StatusEffectReceived:Connect(function(effectParams)
        if not isMeteorRain() or effectParams.EffectName ~= BURN then
            return
        end

        hasConsumedBurn = true
        consumedBurn:Set(consumedBurnDamage)
    end))
end
