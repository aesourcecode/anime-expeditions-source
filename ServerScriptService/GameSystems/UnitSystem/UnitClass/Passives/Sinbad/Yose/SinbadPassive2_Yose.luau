local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")

local PassiveUtils = require(ServerScriptService.GameSystems.UnitSystem.PassiveUtils)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

--[[
    When a boss is in this units range:
    - $FoxMode is active
    Does not deactivate $LightningDjinn

    $FoxMode:
    - Increase Damage by {1}%
    - Attacks apply $Freeze
    - This unit auto targets the boss

    After $Freeze effect wears off:
    - Permanently slow the enemy by {2}%
        (Can't stack)

    The chain from $LightningDjinn can't apply $Freeze
]]

local function isDefaultAttack(attackType: string?): boolean
    return attackType == nil or attackType == "Default"
end

local function getBossesInRange(unit: UnitClass.Class): { UnitClass.Enemy }
    local enemies = PassiveUtils:GetEnemiesInRange(unit, {
        SortType = "Progress"
    })
    local bosses = {}

    for _, enemy in enemies do
        if PassiveUtils:IsValidEnemy(enemy) and enemy:IsBoss() then
            table.insert(bosses, enemy)
        end
    end

    return bosses
end

local function hasBossInZone(rangeZone): boolean
    for _, enemy in rangeZone.Inside do
        if PassiveUtils:IsValidEnemy(enemy) and enemy:IsBoss() then
            return true
        end
    end
    return false
end

local function applyPermanentSlow(enemy: UnitClass.Enemy, slowMulti: number)
    if enemy:GetAttribute("SinbadFoxModeSlow") then
        return
    end

    enemy:SetAttribute("SinbadFoxModeSlow", true)
    enemy:AddDebuff("Speed", slowMulti)
end

return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    local parameters = parameters or {}
    local damageIncrease = (parameters[1] or 0) / 100
    local slowMulti = (parameters[2] or 0) / 100
    local activeDamageBuff = nil

    local rangeZone = PassiveUtils:CreateZone(unit, {
        Name = script.Name,
        Hidden = true
    })
    maid:Add(rangeZone)

    local function setFoxMode(isEnabled: boolean)
        if unit:GetAttribute("FoxMode") ~= isEnabled then
            unit:SetAttribute("FoxMode", isEnabled)
        end

        if isEnabled then
            if not activeDamageBuff or not next(activeDamageBuff) then
                activeDamageBuff = unit:ApplyBuff(unit, {
                    Stat = "Damage",
                    Type = "Multiply",
                    Value = damageIncrease,
                    SourceText = "$" .. script.Name
                })
                maid.FoxModeDamageBuff = activeDamageBuff
            elseif activeDamageBuff:GetValue() ~= damageIncrease then
                activeDamageBuff:SetValue(damageIncrease)
            end
            return
        end

        maid.FoxModeDamageBuff = nil
        activeDamageBuff = nil
    end

    local function updateFoxMode()
        setFoxMode(hasBossInZone(rangeZone))
    end

    maid:Add(task.defer(updateFoxMode))
    maid:Add(rangeZone.Entered:Connect(updateFoxMode))
    maid:Add(rangeZone.Exited:Connect(updateFoxMode))

    maid:Add(unit:BeforeAttackStarted(function(attackParams: UnitClass.AttackParams)
        if not unit:GetAttribute("FoxMode") then
            return
        end
        if not isDefaultAttack(attackParams.AttackType) then
            return
        end

        local bosses = getBossesInRange(unit)
        local boss = bosses[1]
        if not boss then
            return
        end

        attackParams.TargetId = boss:GetId()
    end))

    maid:Add(unit:BeforeDamageDealt(function(damageInfo)
        if not unit:GetAttribute("FoxMode") then
            return
        end
        if damageInfo.AttackType ~= "Default" then
            return
        end

        local enemy = damageInfo.Enemy
        if not PassiveUtils:IsValidEnemy(enemy) then
            return
        end

        local freezeEffect = unit:ApplyStatusEffect(enemy, "Freeze", {})
        if not freezeEffect or not next(freezeEffect) then
            return
        end

        maid:Add(freezeEffect.Ended:Once(function(isAlive)
            if not isAlive then
                return
            end
            if not PassiveUtils:IsValidEnemy(enemy) then
                return
            end

            applyPermanentSlow(enemy, slowMulti)
        end))
    end))

    maid:Add(function()
        if not unit or not next(unit) then
            return
        end
        unit:SetAttribute("FoxMode", nil)
    end)
end
