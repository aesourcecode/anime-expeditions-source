local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")

local PassiveUtils = require(ServerScriptService.GameSystems.UnitSystem.PassiveUtils)
local StarrkKit = require(ServerScriptService.GameSystems.UnitSystem.UnitClass.Passives.Starrk.StarrkKit)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

--[[
This unit stops attacking for {1}s. After {1}s:
- Performs a modified version of $StarrkEVO_Skill3 that fires constantly for {2}s, dealing
  {3}% of this unit's damage per second
- Inflicts $ManaBurn for {4}% at {5} ticks over {6} seconds
- This ability always crits and is treated with the same effects as the 5th attack of
  $StarrkPassive1
]]

local Ability = {}

-- Auto waits for a target, so its use isn't spent aiming at nothing
function Ability.CanAutoUse(unit: UnitClass.Class): boolean
    return unit:FindTarget() ~= nil
end

-- The shot frame of UnitVisualEffects/Starrk/StarrkAbility1 (forked from Skill3), where
-- it holds the pose for the firing time
local SHOT_TIME = 63 / 60

-- Shows the finisher bonuses and its hitbox while it fires (StarrkKit.ShowFinisher)
local FINISHER_DISPLAY_OWNER = "StarrkAbility1"

-- Treated as the 5th attack: $StarrkPassive2's bonuses and $StarrkPassive3's wolves,
-- without counting toward (or resetting) $StarrkPassive1's cycle. Nothing but removing
-- the unit ends it: stuns are ignored, and it isn't on the ability maid, so losing the
-- ability doesn't cut it
function Ability.Start(unit: UnitClass.Class, parameters, _abilityMaid: Maid.Class)
    local parameters = parameters or {}
    local windupDuration = parameters[1] or 5
    local fireDuration = parameters[2] or 8
    local damagePerSecond = parameters[3] and parameters[3] / 100 or 0.5
    local manaBurnDamage = parameters[4] and parameters[4] / 100 or 0.5
    local manaBurnTicks = parameters[5] or 6
    local manaBurnDuration = parameters[6] or 6

    -- A re-run replaces the previous cast, whose cleanup resumes its own pause
    local castMaid = Maid.new()
    unit.Maid.StarrkZeroMachineGun = castMaid

    -- No attacks for the wind-up and the firing; attacks still in flight stop too
    unit:PauseAttackLoop()
    unit:ClearQueuedAttacks()
    unit:StopAttack()

    castMaid:Add(function()
        if not next(unit) or unit.IsDestroying then
            return
        end
        StarrkKit.HideFinisher(unit, FINISHER_DISPLAY_OWNER)
        unit:ResetTarget()
        unit:ClearQueuedAttacks()
        unit:ResumeAttackLoop()
    end)

    local burnedEnemies = {}

    -- He aims once the VFX starts (at his target then, or the first one found after) and
    -- holds it, so the held VFX pose and his facing stay in sync: the hitbox fires along
    -- that aim every tick. Before that he turns freely, as there's nothing on screen to
    -- fall out of sync with. A target position without a target id keeps the client from
    -- turning him
    local aimStarted = false
    local aimPosition: Vector3? = nil
    -- The enemy aimed at, for $StarrkPassive3's wolves: he holds no target id while
    -- firing
    local aimTargetId: string? = nil

    local function holdAim()
        if not aimStarted then
            return
        end
        if not next(unit) or unit.IsDestroying then
            return
        end
        if not aimPosition then
            -- Within his range: infinite range only extends the hitbox
            local target = unit:FindTarget()
            aimPosition = target and target:GetCFrame().Position
            aimTargetId = target and target:GetId()
        end
        if not aimPosition then
            return
        end

        unit:SetTargetID(nil)
        unit:SetTargetPosition(aimPosition)
    end

    -- Starts so its shot frame lands on the first tick
    castMaid:Add(unit.TimeManager:Delay(math.max(windupDuration - SHOT_TIME, 0), function()
        aimStarted = true
        holdAim()

        unit:CastVFX({
            SkillName = script.Name,
            Persistent = true,
            Duration = fireDuration
        })
    end))

    -- A stun resets his target right after Stunned fires
    castMaid:Add(unit.Stunned:Connect(function()
        task.defer(holdAim)
    end))

    -- The finisher bonuses add into his buffs like any buff would, for this ability only.
    -- Also what the AOE indicator shows while it fires
    local function getHitbox(): (string?, number?, { [string]: number })
        local buffedStats = unit:GetStatsWithBuffs(StarrkKit.GetFinisherBuffs(unit))
        local currentHitboxSize = unit:GetStat("HitboxSize") or 0
        local aoeScale = if currentHitboxSize > 0
            then (buffedStats.HitboxSize or currentHitboxSize) / currentHitboxSize
            else 1

        local skillHitbox = PassiveUtils:GetSkillHitbox(unit, StarrkKit.Skills.ZeroMachineGun)
        return skillHitbox.HitboxType, skillHitbox.HitboxSize and skillHitbox.HitboxSize * aoeScale, buffedStats
    end

    local function fireTick(tickDuration: number)
        holdAim()
        if not aimPosition then
            return
        end

        local hitboxType, hitboxSize, buffedStats = getHitbox()
        local hitboxResult = unit:CastHitbox({
            TargetCFrame = CFrame.new(aimPosition),
            HitboxType = hitboxType,
            HitboxSize = hitboxSize,
            Range = if StarrkKit.GetFinisherBonuses(unit).InfiniteRange then UnitClass.INFINITE_RANGE else nil
        })

        local damage = unit:GetDamage(buffedStats.Damage) * damagePerSecond * tickDuration
        unit:DamageEnemiesFromID(hitboxResult, {
            Damage = unit:GetCritDamage(damage),
            IsCrit = true,
            HitboxType = hitboxType,
            AttackType = "Ability",
            SkillName = script.Name
        })

        -- Once per enemy per cast
        for enemyId in hitboxResult do
            local enemy = unit:GetEnemyFromId(enemyId)
            if not PassiveUtils:IsValidEnemy(enemy) then
                continue
            end
            if burnedEnemies[enemy] then
                continue
            end

            burnedEnemies[enemy] = true
            unit:ApplyStatusEffect(enemy, "ManaBurn", {
                Damage = unit:GetDamage(),
                Scaling = manaBurnDamage,
                Ticks = manaBurnTicks,
                Duration = manaBurnDuration,
                IgnoreCooldown = true
            })
        end
    end

    castMaid:Add(task.spawn(function()
        unit.TimeManager:Wait(windupDuration)
        if not next(unit) then
            return
        end

        StarrkKit.ShowFinisher(unit, FINISHER_DISPLAY_OWNER, fireDuration, function()
            local hitboxType, hitboxSize = getHitbox()
            return hitboxType, hitboxSize
        end)
        StarrkKit.GetFinisherSignal(unit):Fire({ TargetId = aimTargetId })

        local elapsed = 0
        while elapsed < fireDuration do
            local tickDuration = math.min(1, fireDuration - elapsed)
            fireTick(tickDuration)

            unit.TimeManager:Wait(tickDuration)
            elapsed += tickDuration
        end

        table.clear(burnedEnemies)
        if unit.Maid.StarrkZeroMachineGun == castMaid then
            unit.Maid.StarrkZeroMachineGun = nil
        end
    end))
end

return Ability
