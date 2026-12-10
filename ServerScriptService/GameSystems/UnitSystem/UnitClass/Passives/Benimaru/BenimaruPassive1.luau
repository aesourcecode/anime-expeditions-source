local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Information = require(ReplicatedStorage.Shared.Information)
local Maid = require("@packages/Maid")

local PassiveUtils = require(ServerScriptService.GameSystems.UnitSystem.PassiveUtils)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

--[[
If an enemy is within this unit's range:

- Gain {1} $Scorched stack every {2} seconds (Capacity: {3})

Enemies afflicted with $Scorched will:

- Take {4}% increased damage from $FireElement units
- Take {5}% increased damage from any $FireDoT

For every $FireElement unit placed or unique $FireDoT on an enemy in this unit's range:

- Increase damage by {6}% (Capacity: {7}%)
- Increase buffs from $Scorched by {8}% (Capacity: {9}%)

When a non-boss enemy leaves this unit's range:

- Rewind the enemy back for {10} distance (Can only happen once per enemy)
]]

-- // Shared Scorched amplifier Scorched's damage taken increase belongs to the enemy, not
-- to each unit running this passive. One BeforeDamageTaken hook per enemy applies the
-- highest increase among every instance tracking it, so extra placements no longer
-- compound the bonus once per instance.
type Amplifier = {
    Maid: Maid.Class,
    Sources: { [{}]: (damageInfo: any) -> number }
}

local amplifiers: { [any]: Amplifier } = setmetatable({}, { __mode = "k" }) :: any

-- `sourceKey` is unique per passive instance, so two copies on one unit (e.g. the
-- equipment alias) never share an entry. Each instance removes its source when it stops
-- tracking the enemy (death included), which frees the hook with the last one.
local function addAmplifierSource(enemy, sourceKey: {}, getDamageIncrease: (damageInfo: any) -> number)
    local amplifier = amplifiers[enemy]
    if not amplifier then
        amplifier = { Maid = Maid.new(), Sources = {} }
        amplifiers[enemy] = amplifier

        local sources = amplifier.Sources
        amplifier.Maid:Add(enemy:BeforeDamageTaken(function(damageInfo)
            if not damageInfo.Damage or damageInfo.Damage <= 0 then
                return
            end
            if enemy:GetStatusEffectCount("Scorched") <= 0 then
                return
            end

            local highestIncrease = 0
            for _, getIncrease in sources do
                highestIncrease = math.max(highestIncrease, getIncrease(damageInfo))
            end
            damageInfo.Damage += damageInfo.Damage * highestIncrease
        end))
    end

    amplifier.Sources[sourceKey] = getDamageIncrease
end

local function removeAmplifierSource(enemy, sourceKey: {})
    local amplifier = amplifiers[enemy]
    if not amplifier then
        return
    end

    amplifier.Sources[sourceKey] = nil
    if next(amplifier.Sources) then
        return
    end

    amplifiers[enemy] = nil
    amplifier.Maid:Destroy()
end

