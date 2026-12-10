local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")
local Types = require(ReplicatedStorage.Shared.Types)

local PassiveUtils = require(ServerScriptService.GameSystems.UnitSystem.PassiveUtils)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

--[[
    At {1} Charges, cast $Voltraak
    - Line AoE at {2}% current damage

    At {3} Charges, cast $Vhalzanbel
    - Circle AoE at {4}% current damage, and inflict $ManaBurn

    At {5} Charges, cast $Jundrathym
    - Full AoE at {6}% current damage
]]

return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    local thread = task.spawn(function()
        local _owner = unit:GetOwner()
        local gameClass: Types.GameClass = unit.GameClass

        local meter = unit:WaitForMeter("FrierenPassive1")

        local attacksInfo = {
            [parameters[1] or 1] = {
                Name = "Voltraak",
                HitboxType = "Line",
                HitboxSize = 7,
                DamageMulti = parameters[2] and parameters[2] / 100 or 0.2
            },

            [parameters[3] or 2] = {
                Name = "Vhalzanbel",
                HitboxType = "Circle",
                HitboxSize = 9,
                DamageMulti = parameters[4] and parameters[4] / 100 or 0.2,
                StatusEffects = { ["ManaBurn"] = {} }
            },

            [parameters[5] or 3] = {
                Name = "Jundrathym",
                HitboxType = "Full",
                DamageMulti = parameters[6] and parameters[6] / 100 or 0.2
            }
        }

        maid:Add(meter.Changed:Connect(function(charges)
            local attackInfo = attacksInfo[charges]
            if not attackInfo then
                return
            end

            local chargesMulti = unit:GetAttribute("OverchargeMulti") or 1
            local followup = PassiveUtils:FollowUp(unit, attackInfo.Name, -1, {
                Damage = unit:GetDamage() * attackInfo.DamageMulti * chargesMulti,
                HitboxType = attackInfo.HitboxType,
                HitboxSize = attackInfo.HitboxSize,
                StatusEffects = attackInfo.StatusEffects
            })
            maid.NewAttack = followup.Maid

            local cleanup = unit:SetOverridedStats({
                HitboxType = attackInfo.HitboxType,
                HitboxSize = attackInfo.HitboxSize
            })

            unit.Maid:Add(followup.Stopped:Once(function()
                if cleanup then
                    cleanup()
                    cleanup = nil
                end
            end))
        end))
    end)
    maid:Add(thread)
end
