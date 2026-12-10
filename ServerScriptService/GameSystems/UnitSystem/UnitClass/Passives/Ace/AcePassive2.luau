local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")

local PassiveUtils = require(ServerScriptService.GameSystems.UnitSystem.PassiveUtils)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

local MOLTEN_JUSTICE = { "Akainu", "AkainuEVO" }
local WORLDS_STRONGEST = { "Whitebeard", "WhitebeardEVO" }
local FLAME_FIST = "Skill2"
local RAGE_CYCLE_LENGTH = 2

local function isMoltenJustice(target): boolean
    return target.ClassName == "Unit" and table.find(MOLTEN_JUSTICE, target:GetUnitName()) ~= nil
end

return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    local parameters = parameters or {}
    local burnIncrease = (parameters[1] or 50) / 100
    local gameClass = unit.GameClass

    -- The nearest one in this unit's range
    local function findMoltenJustice(): UnitClass.Class?
        local position = unit:GetPosition()
        local nearest, nearestDistance = nil, math.huge

        for _, otherUnit in gameClass:GetGamePlayerUnits() do
            if not table.find(MOLTEN_JUSTICE, otherUnit:GetUnitName()) then
                continue
            end
            if not unit:IsUnitInRange(otherUnit :: UnitClass.Class) then
                continue
            end

            local distance = (otherUnit:GetPosition() - position).Magnitude
            if distance < nearestDistance then
                nearest, nearestDistance = otherUnit, distance
            end
        end

        return nearest
    end

    local function isWorldsStrongestPlaced(): boolean
        for _, otherUnit in gameClass:GetGamePlayerUnits() do
            if table.find(WORLDS_STRONGEST, otherUnit:GetUnitName()) then
                return true
            end
        end
        return false
    end

    PassiveUtils:AttackCycle(unit, maid, {
        Key = script.Name,
        Length = RAGE_CYCLE_LENGTH,

        BeforeAttack = function(attackParams, position)
            if position ~= RAGE_CYCLE_LENGTH or isWorldsStrongestPlaced() then
                return
            end

            local moltenJustice = findMoltenJustice()
            if not moltenJustice then
                return
            end

            local skillHitbox = PassiveUtils:GetSkillHitbox(unit, FLAME_FIST)
            attackParams.SkillName = FLAME_FIST
            attackParams.HitboxType = skillHitbox.HitboxType
            attackParams.HitboxSize = skillHitbox.HitboxSize
            attackParams.TargetUnit = moltenJustice
        end,

        OnAttack = function(attackParams)
            if attackParams.SkillName == FLAME_FIST then
                unit:SetShownSkill(FLAME_FIST, attackParams.HitboxType, attackParams.HitboxSize)
            else
                unit:SetShownSkill(nil)
            end
        end
    })
    maid:Add(function()
        if next(unit) and not unit.IsDestroying then
            unit:SetShownSkill(nil)
        end
    end)

    maid:Add(unit:BeforeAttackDamage(function(attackParams)
        local moltenJustice = attackParams.TargetUnit
        if not moltenJustice then
            return
        end

        if
            isWorldsStrongestPlaced()
            or not PassiveUtils:IsValidUnit(moltenJustice)
            or not unit:IsUnitInRange(moltenJustice)
        then
            attackParams.TargetUnit = nil
        end
    end))

    maid:Add(unit:BeforeStatusEffectApplied(function(effectParams, target)
        if effectParams.EffectName ~= "Fire" or not isMoltenJustice(target) then
            return
        end

        effectParams.Scaling = (effectParams.Scaling or 0) + burnIncrease
    end))
end
