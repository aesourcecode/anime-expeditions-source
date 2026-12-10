local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")

local PassiveUtils = require(ServerScriptService.GameSystems.UnitSystem.PassiveUtils)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

--[[
At {1} $EnelMeter stacks:
- Unlock $EnelAbility1
- Summon $EnelCloud within this unit's range every {2} seconds

$EnelCloud will:
- Target a random enemy within this unit's range
- Deal {3}% of this unit's damage in {4} range

If $EnelCloud attacks an enemy without $Electricity applied:
- Apply an additional stack of $Electricity
]]

return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    local parameters = parameters or {}
    local meterRequirement = parameters[1] or 50
    local cloudInterval = parameters[2] or 1
    local cloudDamage = parameters[3] and parameters[3] / 100 or 1
    local cloudRange = parameters[4] or 10
    local random = Random.new()
    local active = false
    local cloudMaid = Maid.new()
    maid:Add(cloudMaid)

    local function attackWithCloud()
        local searchParams

        if unit.CloudTargetCFrame then
            searchParams = { Range = cloudRange, Origin = unit.CloudTargetCFrame }
        end

        local enemies = PassiveUtils:GetEnemiesInRange(unit, searchParams)
        if #enemies <= 0 then
            return
        end

        local targetEnemy = enemies[random:NextInteger(1, #enemies)]
        if not PassiveUtils:IsValidEnemy(targetEnemy) then
            return
        end

        local targetCFrame = targetEnemy:GetCFrame()
        unit:SetAttribute("EnelCloudCFrame", targetCFrame)

        unit:CastVFX({
            SkillName = "LightningStrikeDelayed",
            VFXName = "Enel",
            TargetCFrame = targetCFrame,
            PlaySeparate = true
        })

        cloudMaid:Add(unit.TimeManager:Delay(1, function()
            local damage = unit:GetDamage() * cloudDamage
            local cloudEnemies = PassiveUtils:GetEnemiesInRange(unit, {
                Range = cloudRange,
                Origin = targetCFrame
            })

            for _, enemy in cloudEnemies do
                if not PassiveUtils:IsValidEnemy(enemy) then
                    continue
                end

                unit:DamageEnemy(enemy, {
                    Damage = damage,
                    AttackType = "Extra",
                    SkillName = "EnelCloud"
                })

                if not enemy:HasStatusEffect("Electricity") then
                    unit:ApplyStatusEffect(enemy, "Electricity")
                end
            end

            unit:SetAttribute("EnelCloudCFrame", nil)
        end))

        cloudMaid:Add(function()
            unit:SetAttribute("EnelCloudCFrame", nil)
        end)

        return true
    end

    unit.SetCloudTarget = function(cf: CFrame)
        unit.CloudTargetCFrame = cf
        cloudMaid.Zone = nil
        if not cf then
            return
        end

        local newZone = PassiveUtils:CreateZone(unit, {
            CFrame = cf,
            Size = cloudRange,
            ConstantSize = true,
            Color = Color3.new(0.254902, 0.729412, 1)
        })
        cloudMaid.Zone = newZone
    end

    maid:Add(function()
        unit.SetCloudTarget(nil)
        unit.SetCloudTarget = nil
    end)

    local function activate()
        if active then
            return
        end
        active = true

        local newTimer = unit:GetTimer(script.Name, {
            Interval = cloudInterval,
            FillGradient = "Storm",
            Passive = parameters.Passive
        })
        cloudMaid:Add(newTimer)

        cloudMaid:Add(newTimer.Ticked:Connect(function()
            local success = attackWithCloud()
            if not success then
                newTimer:AddProgress(cloudInterval - 1)
            end
        end))

        newTimer:AddProgress(cloudInterval)
    end

    local enelMeter = unit:WaitForMeter("EnelPassive1")

    maid:Add(enelMeter.Changed:Connect(function()
        if enelMeter:GetValue() >= meterRequirement then
            activate()
        end
    end))

    maid:Add(enelMeter.Emptied:Connect(function()
        cloudMaid:Destroy()
        active = false
    end))

    if enelMeter:GetValue() >= meterRequirement then
        activate()
    end
end
