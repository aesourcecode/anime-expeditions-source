local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")
local Types = require(ReplicatedStorage.Shared.Types)

local PassiveUtils = require(ServerScriptService.GameSystems.UnitSystem.PassiveUtils)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

--[[
    This unit has $RageMeter, starting at 0.

    On $RegularAttack:
    - Increase $RageMeter by {1}

    When enemies leave this unit's range:
    - Increase $RageMeter by {2}

    At {3} $RageMeter stacks:
    - Remove $RageMeter
    - Transform this unit into $GohanSuper2

    In $GohanSuper2 form:
    - Increase this unit's damage by {6}%
    - Every {4} $RegularAttacks will deal {5}% of this unit's damage to all enemies within its range
]]

local function getTransformationName(unit: UnitClass.Class)
    local transformationName = "GohanTransformation"
    local skinName = unit:GetSkinName()

    if skinName == "GohanBallinSkin" then
        transformationName = "GohanBallinTransformation"
    end

    if skinName == "GohanMangaSkin" then
        transformationName = "GohanMangaTransformation"
    end

    return transformationName
end

return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    local _owner = unit:GetOwner()
    local gameClass: Types.GameClass = unit.GameClass

    local attackMeterIncrease = parameters[1] or 5
    local enemyMeterIncrease = parameters[2] or 5
    local rageMax = parameters[3] or 100
    local damageBuff = parameters[6] and parameters[6] / 100 or 0.1

    local rageMeter = unit:GetMeter(script.Name, {
        DisplayName = "Rage",
        FillGradient = "Red",
        Passive = parameters.Passive,
        MaxValue = rageMax
    })
    maid:Add(rageMeter)

    local newZone = PassiveUtils:CreateZone(unit, {
        Name = script.Name,
        Hidden = true
    })
    maid:Add(newZone)

    maid:Add(newZone.Exited:Connect(function(enemy)
        if rageMeter and next(rageMeter) then
            rageMeter:Add(enemyMeterIncrease)
        end
    end))

    maid:Add(unit.AttackEnded:Connect(function(skillName, attackType, attackInfo)
        if rageMeter and next(rageMeter) then
            rageMeter:Add(attackMeterIncrease)
        end
    end))

    maid:Add(rageMeter.Maxed:Connect(function()
        rageMeter:Destroy()
        rageMeter = nil

        local transformationData = {
            TransformationName = getTransformationName(unit),
            SkillName = "Skill4",
            CancelAttack = true,
            Maid = maid
        }
        unit:Transform(transformationData)

        maid:Add(unit:ApplyBuff(unit, {
            Stat = "Damage",
            Type = "Multiply",
            Value = damageBuff,
            SourceText = "$" .. script.Name
        }))
    end))
end
