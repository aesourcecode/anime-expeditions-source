local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")

local PassiveUtils = require(ServerScriptService.GameSystems.UnitSystem.PassiveUtils)
local StarrkKit = require(script.Parent.StarrkKit)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

--[[
This unit's base SPA cannot go lower than {1}s. This unit's attacks ignore animation lock.

On $Attack:
- Forcibly performs Attack 1
- Increase SPA by +{2}% for every attack performed in the cycle

On 5th $Attack:
- Perform current attack instead of attack 1
- Reset SPA to {3}%
]]

-- Shows the 5th attack's bonuses and hitbox (StarrkKit.ShowFinisher)
local FINISHER_DISPLAY_OWNER = "StarrkPassive1"

return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    local parameters = parameters or {}
    local minimumSPA = parameters[1] or 1
    local spaIncrease = parameters[2] and parameters[2] / 100 or 0.1
    local resetSPA = parameters[3] and parameters[3] / 100 or 0

    local cycleLength = StarrkKit.CycleLength
    local finisherSignal = StarrkKit.GetFinisherSignal(unit)

    -- The slowdown is a normal SPA buff (it adds into his other SPA buffs); the floor is
    -- applied after every buff, so nothing takes his final SPA under it
    local slowdownBuff = PassiveUtils:SelfBuffSlot(unit, maid, {
        Stat = "SPA",
        Type = "Multiply",
        SourceText = "$" .. script.Name,
        StackId = StarrkKit.StackIds.RhythmSPA
    })

    local function setSlowdown(attacksInCycle: number)
        slowdownBuff:Set(resetSPA + attacksInCycle * spaIncrease)
    end

    unit:SetStatFloor("SPA", StarrkKit.StatFloorKey, minimumSPA)
    maid:Add(function()
        if not next(unit) or unit.IsDestroying then
            return
        end
        unit:SetStatFloor("SPA", StarrkKit.StatFloorKey, nil)
        StarrkKit.HideFinisher(unit, FINISHER_DISPLAY_OWNER)
        StarrkKit.SetDefaultHitbox(unit, nil)
    end)

    -- The AOE indicator shows the hitbox of what's firing: attack 1's own, which attacks
    -- 1-4 use, and a finisher's only while it fires (see StarrkKit.ShowFinisher)
    StarrkKit.SetDefaultHitbox(unit, function()
        local skillHitbox = PassiveUtils:GetSkillHitbox(unit, StarrkKit.Skills.Rhythm)
        return skillHitbox.HitboxType, skillHitbox.HitboxSize
    end)

    -- Ignores animation lock: every attack but abilities (follow-ups included) lets the
    -- next one start after SPA while it's still firing. Only default attacks count toward
    -- the cycle
    maid:Add(unit:BeforeAttackStarted(function(attackParams)
        if attackParams.AttackType == "Ability" then
            return
        end
        attackParams.AllowOverlap = true
    end))

    -- A stun cancels the 5th attack, so its bonuses stop showing
    maid:Add(unit.Stunned:Connect(function()
        StarrkKit.HideFinisher(unit, FINISHER_DISPLAY_OWNER)
    end))

    local cycle = PassiveUtils:AttackCycle(unit, maid, {
        Key = script.Name,
        Length = cycleLength,
        Counter = {
            DisplayName = "Attacks",
            FillGradient = "Blue",
            Passive = parameters.Passive
        },

        BeforeAttack = function(attackParams, position)
            if position == cycleLength then
                StarrkKit.ApplyFinisher(unit, attackParams)
                return
            end

            -- Attack 1's own hitbox, not the current upgrade's (Skill2 / Skill3 at later
            -- upgrades)
            local skillHitbox = PassiveUtils:GetSkillHitbox(unit, StarrkKit.Skills.Rhythm)
            attackParams.SkillName = StarrkKit.Skills.Rhythm
            attackParams.HitboxType = skillHitbox.HitboxType
            attackParams.HitboxSize = skillHitbox.HitboxSize
        end,

        OnAttack = function(attackParams, position, attackInfo)
            if position == cycleLength then
                setSlowdown(0)

                -- Shown while it fires: until its last shot lands. Its hitbox type is
                -- pinned by StarrkKit.ApplyFinisher, its size has the bonus AOE
                local hitboxType = attackParams.HitboxType
                local delays = attackInfo.AttackDelays
                StarrkKit.ShowFinisher(
                    unit,
                    FINISHER_DISPLAY_OWNER,
                    delays.DelayBeforeAttack + delays.TotalTickDelay,
                    function()
                        local finisherStats = unit:GetStatsWithBuffs(StarrkKit.GetFinisherBuffs(unit))
                        return hitboxType, finisherStats.HitboxSize
                    end
                )

                finisherSignal:Fire(attackInfo)
                return
            end

            setSlowdown(position)
        end
    })

    -- Upgrades change both hitboxes, and other units' AOE buffs change a finisher's
    local function updateHitboxIndicator()
        StarrkKit.UpdateHitboxIndicator(unit)
    end
    maid:Add(unit.Upgraded:Connect(updateHitboxIndicator))
    maid:Add(unit.StatsChanged:Connect(updateHitboxIndicator))

    -- Restored cycle (e.g. after passives were disabled and enabled again)
    setSlowdown(cycle:GetCount() % cycleLength)
end
