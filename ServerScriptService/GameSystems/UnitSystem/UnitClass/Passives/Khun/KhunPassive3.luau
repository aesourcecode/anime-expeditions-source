local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")
local Types = require(ReplicatedStorage.Shared.Types)

local PassiveUtils = require(ServerScriptService.GameSystems.UnitSystem.PassiveUtils)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)
type CubeData = { TargetUnit: UnitClass.Class, CubeUnit: UnitClass.Class }
--[[
$KhunCube has $CubeMeter, starting at 0. On attached unit's $RegularAttack:
- Increase $CubeMeter by {1}

At {2} $CubeMeter stacks:
- $KhunCube will explode applying $Stun and dealing {3}% of this unit current damage
]]

return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    local _owner = unit:GetOwner()
    local gameClass: Types.GameClass = unit.GameClass

    local meterPerHit = parameters[1] or 1
    local explodeStacks = parameters[2] or 5
    local explodeDamageMulti = parameters[3] and parameters[3] / 100 or 1

    local function trackCube(cubeData: CubeData)
        local targetUnit = cubeData.TargetUnit
        local cubeUnit = cubeData.CubeUnit

        local cubeMeter = cubeUnit:GetMeter(script.Name, {
            MaxValue = explodeStacks,
            FillGradient = "Blue",
            Passive = parameters.Passive
        })
        cubeUnit.Maid:Add(cubeMeter)

        cubeUnit.Maid:Add(targetUnit.AttackStarted:Connect(function(skillName, attackTyppe)
            if attackTyppe ~= "Default" then
                return
            end
            if not cubeMeter or not next(cubeMeter) then
                return
            end
            cubeMeter:Add(meterPerHit)
        end :: UnitClass.AttackListener))

        cubeUnit.Maid:Add(cubeMeter.Maxed:Connect(function()
            local attackInfo: UnitClass.AttackParams = {
                HitboxType = "Full",
                Damage = unit:GetDamage() * explodeDamageMulti,
                StatusEffects = { ["Stun"] = {} }
            }

            local queuedAttack = PassiveUtils:FollowUp(cubeUnit, "Skill2", -1, attackInfo)
            cubeUnit.Maid:Add(queuedAttack.Stopped:Once(function()
                cubeUnit:Destroy()
            end))
        end))
    end

    maid:Add((unit:GetSignal("CubeAdded") :: UnitClass.Signal<CubeData>):Connect(trackCube))
end
