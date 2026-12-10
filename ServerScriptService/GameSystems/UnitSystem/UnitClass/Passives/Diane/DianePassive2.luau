local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")
local Types = require(ReplicatedStorage.Shared.Types)

local PassiveUtils = require(ServerScriptService.GameSystems.UnitSystem.PassiveUtils)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

--[[
On Attack:
- Gain {1} $DianeRock

At {2} $DianeRocks:
- Unleash a $FollowUpAttack throwing all the rocks at the nearest enemy within range
- In Base Form: $DianeRocks deal {3}% of Lady Giant's current damage
- In Giant Form: $DianeRocks Deal {4}% of Lady Giant's current damage $DianeRock stacks
  are reset when swapping forms.
]]

return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    local _owner = unit:GetOwner()
    local gameClass: Types.GameClass = unit.GameClass

    local rocksPerAttack = parameters[1] or 1
    local maxRocks = parameters[2] or 1
    local baseHealthMulti = parameters[3] and parameters[3] / 100 or 1
    local giantHealthMulti = parameters[4] and parameters[4] / 100 or 1

    local followUpHitboxSize = 10
    local followUpHitboxType = "Circle"

    local meter = unit:GetMeter(script.Name, {
        MaxValue = maxRocks,
        FillGradient = "GeoBrown",
        Passive = parameters.Passive
    })
    maid:Add(meter)

    maid:Add(unit.AttackEnded:Connect(function(skillName, attackType)
        if attackType ~= "Default" then
            return
        end
        meter:Add(rocksPerAttack)
    end :: UnitClass.AttackListener))

    maid:Add(meter.Maxed:Connect(function()
        local currentForm = unit.Replica.Data.CurrentForm
        local baseDamage = unit:GetDamage() * baseHealthMulti
        local giantDamage = unit:GetDamage() * giantHealthMulti

        local attackThread = task.spawn(function()
            meter:Empty()

            local cleanup = unit:SetOverridedStats({
                HitboxType = followUpHitboxType,
                HitboxSize = followUpHitboxSize
            })

            local attackParams = {
                TargetingType = "Closest",
                Damage = currentForm == "Giant" and giantDamage or baseDamage,

                HitboxSize = followUpHitboxSize,
                HitboxType = followUpHitboxType
            }

            local followup = PassiveUtils:FollowUp(unit, "RockStorm", -1, attackParams)
            followup.Stopped:Once(function()
                cleanup()
                cleanup = nil
            end)
        end)

        maid:Add(attackThread)
        unit.Maid:Add(attackThread)
    end))
end
