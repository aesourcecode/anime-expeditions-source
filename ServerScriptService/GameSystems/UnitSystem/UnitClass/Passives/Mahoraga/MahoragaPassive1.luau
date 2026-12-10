local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")
local Types = require(ReplicatedStorage.Shared.Types)

local PassiveUtils = require(ServerScriptService.GameSystems.UnitSystem.PassiveUtils)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

--[[

]]

return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    local _owner = unit:GetOwner()
    local gameClass: Types.GameClass = unit.GameClass

    local offset = CFrame.new(0.1, 3, 0.1)
    local relocationInterval = parameters[1] or 10
    local damagePerTakedown = parameters[2] and parameters[2] / 100 or 0.01
    local damagePerTakedownCap = parameters[3] and parameters[3] / 100 or 1

    -- // Make unit stun Immune
    unit:SetStunImmune(true)

    -- // Relocate
    local function relocate()
        local targetPriority = unit:GetTargetPriority()
        local target = unit:FindTarget(targetPriority, 99_999)
        if not target or not next(target) then
            return false
        end

        local targetCFrame = target:GetCFrame()
        local relocationCFrame = CFrame.new(targetCFrame.Position) * offset

        maid:Add(task.spawn(function()
            unit:ResetTarget()
            unit:PauseAttackLoop()

            unit:CastVFX({ SkillName = "RelocateStart", TargetCFrame = relocationCFrame })
            unit.TimeManager:wait(1.3)
            unit:SetCFrame(relocationCFrame, true)

            -- Stun enemies on relocation
            maid:Add(task.defer(function()
                unit.TimeManager:wait(0.5)
                unit:ResumeAttackLoop()
                local enemiesInRange = PassiveUtils:GetEnemiesInRange(unit, { Origin = relocationCFrame })
                for _, enemy in enemiesInRange do
                    unit:ApplyStatusEffect(enemy, "Stun")
                end
            end))
        end))

        return true
    end

    -- Relocate for the first time
    relocate()

    -- Relocate on interval
    local timer = unit:GetTimer("Relocate", {
        DisplayName = "Relocate",
        Interval = relocationInterval,
        FillGradient = "Grey",
        Passive = parameters.Passive
    })

    timer.Ticked:Connect(function()
        local success = relocate()
        if success then
            return
        end
        timer:AddProgress(relocationInterval - 1)
    end)

    -- // Takedown Bonus damage
    local buff = nil
    local totalTakedowns = 0
    local function updateBuff()
        local newValue = math.min(damagePerTakedownCap, totalTakedowns * damagePerTakedown)

        if buff and buff:GetValue() ~= newValue then
            buff:SetValue(newValue)
            return
        end

        if not buff then
            buff = unit:ApplyBuff(unit, {
                Stat = "Damage",
                Type = "Multiply",
                Value = newValue,
                SourceText = "$" .. script.Name
            })
            return
        end
    end

    unit.Takedown:Connect(function()
        totalTakedowns += 1
        updateBuff()
    end)
end
