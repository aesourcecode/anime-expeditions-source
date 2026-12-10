local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Information = require(ReplicatedStorage.Shared.Information)
local Types = require(script.Parent.Parent.Types)

--[[
Whether a status effect can be applied to its target: the target is alive, no enemy
modifier ignores it, the apply cap isn't reached and it isn't on cooldown.

Shared by StatusEffectClass and BaseEffect. Never changes anything, so it's safe to call
as a check (see Unit.CanApplyStatusEffect)
]]

local ApplyGate = {}

function ApplyGate.GetApplyCount(effect: Types.RuleEffect): number
    return effect.Target:GetAttribute(effect.EffectName .. "ApplyCount") or 0
end

function ApplyGate.GetApplyCap(effect: Types.RuleEffect): number
    local effectName = effect.EffectName
    local effectInfo = Information.StatusEffects.Effects[effectName]
    local effectApplyCap = effectInfo.ApplyCap or math.huge

    local enemyType = effect.Target:GetTypeKey()
    local enemyTypeInfo = Information.Enemies:GetApplyCapInfo(enemyType)
    local enemyApplyCap = math.huge

    for key, value in enemyTypeInfo do
        if not effectInfo or not effectInfo.Tags or not table.find(effectInfo.Tags, key) and key ~= effectName then
            continue
        end
        enemyApplyCap = math.min(enemyApplyCap, value)
    end

    return effect.ApplyCap or math.min(enemyApplyCap, effectApplyCap)
end

function ApplyGate.GetCooldownIds(effect: Types.RuleEffect): { string }
    local effectName = effect.EffectName
    local effectInfo = Information.StatusEffects.Effects[effectName]

    local isStacking = effectInfo.Stack
    local sourceId = (typeof(effect.Source) == "string" and effect.Source) or tostring(effect.Source.Replica.ID)
    local lockouts = effectInfo.Lockouts or {}

    if effect.CooldownId then
        return { effect.CooldownId }
    end

    if isStacking and sourceId then
        return { effectName .. sourceId }
    end

    if lockouts and next(lockouts) then
        return lockouts
    end

    return { effectName }
end

function ApplyGate.HasCooldown(effect: Types.RuleEffect): boolean
    local target = effect.Target or {}
    if effect.IgnoreCooldown then
        return false
    end

    for _, cooldownId in ApplyGate.GetCooldownIds(effect) do
        if target.Alive and effect.Target:HasCooldown(cooldownId) then
            return true
        end
    end

    return false
end

function ApplyGate.IsStackAllowed(effect: Types.RuleEffect): boolean?
    if effect.CanStack ~= nil then
        return effect.CanStack
    end

    local effectInfo = Information.StatusEffects.Effects[effect.EffectName] or {}
    return effectInfo.Stack
end

function ApplyGate.CanApply(effect: Types.RuleEffect): boolean
    local effectName = effect.EffectName
    local effectInfo = Information.StatusEffects.Effects[effectName]
    local effectTags = effectInfo.Tags or {}
    local effectApplyCap = ApplyGate.GetApplyCap(effect)

    if not effect.Target.Alive then
        return false
    end

    if effect.Target.RewindImmunity and (effectName == "Rewind" or effectName == "ShadowRewind") then
        return false
    end

    -- IgnoreModifiers: no enemy modifier can refuse or cap this application. Suppressed
    -- ones can't either
    for _, tag in (if effect.Parameters.IgnoreModifiers then {} else effect.Target:GetActiveModifiers()) do
        local modifierInfo = Information.EnemyModifiers.List[tag]
        if not modifierInfo then
            continue
        end

        if
            modifierInfo.IgnoreEffects
            and (table.find(modifierInfo.IgnoreEffects, effectName) or table.find(modifierInfo.IgnoreEffects, "All"))
        then
            return false
        end

        if effectTags and typeof(effectTags) ~= "table" then
            effectTags = { effectTags }
        end

        if modifierInfo.IgnoreEffectTags then
            for _, effectTag in effectTags do
                if table.find(modifierInfo.IgnoreEffectTags, effectTag) then
                    return false
                end
            end
        end

        if modifierInfo.StatusEffectApplyCap then
            for _, effectTag in effectTags do
                local tagApplyCap = modifierInfo.StatusEffectApplyCap[effectTag] or math.huge
                effectApplyCap = tagApplyCap < effectApplyCap and tagApplyCap or effectApplyCap
            end
        end
    end

    if ApplyGate.GetApplyCount(effect) >= effectApplyCap and not effect.IgnoreApplyCount then
        return false
    end

    return not ApplyGate.HasCooldown(effect)
end

return ApplyGate
