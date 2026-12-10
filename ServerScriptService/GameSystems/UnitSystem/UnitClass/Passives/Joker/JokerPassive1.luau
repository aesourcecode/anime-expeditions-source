local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Information = require(ReplicatedStorage.Shared.Information)
local Maid = require("@packages/Maid")

local PassiveUtils = require(ServerScriptService.GameSystems.UnitSystem.PassiveUtils)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

--[[
When this unit is placed:

- All $FireDoT gain {1} ticks over {2} seconds

When a unit hits an enemy affected by their own $FireDoT:

- Refresh 1 of that unit's $FireDoT on that enemy
- Each $FireDoT can only be refreshed once by $JokerPassive1
]]

return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    local parameters = parameters or {}
    local gameClass = unit.GameClass
    local extraTicks = parameters[1] or 1
    local extraDuration = parameters[2] or 1
    local trackedUnits = {}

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

    -- Extended once it's on the enemy rather than in a BeforeStatusEffectApplied hook, so
    -- the added ticks include whatever other hooks gave the burn, in any hook order
    local function extendFireDot(statusEffect)
        local effectParams = statusEffect.Parameters or statusEffect
        if effectParams.JokerPassive1Extended then
            return
        end
        if not isFireDot(statusEffect.EffectName, effectParams) then
            return
        end

        effectParams.JokerPassive1Extended = true
        statusEffect:AddTicks(extraTicks, extraDuration)
    end

    local function refreshFireDots(targetUnit: UnitClass.Class, enemy)
        if not PassiveUtils:IsValidEnemy(enemy) then
            return
        end

        local statusEffectToRefresh = nil
        for _, statusEffect in enemy.StatusEffects do
            local effectParams = statusEffect.Parameters or statusEffect
            if effectParams.JokerPassive2FireDot then
                continue
            end
            if not isFireDot(statusEffect.EffectName, effectParams) then
                continue
            end
            if statusEffect.Unit ~= targetUnit and statusEffect.Source ~= targetUnit.ID then
                continue
            end
            if statusEffect.Parameters and statusEffect.Parameters.JokerPassive1Refreshed then
                continue
            end

            statusEffectToRefresh = statusEffect
            break
        end

        if not statusEffectToRefresh or not next(statusEffectToRefresh) then
            return
        end

        statusEffectToRefresh.Parameters.JokerPassive1Refreshed = true
        statusEffectToRefresh:Restart()
    end

    local function trackUnit(targetUnit: UnitClass.Class)
        if trackedUnits[targetUnit] then
            return
        end
        if not targetUnit or not next(targetUnit) then
            return
        end

        local targetMaid = Maid.new()
        trackedUnits[targetUnit] = targetMaid
        maid:Add(targetMaid)

        targetMaid:Add(targetUnit.Destroying:Once(function()
            trackedUnits[targetUnit] = nil
            targetMaid:Destroy()
        end))

        targetMaid:Add(targetUnit.StatusEffectApplied:Connect(function(_enemy, statusEffect)
            extendFireDot(statusEffect)
        end))
        targetMaid:Add(PassiveUtils:ConnectAttack(targetUnit, "Default", function(damageInfo)
            refreshFireDots(targetUnit, damageInfo.Enemy)
        end))
    end

    for _, targetUnit in gameClass:GetGamePlayerUnits() do
        trackUnit(targetUnit :: UnitClass.Class)
    end
    local activeStatusEffects = {}
    for _, enemy in gameClass.Enemies do
        for _, statusEffect in enemy.StatusEffects do
            table.insert(activeStatusEffects, statusEffect)
        end
    end
    for _, statusEffect in activeStatusEffects do
        if not statusEffect or not next(statusEffect) then
            continue
        end
        extendFireDot(statusEffect)
    end
    table.clear(activeStatusEffects)

    maid:Add(gameClass.UnitAdded:Connect(trackUnit))
    maid:Add(function()
        table.clear(trackedUnits)
    end)
end
