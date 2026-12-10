local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Nodes = require(ReplicatedStorage.Nodes)
local ApplyGate = require(script.Parent.ApplyGate)
local Types = require(script.Parent.Parent.Types)

--[[
Everything an application records outside the effect itself: the target's effect list,
quests, the unit's stats, the apply count and the cooldown.

Shared by StatusEffectClass and BaseEffect. A transferred effect (Parameters.Transferred)
only changed owner, so it skips quests and stats
]]

local Bookkeeping = {}

function Bookkeeping.IncrementQuests(effect: Types.RuleEffect)
    if effect.Target.Sandbox then
        return
    end
    if not effect.Source or effect.Source == "Game" then
        return
    end

    local unit = Nodes.GET_GAME_UNIT_FROM_ID:InvokeSelf(tostring(effect.Source))
    if not unit then
        return
    end

    local owner = unit:GetOwner()
    local gameClass = unit.GameClass
    if not owner or not gameClass then
        return
    end

    local gameParams = gameClass:GetParameters()
    local enemyRelicaData = effect.Target.Replica.Data

    Nodes.QUEST_INCREMENT_OBJECTIVE:InvokeSelf(owner, "ApplyStatusEffect", 1, {
        StatusEffectName = effect.EffectName,

        AssetName = unit:GetUnitName(),

        MapName = gameParams.MapName,
        ActName = gameParams.ActName,
        Gamemode = gameParams.Gamemode,
        Difficulty = gameParams.Difficulty,

        EnemyModelName = enemyRelicaData.ModelName,
        EnemyName = enemyRelicaData.Name,

        EnemyType = enemyRelicaData.Type,
        EnemyModifiers = enemyRelicaData.Modifiers,
        IsBoss = string.find(enemyRelicaData.Type, "Boss") ~= nil
    }, 0.5)
end

function Bookkeeping.IncreaseApplyCount(effect: Types.RuleEffect)
    effect.Target:SetAttribute(effect.EffectName .. "ApplyCount", ApplyGate.GetApplyCount(effect) + 1)
end

-- Locks the effect out for its cooldown plus `duration` (how long this application lasts)
function Bookkeeping.ApplyCooldown(effect: Types.RuleEffect, duration: number)
    local cooldown = effect.Cooldown + duration
    for _, cooldownId in ApplyGate.GetCooldownIds(effect) do
        effect.Target:ApplyCooldown(cooldownId, cooldown)
    end
end

function Bookkeeping.ResetCooldown(effect: Types.RuleEffect)
    for _, cooldownId in ApplyGate.GetCooldownIds(effect) do
        effect.Target:ResetCooldown(cooldownId)
    end
end

-- Records a new application. `cooldownDuration` is how long this application lasts, added
-- to the cooldown. Removal from the target's list is tied to the effect's Maid
function Bookkeeping.RecordApply(effect: Types.RuleEffect, cooldownDuration: number)
    local isTransfer = effect.Parameters.Transferred == true
    local target = effect.Target
    local unit = effect.Unit

    effect.AppliedAt = effect.TimeManager.Time

    -- Tied up before it's added, so neither an error below nor a listener removing it
    -- straight away can leave it in the target's list after it's gone (removing one that
    -- isn't listed does nothing)
    effect.Maid:GiveTask(function()
        if target.Alive then
            target:RemoveStatusEffect(effect)
        end
    end)
    target:AddStatusEffect(effect)
    if not next(effect) then
        return
    end

    if not isTransfer then
        Bookkeeping.IncrementQuests(effect)
    end

    if unit and unit.GamePlayerClass and not isTransfer then
        -- Star mission "Debuff at least N enemies" counts unique enemies, not stacks.
        local gamePlayerStats = unit.GamePlayerClass.GamePlayerStats
        if not gamePlayerStats.DebuffedEnemyIds then
            gamePlayerStats.DebuffedEnemyIds = {}
        end

        local enemyId = target:GetId()
        if not gamePlayerStats.DebuffedEnemyIds[enemyId] then
            gamePlayerStats.DebuffedEnemyIds[enemyId] = true
            unit.GamePlayerClass:IncrementGamePlayerStat("TotalDebuffs", 1)
        end

        unit.GamePlayerClass:IncrementGamePlayerStat(`Total{effect.EffectName}Applied`, 1)
    end

    if target and target.Alive and effect.CountTowardCap ~= false then
        Bookkeeping.IncreaseApplyCount(effect)
    end

    if effect.Cooldown and target.Alive then
        Bookkeeping.ApplyCooldown(effect, cooldownDuration)
    end
end

return Bookkeeping
