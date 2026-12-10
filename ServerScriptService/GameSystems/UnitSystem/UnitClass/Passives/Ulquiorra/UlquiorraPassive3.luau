local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")

local PassiveUtils = require(ServerScriptService.GameSystems.UnitSystem.PassiveUtils)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

--[[
If $IchigoVasto is on the map:
- $UlquiorraPassive2 will instead target $IchigoVasto, stunning that unit
- Enemies in the radius of the attack are still hit normally
]]

local SKILL_NAME = "Skill3"
local TARGET_NAME = "IchigoVasto"

local function findClosestTarget(unit: UnitClass.Class): UnitClass.Class?
    local origin = unit:GetPosition()
    local closest, closestDistance = nil, math.huge

    -- Phantoms are left out on purpose
    for _, otherUnit in unit.GameClass:GetGamePlayerUnits() do
        if not PassiveUtils:IsValidUnit(otherUnit :: UnitClass.Class) or otherUnit.IsDestroying then
            continue
        end
        if string.find(otherUnit:GetUnitName(), TARGET_NAME, 1, true) ~= 1 then
            continue
        end

        local distance = (otherUnit:GetPosition() - origin).Magnitude
        if distance < closestDistance then
            closest, closestDistance = otherUnit, distance
        end
    end

    return closest
end

return function(unit: UnitClass.Class, _parameters, maid: Maid.Class)
    maid:Add(unit:BeforeAttackStarted(function(attackParams)
        -- Only UlquiorraPassive2's follow-up is redirected, not regular Skill3 attacks
        if not attackParams.UlquiorraPassive2 then
            return
        end

        local target = findClosestTarget(unit)
        if not target then
            return
        end

        -- Circle centres the hitbox on TargetCFrame, so enemies around the target are
        -- still hit
        attackParams.TargetCFrame = target:GetCFrame()
        attackParams.HitboxType = "Circle"
        attackParams.HitboxSize = attackParams.HitboxSize or PassiveUtils:GetSkillHitbox(unit, SKILL_NAME).HitboxSize
        attackParams.UlquiorraStunTarget = target
    end))

    maid:Add(unit.AttackStarted:Connect(function(_skillName, _attackType, attackInfo)
        local target = attackInfo.AttackParams.UlquiorraStunTarget :: UnitClass.Class?
        if not PassiveUtils:IsValidUnit(target) or target.IsDestroying then
            return
        end

        target:Stun({
            Source = unit.ID
        })
    end))
end
