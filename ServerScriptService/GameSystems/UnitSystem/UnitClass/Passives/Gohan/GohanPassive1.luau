local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")
local Types = require(ReplicatedStorage.Shared.Types)

local PassiveUtils = require(ServerScriptService.GameSystems.UnitSystem.PassiveUtils)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

--[[
    On Upgrade {1}:
    - Transform into $GohanSuper
    - Every {2} $RegularAttacks will deal {3}% of this unit's damage to all enemies within its range
    On Upgrade {4}:
    - Unlock $GohanPassive3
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

    if skinName == "GohanFutureSkin" then
        transformationName = "GohanFutureTransformation"
    end

    return transformationName
end

return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    local _owner = unit:GetOwner()
    local gameClass: Types.GameClass = unit.GameClass

    local form1Upgrade = parameters[1]
    local attacksInterval = parameters[2]
    local baseDmgMulti = parameters[3] / 100

    local passive3Params = unit:GetPassiveParameters("GohanPassive3")
    local transformedDamageMutl = passive3Params[5] and passive3Params[5] / 100 or 0.1
    local transformedInterval = passive3Params[4] or 5

    local connection
    connection = unit.Upgraded:Connect(function(upgrade)
        if not connection then
            return
        end
        if upgrade < form1Upgrade then
            return
        end

        connection:Disconnect()
        connection = nil

        local newCounter = unit:GetCounter(script.Name, {
            DisplayName = "Attacks",
            MaxValue = attacksInterval,
            FillGradient = "Red",
            Passive = parameters.Passive
        })
        maid:Add(newCounter)

        unit:Transform({
            TransformationName = getTransformationName(unit),
            VFXName = "GokuSS1",
            SkillName = "Skill4",
            CancelAttack = true,
            Maid = maid
        })

        maid:Add(unit.AttackStarted:Connect(function(attackName, attackType)
            if attackType ~= "Default" then
                return
            end
            newCounter:Add(1)
        end :: UnitClass.AttackListener))

        maid:Add(newCounter.Maxed:Connect(function()
            newCounter:Empty()

            local damageMulti = unit:IsTransformed() and transformedDamageMutl or baseDmgMulti
            for _, enemy in PassiveUtils:GetEnemiesInRange(unit) do
                unit:DamageEnemy(enemy, { Damage = unit:GetDamage() * damageMulti })
            end
        end))

        maid:Add(unit.Transformed:Connect(function()
            local newParams = unit:GetPassiveParameters("GohanPassive3")
            newCounter:SetMax(transformedInterval)
            newCounter.Replica:Set({ "Passive" }, newParams.Passive)
        end))
    end)

    maid:Add(function()
        if connection then
            connection:Disconnect()
            connection = nil
        end
    end)
end
