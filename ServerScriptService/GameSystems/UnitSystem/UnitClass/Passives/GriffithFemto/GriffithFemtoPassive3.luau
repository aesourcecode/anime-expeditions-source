local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")

local PassiveUtils = require(ServerScriptService.GameSystems.UnitSystem.PassiveUtils)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

--[[
For every $GriffithFemtoMeter stack:

- Increase the damage of this unit's $Distortion by {1}%

At {2} $GriffithFemtoMeter stacks:

- All enemies in range will take {3}% of this unit's current damage per second for {4}
  seconds
- After {4} seconds reset $GriffithFemtoMeter back to 0
]]

return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    local parameters = parameters or {}
    local distortionDamageIncrease = parameters[1] and parameters[1] / 100 or 0.01
    local meterRequirement = parameters[2] or 100
    local damageMulti = parameters[3] and parameters[3] / 100 or 0.1
    local duration = parameters[4] or 5
    local activeMaid = nil

    local thread = task.spawn(function()
        local meter = unit:WaitForMeter("GriffithFemtoMeter")
        if not meter then
            return
        end

        local function updateDistortionDamage()
            unit.DistortionDamageMult = 1 + (meter:GetValue() * distortionDamageIncrease)
        end

        local function damageEnemies()
            local damage = unit:GetDamage() * damageMulti

            for _, enemy in PassiveUtils:GetEnemiesInRange(unit) do
                if not PassiveUtils:IsValidEnemy(enemy) then
                    continue
                end

                unit:DamageEnemy(enemy, {
                    Damage = damage,
                    AttackType = "Extra",
                    SkillName = script.Name
                })
            end
        end

        local function tryActivate()
            if activeMaid then
                return
            end
            if meter:GetValue() < meterRequirement then
                return
            end

            activeMaid = Maid.new()
            maid.GriffithFemtoPassive3 = activeMaid

            local ticks = 0
            local maxTicks = math.max(math.floor(duration), 1)

            activeMaid:Add(PassiveUtils:RunInterval(unit, 1, function()
                ticks += 1
                damageEnemies()

                if ticks >= maxTicks then
                    meter:Empty()
                    activeMaid:Destroy()
                    maid.GriffithFemtoPassive3 = nil
                    activeMaid = nil
                end
            end))
        end

        updateDistortionDamage()
        tryActivate()

        maid:Add(meter.Changed:Connect(function()
            updateDistortionDamage()
            tryActivate()
        end))
    end)
    maid:Add(thread)

    maid:Add(function()
        unit.DistortionDamageMult = nil
    end)
end
