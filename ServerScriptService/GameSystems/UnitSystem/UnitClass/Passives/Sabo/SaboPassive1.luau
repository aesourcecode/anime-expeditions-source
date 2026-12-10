local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local GeneralUtils = require(ReplicatedStorage.Shared.Utils)
local Maid = require("@packages/Maid")
local Types = require(ReplicatedStorage.Shared.Types)

local PassiveUtils = require(ServerScriptService.GameSystems.UnitSystem.PassiveUtils)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

--[[
    On applying $Fire:
    - Spread to the {1} nearest enemies, that do not have $Fire applied
]]

return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    local _owner = unit:GetOwner()
    local gameClass: Types.GameClass = unit.GameClass

    local applyCap = parameters[1] or 5

    local cooldown = 1
    local lastTime = unit.TimeManager.Time

    maid:Add(unit.StatusEffectApplied:Connect(function(enemy, statusEffect, params)
        local thread = task.defer(function()
            if not PassiveUtils:IsTimePassed(unit, lastTime, cooldown) then
                return
            end
            if not enemy or not next(enemy) then
                return
            end
            local enemyCF = enemy and enemy:GetCFrame() or CFrame.identity
            lastTime = unit.TimeManager.Time

            local applyCount = 0
            if statusEffect.EffectName == "Fire" and not params.IgnoreSignal then
                local enemiesInRange = unit:GetEnemiesInRange()

                if #enemiesInRange > 1 then
                    table.sort(enemiesInRange, function(a, b)
                        local magA = GeneralUtils:GetMagnitude(enemyCF, a:GetCFrame())
                        local magB = GeneralUtils:GetMagnitude(enemyCF, b:GetCFrame())
                        return magA < magB
                    end)
                end

                for _, enemy in enemiesInRange do
                    if not next(enemy) or not enemy.Alive or enemy:HasStatusEffect("Fire") then
                        continue
                    end
                    if applyCount >= applyCap then
                        return
                    end

                    local applied = unit:ApplyStatusEffect(enemy, "Fire", { IgnoreSignal = true })
                    if not applied then
                        continue
                    end
                    applyCount += 1
                end
            end
        end)

        maid:Add(function()
            pcall(task.cancel, thread)
            thread = nil
        end)
    end))
end
