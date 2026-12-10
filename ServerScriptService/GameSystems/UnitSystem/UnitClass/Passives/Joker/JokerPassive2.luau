local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Information = require(ReplicatedStorage.Shared.Information)
local Maid = require("@packages/Maid")

local PassiveUtils = require(ServerScriptService.GameSystems.UnitSystem.PassiveUtils)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

--[[
Every attack rotates between $JokerPassive2 effects:

$Jack:

- $FireDoT on the enemy deals {1}% increased damage for {2} seconds

$Queen:

- Reapply 1 $FireDoT on the enemy based on {3}% of this unit's damage

$King:

- Apply $Fire for {4} ticks over {5} seconds
- Deal {6}% of this unit's current damage

$Joker:

- Apply $Jack, $Queen, and $King

$Queen and $King cannot create more than 1 $FireDoT from this unit on the same enemy.
]]

return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    local parameters = parameters or {}
    local jackDamageIncrease = parameters[1] and parameters[1] / 100 or 0.1
    local jackDuration = parameters[2] or 5
    local queenScaling = parameters[3] and parameters[3] / 100 or 1
    local kingTicks = parameters[4] or 1
    local kingDuration = parameters[5] or 5
    local kingScaling = parameters[6] and parameters[6] / 100 or 1
    local random = Random.new()
    local jackEffects = {}

    local function isFireDot(effectName: string, effectParams: {})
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

    local function removeOwnFireDots(enemy: UnitClass.Enemy)
        local toRemove = {}

        for _, statusEffect in enemy.StatusEffects do
            if not isFireDot(statusEffect.EffectName, statusEffect.Parameters or statusEffect) then
                continue
            end
            if statusEffect.Unit ~= unit and statusEffect.Source ~= unit.ID then
                continue
            end

            table.insert(toRemove, statusEffect)
        end

        for _, statusEffect in toRemove do
            if not statusEffect or not next(statusEffect) then
                continue
            end
            statusEffect.ForceRemoved = true
            statusEffect:Destroy()
        end
        table.clear(toRemove)
    end

    local function applyJack(enemy: UnitClass.Enemy, efficiency: number?)
        local efficiency = efficiency or 1

        if jackEffects[enemy] then
            jackEffects[enemy]:Destroy()
        end

        local jackMaid = Maid.new()
        jackEffects[enemy] = jackMaid
        maid:Add(jackMaid)

        jackMaid:Add(enemy:BeforeDamageTaken(function(damageInfo)
            if not damageInfo.Damage or damageInfo.Damage <= 0 then
                return
            end
            if damageInfo.AttackType ~= "StatusEffect" then
                return
            end
            if not isFireDot(damageInfo.DamageType, {}) then
                return
            end

            damageInfo.Damage += damageInfo.Damage * jackDamageIncrease * efficiency
        end))

        jackMaid:Add(unit.MatchTimeManager:Delay(jackDuration, function()
            jackMaid:Destroy()
        end))
        jackMaid:Add(enemy.Destroyed:Once(function()
            jackMaid:Destroy()
        end))

        jackMaid:Add(function()
            if jackEffects[enemy] == jackMaid then
                jackEffects[enemy] = nil
            end
        end)
    end

    local function applyQueen(enemy: UnitClass.Enemy, efficiency: number?)
        local efficiency = efficiency or 1
        local fireDots = {}

        for _, statusEffect in enemy.StatusEffects do
            if not isFireDot(statusEffect.EffectName, statusEffect.Parameters or statusEffect) then
                continue
            end
            table.insert(fireDots, statusEffect)
        end

        if #fireDots <= 0 then
            return
        end

        local statusEffect = fireDots[random:NextInteger(1, #fireDots)]
        local effectName = statusEffect.EffectName
        local duration = statusEffect.Duration
        local ticks = statusEffect.Ticks
        local tickDuration = statusEffect.TickDuration

        removeOwnFireDots(enemy)
        unit:ApplyStatusEffect(enemy, effectName, {
            Duration = duration,
            Ticks = ticks,
            TickDuration = tickDuration,
            Scaling = queenScaling * efficiency,
            IgnoreCooldown = true,
            IgnoreApplyCount = true,
            JokerPassive2FireDot = true,
            JokerPassive1Extended = true
        })

        table.clear(fireDots)
    end

    local function applyKing(enemy: UnitClass.Enemy, efficiency: number?)
        local efficiency = efficiency or 1

        removeOwnFireDots(enemy)
        unit:ApplyStatusEffect(enemy, "Fire", {
            Ticks = kingTicks,
            Duration = kingDuration,
            Scaling = kingScaling * efficiency,
            IgnoreCooldown = true,
            IgnoreApplyCount = true,
            JokerPassive2FireDot = true
        })
    end

    local function applyRoyalSuitEffects(enemy: UnitClass.Enemy, effectIndex: number, efficiency: number?)
        if not PassiveUtils:IsValidEnemy(enemy) then
            return
        end

        if effectIndex == 1 or effectIndex == 4 then
            applyJack(enemy, efficiency)
        end
        if effectIndex == 2 or effectIndex == 4 then
            applyQueen(enemy, efficiency)
        end
        if effectIndex == 3 or effectIndex == 4 then
            applyKing(enemy, efficiency)
        end
    end

    maid:Add(PassiveUtils:ConnectAttack(unit, "Default", function(damageInfo, attackCount)
        local enemy: UnitClass.Enemy = damageInfo.Enemy
        if not PassiveUtils:IsValidEnemy(enemy) then
            return
        end

        local effectIndex = ((attackCount - 1) % 4) + 1
        applyRoyalSuitEffects(enemy, effectIndex)
    end))

    maid:Add(unit:GetSignal("ApplyRoyalSuitEffects"):Connect(applyRoyalSuitEffects))

    maid:Add(function()
        table.clear(jackEffects)
    end)
end
