local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local EnemyUtils = require(ReplicatedStorage.Shared.EnemyUtils)

local EnemyClass = require(ServerScriptService.GameSystems.EnemySystem.EnemyClass)
local StatusEffectClass = require(script.Parent)

local StatusEffect = {}
StatusEffect.__index = StatusEffect

--[[
    Hypnosis

    - One instance per enemy. Applying it again while active doesn't add a second one;
      the active one just keeps the stronger Bleach amplification of the two.
    - Bleach amplification: while hypnotised, the enemy takes `Parameters.BleachDamageMulti`
      times damage from $BleachCategory units. Read on every hit, so raising it applies at once.
    - Snap back: the spot where the enemy was hypnotised is remembered. When the effect
      naturally expires, the enemy is moved back there, but only if that spot is behind it.
      An enemy something else already pushed further back (rewind, knockback) stays put.

    Force removal (cleanse / RemoveStatusEffectByName) and death don't snap back:
    the base class only fires `Ended` from its duration thread.
]]

type Class =
    typeof(setmetatable(
        {} :: {
            Initial: {
                PathIndex: number,
                WaypointIndex: number,
                PathProgress: number,
                Reversed: boolean
            }?
        },
        StatusEffect
    ))
    & StatusEffectClass.Class

function StatusEffect.new(enemy: EnemyClass.Class, params: StatusEffectClass.Parameters): Class
    local self = setmetatable(StatusEffectClass.new(enemy, params) :: any, StatusEffect) :: Class
    setmetatable(StatusEffect, StatusEffectClass)

    return self
end

-- // Bleach amplification
function StatusEffect.RaiseBleachDamageMulti(self: Class, multi: number?)
    if not multi then
        return
    end

    local parameters = self.Parameters :: any
    parameters.BleachDamageMulti = math.max(parameters.BleachDamageMulti or 1, multi)
end

function StatusEffect.CanApply(self: Class): boolean
    -- A destroyed effect on a dead enemy is a cleared table; the base check rejects dead
    -- targets
    local existing = self.Target:GetStatusEffectByName(self.EffectName)
    if existing and existing.RaiseBleachDamageMulti then
        existing:RaiseBleachDamageMulti((self.Parameters :: any).BleachDamageMulti)
        return false
    end

    return StatusEffectClass.CanApply(self)
end

-- // Snap back
local function getDistanceTraveled(
    enemy: EnemyClass.Class,
    pathIndex: number,
    waypointIndex: number,
    progress: number,
    reversed: boolean
): number
    return EnemyUtils:GetDistanceTraveled(enemy:GetMapID(), pathIndex, waypointIndex, progress, reversed)
end

function StatusEffect.TeleportBack(self: Class)
    local target = self.Target
    local initial = self.Initial
    if not initial then
        return
    end
    if not target or not next(target) or not target.Alive then
        return
    end

    local replicaData = target.Replica and target.Replica.Data
    if not replicaData then
        return
    end

    -- Enemy was moved by other means; its saved spot no longer means anything.
    if replicaData.ForcedCFrame then
        return
    end
    if replicaData.PathIndex ~= initial.PathIndex then
        return
    end

    local isReversed = EnemyUtils:IsReversed(replicaData)
    local savedDistance =
        getDistanceTraveled(target, initial.PathIndex, initial.WaypointIndex, initial.PathProgress, initial.Reversed)
    local currentDistance =
        getDistanceTraveled(target, replicaData.PathIndex, target:GetWaypointIndex(), target.PathProgress, isReversed)
    if savedDistance >= currentDistance then
        return
    end

    -- PathProgress is mirrored when the enemy flips direction (see
    -- Enemy.UpdateReversedState).
    local pathProgress = initial.PathProgress
    if isReversed ~= initial.Reversed then
        pathProgress = 1 - pathProgress
    end

    target:SetPathPosition(initial.WaypointIndex, pathProgress)
end

function StatusEffect.Apply(self: Class)
    StatusEffectClass.Apply(self)

    local target = self.Target
    if not target or not next(target) or not target.Alive then
        return
    end

    local replicaData = target.Replica.Data
    self.Initial = {
        PathIndex = replicaData.PathIndex,
        WaypointIndex = target:GetWaypointIndex(),
        PathProgress = target.PathProgress,
        Reversed = EnemyUtils:IsReversed(replicaData)
    }

    -- `Ended` fires only when the duration runs out (with the target's alive state).
    self.Maid:Add(self.Ended:Connect(function(alive: boolean?)
        if not alive then
            return
        end
        self:TeleportBack()
    end))

    -- Captured so the hook never indexes a cleared self
    local parameters: any = self.Parameters
    self.Maid:Add(target:BeforeDamageTaken(function(damageInfo)
        local multi = parameters.BleachDamageMulti
        if not multi then
            return
        end

        local sourceUnit = damageInfo.Unit
        if not sourceUnit or not next(sourceUnit) then
            return
        end

        local tags = sourceUnit:GetTags()
        if not tags or not tags.BleachCategory then
            return
        end

        damageInfo.Damage *= multi
    end))
end

function StatusEffect.Destroy(self: Class)
    StatusEffectClass.Destroy(self)
end

return StatusEffect
