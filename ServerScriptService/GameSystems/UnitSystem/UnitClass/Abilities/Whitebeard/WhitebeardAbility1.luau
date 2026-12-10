const RunService = game:GetService("RunService")

const Maid = require("@packages/Maid")
const PassiveUtils = require("@game/ServerScriptService/GameSystems/UnitSystem/PassiveUtils")
const UnitClass = require("@game/ServerScriptService/GameSystems/UnitSystem/UnitClass")
const WhitebeardTsunami = require("@game/ReplicatedStorage/Shared/WhitebeardTsunami")

const STUN = "Stun"
const DISTORTED = "Distorted"

const Ability = {}

function Ability.Start(unit: UnitClass.Class, parameters: {}, abilityMaid: Maid.Class)
    const damage = unit:GetDamage() * (parameters[1] or 500) / 100
    const stunDuration = parameters[2] or 5
    const distortedDuration = parameters[3] or 6

    const gameClass = unit.GameClass
    const timeManager = unit.TimeManager
    const origin = unit:GetCFrame()

    const function hitEnemy(enemy: UnitClass.Enemy)
        unit:DamageEnemy(enemy, {
            Damage = damage,
            InitialDamage = damage,
            AttackType = "Ability",
            SkillName = script.Name
        })
        if not PassiveUtils:IsValidEnemy(enemy) then
            return
        end

        unit:ApplyStatusEffect(enemy, STUN, { Duration = stunDuration })
        unit:ApplyStatusEffect(enemy, DISTORTED, { Duration = distortedDuration })
    end

    unit:PauseAttackLoop()
    unit:ClearQueuedAttacks()
    unit:StopAttack()

    local isWindingUp = true
    const function finishWindUp()
        if not isWindingUp then
            return
        end
        isWindingUp = false
        if PassiveUtils:IsValidUnit(unit) and not unit.IsDestroying then
            unit:ResumeAttackLoop()
        end
    end
    abilityMaid:Add(finishWindUp)
    abilityMaid:Add(timeManager:Delay(WhitebeardTsunami.AppearTime, finishWindUp))

    unit:CastVFX({
        SkillName = script.Name,
        UnitAttackCFrame = origin,
        Persistent = true,
        Duration = WhitebeardTsunami.EndTime
    })

    const sweep = WhitebeardTsunami.NewSweep()
    const startTime = timeManager.Time

    local isSweeping = true
    local sweepConnection: RBXScriptConnection

    abilityMaid:Add(function()
        if not isSweeping then
            return
        end
        isSweeping = false
        sweepConnection:Disconnect()
        if PassiveUtils:IsValidUnit(unit) and not unit.IsDestroying then
            unit:StopVFX(script.Name)
        end
    end)

    sweepConnection = RunService.Heartbeat:Connect(function()
        const elapsed = timeManager.Time - startTime

        const offsets = {}
        const otherUnits = {}
        for _, enemy in gameClass:GetSpawnedEnemies() do
            if PassiveUtils:IsValidEnemy(enemy) then
                offsets[enemy] = WhitebeardTsunami.GetOffset(origin, enemy:GetCFrame().Position)
            end
        end
        for _, otherUnit in gameClass:GetGamePlayerUnits() do
            if otherUnit ~= unit and not otherUnit.IsDestroying then
                offsets[otherUnit] = WhitebeardTsunami.GetOffset(origin, otherUnit:GetCFrame().Position)
                otherUnits[otherUnit] = true
            end
        end

        for _, target in WhitebeardTsunami.Advance(sweep, elapsed, offsets) do
            if otherUnits[target] then
                unit:ApplyStatusEffectToUnit(target, STUN, { Duration = stunDuration })
            elseif PassiveUtils:IsValidEnemy(target) then
                hitEnemy(target)
            end
        end

        if elapsed >= WhitebeardTsunami.CrossEndTime then
            isSweeping = false
            sweepConnection:Disconnect()
        end
    end)
end

return Ability