return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    local parameters = parameters or {}
    local stackGain = parameters[1] or 1
    local stackInterval = parameters[2] or 1
    local stackCapacity = parameters[3] or 10
    local fireElementDamageIncrease = parameters[4] and parameters[4] / 100 or 0.1
    local fireDotDamageIncrease = parameters[5] and parameters[5] / 100 or 0.1
    local damageIncreasePerSource = parameters[6] and parameters[6] / 100 or 0
    local damageIncreaseCapacity = parameters[7] and parameters[7] / 100 or 1
    local scorchedBuffIncreasePerSource = parameters[8] and parameters[8] / 100 or 0
    local scorchedBuffIncreaseCapacity = parameters[9] and parameters[9] / 100 or 1
    local rewindDistance = parameters[10] or 5
    local gameClass = unit.GameClass
    local rewindSpeed = Information.StatusEffects.Effects.Rewind
            and Information.StatusEffects.Effects.Rewind.RewindSpeed
        or 3
    local rewindDuration = rewindDistance / rewindSpeed
    local rewindAttribute = "BenimaruPassive1Rewound"

    local trackedEnemies = {}
    local scorchedEffects = {}
    local amplifierSourceKey = {}
    local sourceDamageBuff = nil
    local sourceDamageBuffMaid = Maid.new()
    maid:Add(sourceDamageBuffMaid)

    unit.ScorchedStackCapacity = stackCapacity

    local function isFireDot(effectName: string?, effectParams: {})
        if not effectName then
            return false
        end

        local effectInfo = Information.StatusEffects.Effects[effectName]
        if not effectInfo then
            return false
        end
        if effectName ~= "Fire" and not Information.StatusEffects:HasTag(effectName, "Burn") then
            return false
        end

        local scaling = effectParams.Scaling or effectInfo.Scaling or 0
        local ticks = effectParams.Ticks or effectInfo.Ticks or 0
        return scaling > 0 and ticks > 0
    end

    local function getFireUnitCount(): number
        local fireUnitCount = 0

        for _, targetUnit in unit:GetUnitsInRange() do
            if not PassiveUtils:IsValidUnit(targetUnit) then
                continue
            end
            if targetUnit:IsClone() then
                continue
            end
            if targetUnit:GetElement() ~= "Flame" then
                continue
            end

            fireUnitCount += 1
        end

        return fireUnitCount
    end

    local function getFireDotCountInRange(): number
        local fireDotCount = 0

        for _, enemy in unit:GetEnemiesInRange() do
            if not PassiveUtils:IsValidEnemy(enemy) then
                continue
            end
            local fireDotNames = {}

            for _, statusEffect in enemy.StatusEffects do
                if not statusEffect or not next(statusEffect) then
                    continue
                end
                if statusEffect.EffectName == "Scorched" then
                    continue
                end
                if not isFireDot(statusEffect.EffectName, statusEffect.Parameters or statusEffect) then
                    continue
                end

                fireDotNames[statusEffect.EffectName] = true
            end

            for _ in fireDotNames do
                fireDotCount += 1
            end
        end

        return fireDotCount
    end

    local function getSourceCount(): number
        return getFireUnitCount() + getFireDotCountInRange()
    end

    local function getScorchedBuffMultiplier(): number
        local sourceCount = getSourceCount()
        local buffIncrease = math.min(sourceCount * scorchedBuffIncreasePerSource, scorchedBuffIncreaseCapacity)
        return 1 + buffIncrease
    end

    local function updateSourceDamageBuff()
        local damageIncrease = math.min(getSourceCount() * damageIncreasePerSource, damageIncreaseCapacity)

        if damageIncrease > 0 then
            if sourceDamageBuff and next(sourceDamageBuff) then
                if sourceDamageBuff:GetValue() ~= damageIncrease then
                    sourceDamageBuff:SetValue(damageIncrease)
                end
                return
            end

            sourceDamageBuff = unit:ApplyBuff(unit, {
                Stat = "Damage",
                Type = "Multiply",
                Value = damageIncrease,
                SourceText = "$" .. script.Name,
                StackId = "BenimaruPassive1_Damage"
            })
            sourceDamageBuffMaid.SourceDamage = sourceDamageBuff
            return
        end

        sourceDamageBuff = nil
        sourceDamageBuffMaid.SourceDamage = nil
    end

    local function removeScorchedEffect(enemy, effect)
        local effects = scorchedEffects[enemy]
        if not effects then
            return
        end

        local index = table.find(effects, effect)
        if index then
            table.remove(effects, index)
        end
        if #effects <= 0 then
            scorchedEffects[enemy] = nil
        end
    end

    local function clearScorchedEffects(enemy)
        local effects = scorchedEffects[enemy]
        if not effects then
            return
        end

        for _, effect in table.clone(effects) do
            if not effect or not next(effect) then
                continue
            end
            effect:Destroy()
        end

        scorchedEffects[enemy] = nil
    end

    local function addScorchedStacks(enemy, amount)
        if amount <= 0 then
            return
        end

        local currentStacks = enemy:GetStatusEffectCount("Scorched")
        local remainingStacks = math.max(stackCapacity - currentStacks, 0)
        local stacksToApply = math.min(math.floor(amount), remainingStacks)
        if stacksToApply <= 0 then
            return
        end

        scorchedEffects[enemy] = scorchedEffects[enemy] or {}

        for _ = 1, stacksToApply do
            local effect = unit:ApplyStatusEffect(enemy, "Scorched", {
                Duration = 999_999,
                IgnoreCooldown = true,
                IgnoreApplyCount = true
            })
            if not effect then
                continue
            end

            table.insert(scorchedEffects[enemy], effect)
            effect.Maid:Add(function()
                removeScorchedEffect(enemy, effect)
            end)
        end
    end

    -- This instance's Scorched increase for a hit; the shared amplifier applies the
    -- highest one
    local function getDamageIncrease(damageInfo): number
        local scorchedBuffMultiplier = getScorchedBuffMultiplier()
        local totalDamageIncrease = 0

        local sourceUnit = damageInfo.Unit :: UnitClass.Class?
        if PassiveUtils:IsValidUnit(sourceUnit) and sourceUnit:GetElement() == "Flame" then
            totalDamageIncrease += fireElementDamageIncrease * scorchedBuffMultiplier
        end

        if damageInfo.AttackType == "StatusEffect" and isFireDot(damageInfo.DamageType, {}) then
            totalDamageIncrease += fireDotDamageIncrease * scorchedBuffMultiplier
        end

        return totalDamageIncrease
    end

    local function untrackEnemy(enemy)
        local enemyMaid = trackedEnemies[enemy]
        if not enemyMaid then
            return
        end

        trackedEnemies[enemy] = nil
        enemyMaid:Destroy()
    end

    local function trackEnemy(enemy)
        if trackedEnemies[enemy] then
            return
        end

        local enemyMaid = Maid.new()
        trackedEnemies[enemy] = enemyMaid
        maid:Add(enemyMaid)

        addAmplifierSource(enemy, amplifierSourceKey, getDamageIncrease)
        enemyMaid:Add(function()
            removeAmplifierSource(enemy, amplifierSourceKey)
        end)

        enemyMaid:Add(enemy.Destroyed:Once(function()
            trackedEnemies[enemy] = nil
            scorchedEffects[enemy] = nil
            enemyMaid:Destroy()
        end))

        enemyMaid:Add(function()
            if trackedEnemies[enemy] == enemyMaid then
                trackedEnemies[enemy] = nil
            end
        end)
    end

    local zone = PassiveUtils:CreateZone(unit, {
        Name = "ScorchedEarth",
        Hidden = true,
        Color = Color3.fromRGB(255, 87, 34)
    })
    maid:Add(zone)

    maid:Add(zone.Entered:Connect(function(enemy)
        if not PassiveUtils:IsValidEnemy(enemy) then
            return
        end
        trackEnemy(enemy)
    end))

    maid:Add(zone.Exited:Connect(function(enemy)
        untrackEnemy(enemy)
    end))

    for _, enemy in gameClass.Enemies do
        if not PassiveUtils:IsValidEnemy(enemy) then
            continue
        end
        if not zone:IsInRange(enemy) then
            continue
        end
        trackEnemy(enemy)
    end

    maid:Add(PassiveUtils:RunInterval(unit, stackInterval, function()
        for _, enemy in zone.Inside do
            if not PassiveUtils:IsValidEnemy(enemy) then
                continue
            end
            addScorchedStacks(enemy, stackGain)
        end

        updateSourceDamageBuff()
    end, unit.MatchTimeManager))

    maid:Add(function()
        if unit and next(unit) and unit.ScorchedStackCapacity == stackCapacity then
            unit.ScorchedStackCapacity = nil
        end

        for enemy in table.clone(scorchedEffects) do
            clearScorchedEffects(enemy)
        end

        table.clear(trackedEnemies)
        table.clear(scorchedEffects)
    end)

    updateSourceDamageBuff()
end
