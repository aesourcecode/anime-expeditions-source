local Maid = require("@packages/Maid")
local TableUtils = require("@game/ReplicatedStorage/Shared/Utils/Table")

local PassiveUtils = require("@game/ServerScriptService/GameSystems/UnitSystem/PassiveUtils")
local UnitClass = require("@game/ServerScriptService/GameSystems/UnitSystem/UnitClass")

local FISSURE = "Skill2"
local STUN = "Stun"

type FissureHitbox = { HitboxType: string?, HitboxSize: number? }

return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    local parameters = parameters or {}
    local shieldBypass = (parameters[1] or 50) / 100
    local attacksPerFissure = parameters[2] or 5
    local attackPause = parameters[3] or 3
    local aoeIncrease = (parameters[4] or 50) / 100
    local chargeTime = parameters[5] or 3
    local stunDuration = parameters[6] or 2
    local passiveName = parameters.Passive or script.Name

    maid:Add(unit:BeforeDamageDealt(function(damageInfo)
        damageInfo.TrueDamage = true
        damageInfo.ShieldBypass = shieldBypass
    end))

    const function getFissureHitbox(): FissureHitbox
        const skillHitbox = PassiveUtils:GetSkillHitbox(unit, FISSURE)
        const hitboxSize = skillHitbox.HitboxSize or unit:GetStat("HitboxSize")
        return {
            HitboxType = skillHitbox.HitboxType,
            HitboxSize = hitboxSize and hitboxSize * (1 + aoeIncrease)
        }
    end

    const function performFissure(fissureHitbox: FissureHitbox)
        PassiveUtils:FollowUpNow(unit, FISSURE, nil, {
            SkillName = FISSURE,
            HitboxType = fissureHitbox.HitboxType,
            HitboxSize = fissureHitbox.HitboxSize,
            IsCrit = true,
            StatusEffects = TableUtils.Merge(unit:GetStatusEffects(), { [STUN] = { Duration = stunDuration } }),
            HitsUnits = true
        })
    end

    const function chargeFissure()
        const fissure = Maid.new()
        maid.Fissure = fissure

        const fissureHitbox = getFissureHitbox()
        unit:PauseAttackLoop()
        unit:SetShownSkill(FISSURE, fissureHitbox.HitboxType, fissureHitbox.HitboxSize)
        fissure:Add(function()
            if next(unit) and not unit.IsDestroying then
                unit:SetShownSkill(nil)
                unit:ResumeAttackLoop()
            end
        end)

        const timer = unit:GetTimer(passiveName, {
            Interval = attackPause,
            FillGradient = "White",
            Passive = parameters.Passive
        })
        fissure:Add(timer)
        fissure:Add(timer.Ticked:Once(function()
            maid.Fissure = nil
        end))

        maid.FissureCharge = unit.TimeManager:Delay(chargeTime, function()
            performFissure(fissureHitbox)
        end)
    end

    PassiveUtils:AttackCycle(unit, maid, {
        Key = passiveName,
        Length = attacksPerFissure,

        OnAttack = function(_attackParams, position)
            if position == attacksPerFissure then
                chargeFissure()
            end
        end
    })
end
