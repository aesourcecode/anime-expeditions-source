local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")

local PassiveUtils = require(ServerScriptService.GameSystems.UnitSystem.PassiveUtils)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

--[[
    When no $Boss is in this unit's range:
    - This unit will be in $SinbadLightningMode
    In $SinbadLightningMode:
    - Each $RegularAttack chains between {1} enemies
    - Each chain deals {2}% of this unit's current damage
    If there is less than {1} enemies, the chain will bounce between the existing enemy/enemies.
]]

local function getEnemiesAndBossState(unit: UnitClass.Class): ({ UnitClass.Enemy }, boolean)
    local enemies = PassiveUtils:GetEnemiesInRange(unit, {
        SortType = "Progress"
    })
    local hasBoss = false

    for _, enemy in enemies do
        if enemy:IsBoss() then
            hasBoss = true
            break
        end
    end

    return enemies, hasBoss
end

local function shouldEnableLightningMode(unit: UnitClass.Class, hasBoss: boolean): boolean
    return not hasBoss or unit:GetAttribute("FoxMode") == true
end

local function setLightningMode(unit: UnitClass.Class, isEnabled: boolean)
    if unit:GetAttribute("SinbadLightningMode") == isEnabled then
        return
    end

    unit:SetAttribute("SinbadLightningMode", isEnabled)
end

local function getNextChainEnemy(enemies: { UnitClass.Enemy }, chainIndex: number): UnitClass.Enemy?
    if #enemies <= 0 then
        return
    end

    for _ = 1, #enemies do
        local enemyIndex = ((chainIndex - 1) % #enemies) + 1
        local enemy = enemies[enemyIndex]

        if PassiveUtils:IsValidEnemy(enemy) then
            return enemy
        end

        table.remove(enemies, enemyIndex)
        if #enemies <= 0 then
            return
        end
    end
end

return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    local parameters = parameters or {}
    local chainCount = math.max(math.floor(parameters[1] or 1), 1)
    local chainDamageMulti = (parameters[2] or 100) / 100

    local rangeZone = PassiveUtils:CreateZone(unit, {
        Name = script.Name,
        Hidden = true
    })
    maid:Add(rangeZone)

    local function hasBossInRange(): boolean
        for _, enemy in rangeZone.Inside do
            if PassiveUtils:IsValidEnemy(enemy) and enemy:IsBoss() then
                return true
            end
        end
        return false
    end

    local function updateLightningMode()
        setLightningMode(unit, shouldEnableLightningMode(unit, hasBossInRange()))
    end

    maid:Add(task.defer(updateLightningMode))
    maid:Add(rangeZone.Entered:Connect(updateLightningMode))
    maid:Add(rangeZone.Exited:Connect(updateLightningMode))
    maid:Add(unit.AttributeChanged:Connect(function(attributeName)
        if attributeName ~= "FoxMode" then
            return
        end
        updateLightningMode()
    end))

    maid:Add(unit.AttackStarted:Connect(function(attackName, attackType)
        if attackType ~= "Default" then
            return
        end

        local enemies, hasBoss = getEnemiesAndBossState(unit)
        local isLightningMode = shouldEnableLightningMode(unit, hasBoss)
        setLightningMode(unit, isLightningMode)

        if not isLightningMode then
            return
        end
        if #enemies <= 0 then
            return
        end

        local damage = unit:GetDamage() * chainDamageMulti

        for chainIndex = 1, chainCount do
            local enemy = getNextChainEnemy(enemies, chainIndex)
            if not enemy then
                break
            end

            unit:DamageEnemy(enemy, {
                Damage = damage,
                AttackType = "Extra",
                SkillName = attackName
            })
        end
    end :: UnitClass.AttackListener))

    maid:Add(function()
        if not unit or not next(unit) then
            return
        end
        unit:SetAttribute("SinbadLightningMode", nil)
    end)
end
