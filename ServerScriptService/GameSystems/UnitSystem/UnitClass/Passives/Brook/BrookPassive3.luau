local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")

local BrookKit = require(script.Parent.BrookKit)
local PassiveUtils = require(ServerScriptService.GameSystems.UnitSystem.PassiveUtils)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)
local ZoneClass = require(ServerScriptService.GameSystems.ZoneSystem.ZoneClass)

--[[
Death Parade: Ice Hell: On attack:
- $FollowUpAttack with $Brook_Skill2

On $FollowUpAttack:
- Creates an area within the AoE that lingers for {1}s. Any enemy that enters this area is
  afflicted with $DeepFreeze for {2}s. When this unit attacks an enemy within this area:
- Extend $DeepFreeze duration by {3}s (Extension Cap: {4})

If this unit attacks an enemy afflicted with $DeepFreeze:
- Deals an additional instance of {5}% damage to hit enemies

Ice Hell follows every basic attack onto its target, for this unit's full damage, with
Skill2's hitbox from its upgrade row. Only one waits at a time, and the AOE indicator
shows its hitbox while it plays. Its area is that hitbox's circle, created as it hits, and
freezes each enemy once as it enters (one already frozen is left as it is).

"Attacks" are this unit's basic attacks and Ice Hell (BrookKit.IsAttackHit), and each
counts once per enemy however many ticks it has. The enemy has to be frozen before the hit
lands: the hit that freezes it ($BrookPassive2's Hero's Melody) neither extends it nor
deals the extra instance. The extra instance is {5}% of this unit's damage.

The cap is how many times one $DeepFreeze can be extended, by any Brook
(DeepFreeze.Extensions). A refresh doesn't reset it; a new $DeepFreeze after it ends
starts from 0.
]]

local AREA_COLOR = Color3.fromRGB(150, 220, 255)

return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    local parameters = parameters or {}
    local areaDuration = parameters[1] or 3
    local deepFreezeDuration = parameters[2] or 2
    local deepFreezeExtension = parameters[3] or 2
    local extensionCap = parameters[4] or 3
    local extraInstanceDamage = parameters[5] and parameters[5] / 100 or 0.3

    local gameClass = unit.GameClass
    if not gameClass then
        return
    end

    -- // Ice Hell
    local function clearHitboxIndicator()
        if not next(unit) or unit.IsDestroying then
            return
        end
        unit:SetHitboxIndicatorOverride(nil)
    end
    maid:Add(clearHitboxIndicator)

    maid:Add(unit.AttackStarted:Connect(function(_skillName, attackType, attackInfo)
        if attackType ~= "Default" then
            return
        end

        local target = unit:GetEnemyFromId(attackInfo.TargetId)
        if not PassiveUtils:IsValidEnemy(target) then
            return
        end

        local followUp = PassiveUtils:QueueSkillFollowUp(unit, {
            SkillName = BrookKit.Skills.IceHell,
            Target = target,
            PendingKey = BrookKit.IceHellPendingKey,
            Maid = maid
        })
        if not followUp then
            return
        end

        -- The AOE indicator shows Ice Hell's hitbox only while it plays (display only,
        -- his stats keep the current skill's)
        followUp.Started:Once(function()
            if not next(unit) or unit.IsDestroying then
                return
            end
            local hitbox = PassiveUtils:GetSkillHitbox(unit, BrookKit.Skills.IceHell)
            unit:SetHitboxIndicatorOverride(hitbox.HitboxType, hitbox.HitboxSize)
        end)
        followUp.Stopped:Once(clearHitboxIndicator)
    end))

    -- // Areas
    local areas: { ZoneClass.Class } = {}

    local function createArea(cframe: CFrame)
        local hitbox = PassiveUtils:GetSkillHitbox(unit, BrookKit.Skills.IceHell)
        local area = ZoneClass.New({
            Name = "IceHell",
            Color = AREA_COLOR,
            CFrame = cframe,
            Size = hitbox.HitboxSize or unit:GetStat("HitboxSize"),
            ConstantSize = true,
            Owner = unit
        })
        area:ConnectTargets(gameClass)
        table.insert(areas, area)

        area.Maid:Add(area.Entered:Connect(function(enemy)
            if not PassiveUtils:IsValidEnemy(enemy) then
                return
            end
            BrookKit.InflictDeepFreeze(unit, enemy, deepFreezeDuration)
        end))
        area.Maid:Add(unit.MatchTimeManager:Delay(areaDuration, function()
            area:Destroy()
        end))
        area.Maid:Add(function()
            local index = table.find(areas, area)
            if index then
                table.remove(areas, index)
            end
        end)
    end

    local function isInArea(enemy: UnitClass.Enemy): boolean
        for _, area in areas do
            if area:IsInRange(enemy) then
                return true
            end
        end
        return false
    end

    -- Where the Ice Hell playing aims, until its hit lands. One plays at a time
    local pendingArea: { AttackId: string, CFrame: CFrame }? = nil

    maid:Add(unit.AttackStarted:Connect(function(skillName, attackType, attackInfo)
        if skillName ~= BrookKit.Skills.IceHell or attackType ~= "FollowUp" then
            return
        end
        pendingArea = { AttackId = attackInfo.AttackId, CFrame = attackInfo.TargetCFrame }
    end))

    maid:Add(unit.AttackTicked:Connect(function(_targetId, _attackDelays, _hitboxResult, attackId)
        if not pendingArea or pendingArea.AttackId ~= attackId then
            return
        end

        local cframe = pendingArea.CFrame
        pendingArea = nil
        createArea(cframe)
    end))

    maid:Add(function()
        for _, area in table.clone(areas) do
            area:Destroy()
        end
    end)

    -- // Hits on frozen enemies [damageInfo] = true for hits on enemies that were frozen
    -- before the hit landed
    local frozenHits = setmetatable({}, { __mode = "k" })

    maid:Add(PassiveUtils:ConnectAttack(unit, nil, function(damageInfo)
        if not BrookKit.IsAttackHit(damageInfo) then
            return
        end

        local enemy = damageInfo.Enemy
        local deepFreeze = BrookKit.GetDeepFreeze(enemy)
        if not deepFreeze then
            return
        end

        if deepFreeze.Extensions < extensionCap and isInArea(enemy) then
            deepFreeze:Extend(deepFreezeExtension)
        end
        frozenHits[damageInfo] = true
    end))

    maid:Add(unit:AfterDamageDealt(function(damageInfo)
        if not frozenHits[damageInfo] then
            return
        end
        frozenHits[damageInfo] = nil

        local enemy = damageInfo.Enemy
        if not PassiveUtils:IsValidEnemy(enemy) then
            return
        end

        unit:DamageEnemy(enemy, {
            Damage = unit:GetDamage() * extraInstanceDamage,
            AttackType = "Extra",
            SkillName = script.Name
        })
    end))
end
