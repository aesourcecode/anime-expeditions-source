local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")

local PassiveUtils = require(ServerScriptService.GameSystems.UnitSystem.PassiveUtils)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

--[[
At {1} $EnelMeter stacks:
- Summon a $LightningStrike at this unit's position On $LightningStrike:
- Deal {2}% of this unit's current damage and apply $Electricity to all enemies in this
  unit's range
- Leave $ElectricResidue on the ground that will despawn after {3} seconds
  $ElectricResidue will:
- Keep $Electricity permanently active on enemy until enemy has left range or it has
  despawned
]]

return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    local parameters = parameters or {}
    local meterRequirement = parameters[1] or 100
    local damageMulti = parameters[2] and parameters[2] / 100 or 1
    local residueDuration = parameters[3] or 5
    local triggered = false

    local residueMaid = Maid.new()
    maid:Add(residueMaid)

    local function createResidue(strikeCFrame: CFrame)
        local residue = PassiveUtils:CreateZone(unit, {
            Name = "ElectricResidue",
            CFrame = strikeCFrame,
            Color = Color3.new(0.254902, 0.729412, 1)
        })
        residueMaid:Add(residue)

        local appliedEffects = {}
        residueMaid:Add(PassiveUtils:RunInterval(unit, 0.5, function()
            for _, enemy in residue.Inside do
                if enemy:HasStatusEffect("Electricity") then
                    continue
                end
                appliedEffects[enemy] = unit:ApplyStatusEffect(enemy, "Electricity", {
                    Duration = 999_999,
                    Cooldown = 0,
                    IgnoreCooldown = true
                })
            end
        end, unit.MatchTimeManager))

        residueMaid:Add(residue.Exited:Connect(function(enemy)
            local statusEffect = appliedEffects[enemy]
            if statusEffect and next(statusEffect) then
                statusEffect:Destroy()
            end
            appliedEffects[enemy] = nil
        end))

        residueMaid:Add(function()
            for enemy, statusEffect in appliedEffects do
                if statusEffect and next(statusEffect) then
                    statusEffect:Destroy()
                end
            end
            table.clear(appliedEffects)
        end)

        residueMaid:Add(unit.MatchTimeManager:Delay(residueDuration, function()
            residueMaid:Destroy()
        end))
    end

    local function lightningStrike()
        if triggered then
            return
        end
        triggered = true

        local strikeCFrame = unit:GetCFrame()
        local damage = unit:GetDamage() * damageMulti

        unit:CastVFX({
            SkillName = "LightningStrike",
            VFXName = "Enel",
            TargetCFrame = strikeCFrame,
            PlaySeparate = true
        })

        for _, enemy in PassiveUtils:GetEnemiesInRange(unit) do
            if not PassiveUtils:IsValidEnemy(enemy) then
                continue
            end

            unit:DamageEnemy(enemy, {
                Damage = damage,
                AttackType = "Extra",
                SkillName = "LightningStrike"
            })
            unit:ApplyStatusEffect(enemy, "Electricity")
        end

        createResidue(strikeCFrame)
    end

    local enelMeter = unit:WaitForMeter("EnelPassive1")

    maid:Add(enelMeter.Changed:Connect(function()
        if enelMeter:GetValue() >= meterRequirement then
            lightningStrike()
            enelMeter:Empty()
        end
    end))

    maid:Add(enelMeter.Emptied:Connect(function()
        residueMaid:Destroy()
        triggered = false
    end))

    if enelMeter:GetValue() >= meterRequirement then
        lightningStrike()
    end
end
