local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local Shared = ReplicatedStorage:WaitForChild("Shared")

local Information = require(Shared:WaitForChild("Information"))
local MaidClass = require("@packages/Maid")
local TagInfo = Information.EnemyModifiers.List.WetGrenadier

local ModifierClass = require(ServerScriptService.GameSystems.EnemySystem.ModifierClass)

local WET = "Wet"

local function getBalloonTarget(grenadier)
    local candidates = {}
    for _, otherEnemy in grenadier:GetEnemiesInRange() do
        if otherEnemy:GetId() ~= grenadier:GetId() and otherEnemy.Alive then
            table.insert(candidates, otherEnemy)
        end
    end
    if #candidates == 0 then
        return nil
    end
    return candidates[math.random(1, #candidates)]
end

local function applyWet(target)
    if not target or not next(target) or not target.Alive then
        return
    end

    -- Required lazily: StatusEffectClass requires EnemyClass, which loads this module
    -- (cycle at load time).
    local StatusEffectClass = require(ServerScriptService.GameSystems.StatusEffectSystem.StatusEffectClass)

    local effectClass = StatusEffectClass.GetClass(WET)
    local statusEffect = effectClass.new(target, {
        EffectName = WET,
        IgnoreCooldown = true,
        IgnoreApplyCount = true,
        TimeManager = target.TimeManager
    })
    if statusEffect:CanApply() then
        statusEffect:Apply()
    else
        statusEffect:Destroy()
    end
end

local function splashWet(centerEnemy, radius)
    for _, otherEnemy in centerEnemy:GetEnemiesInRange(radius) do
        applyWet(otherEnemy)
    end
end

-- Three activations: periodic balloon throw at an enemy, Wet splash on death, and a
-- stunning throw at a unit every StacksPerStunThrow Wet applications received.
return function(enemy: {}, maid: MaidClass.Class, modifier: ModifierClass.Class)
    modifier:OnInterval(TagInfo.ThrowInterval, function()
        local balloonTarget = getBalloonTarget(enemy)
        if not balloonTarget then
            return
        end

        enemy.Replica:FireAllClients("vfx", "WaterBalloon", {
            TargetType = "Enemy",
            TargetId = balloonTarget:GetId()
        })
        splashWet(balloonTarget, TagInfo.SplashRadius)
    end)

    modifier:OnDeath(function()
        enemy.Replica:FireAllClients("vfx", "WetDeathExplosion", {})
        for _, otherEnemy in enemy:GetEnemiesInRange(TagInfo.DeathRadius) do
            if otherEnemy:GetId() ~= enemy:GetId() then
                applyWet(otherEnemy)
            end
        end
    end)

    -- Counter lives in the filter so it advances even when the throw is cancelled.
    local uniqueStacks = 0
    modifier:OnEvent(enemy.StatusEffectAdded, function()
        local eligible = {}
        for _, unit in enemy:CastHitbox({ Radius = TagInfo.UnitThrowRange }) do
            if unit and next(unit) and not unit:IsFarm() then
                table.insert(eligible, unit)
            end
        end
        if #eligible == 0 then
            return
        end

        local unit = eligible[math.random(1, #eligible)]
        enemy:StunUnit(unit, { Duration = TagInfo.UnitStunDuration })
        enemy.Replica:FireAllClients("vfx", "WaterBalloon", {
            TargetType = "Unit",
            UnitId = unit:GetReplicaID()
        })
    end, function(effectName)
        if effectName ~= WET then
            return false
        end
        uniqueStacks += 1
        return uniqueStacks % TagInfo.StacksPerStunThrow == 0
    end, "Throw")
end
