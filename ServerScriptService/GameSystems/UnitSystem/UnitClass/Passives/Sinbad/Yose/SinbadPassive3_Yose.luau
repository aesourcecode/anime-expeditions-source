local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")

local PassiveUtils = require(ServerScriptService.GameSystems.UnitSystem.PassiveUtils)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

--[[
    Every {1} seconds:
    - Lightning Strike summons on a random enemy in this unit's range

    Lightning Strike:
    - Circle AoE
    - Freezes the enemies
    - Chains lightning
]]

local function getStrikeRadius(unit: UnitClass.Class): number
    local range = tonumber(unit:GetStat("Range")) or 0
    local hitboxSize = unit:GetStat("HitboxSize")

    if typeof(hitboxSize) == "number" and hitboxSize > 0 then
        if range > 0 then
            return math.min(hitboxSize, range)
        end
        return hitboxSize
    end

    if typeof(hitboxSize) == "Vector3" then
        return math.max(hitboxSize.X, hitboxSize.Z) / 2
    end

    return range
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

local function damageEnemy(unit: UnitClass.Class, enemy: UnitClass.Enemy, damage: number)
    if not PassiveUtils:IsValidEnemy(enemy) then
        return
    end

    unit:DamageEnemy(enemy, {
        Damage = damage,
        AttackType = "Extra",
        SkillName = "LightningStrike"
    })
end

return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    local parameters = parameters or {}
    local interval = math.max(tonumber(parameters[1]) or 1, 0.1)
    local random = Random.new()

    maid:Add(PassiveUtils:RunInterval(unit, interval, function()
        local enemies = PassiveUtils:GetEnemiesInRange(unit)
        if #enemies <= 0 then
            return
        end

        local targetEnemy = enemies[random:NextInteger(1, #enemies)]
        if not PassiveUtils:IsValidEnemy(targetEnemy) then
            return
        end

        local strikeRadius = getStrikeRadius(unit)
        if strikeRadius <= 0 then
            return
        end

        local damage = unit:GetDamage()
        local strikeEnemies = unit:GetEnemiesInRange(strikeRadius, targetEnemy:GetCFrame())

        if #strikeEnemies <= 0 then
            table.insert(strikeEnemies, targetEnemy)
        end

        for _, enemy in strikeEnemies do
            if not PassiveUtils:IsValidEnemy(enemy) then
                continue
            end

            damageEnemy(unit, enemy, damage)
            unit:ApplyStatusEffect(enemy, "Freeze", {})
        end

        local chainEnemies = table.clone(enemies)
        local chainCount = math.max(#strikeEnemies, 1)

        for chainIndex = 1, chainCount do
            local chainEnemy = getNextChainEnemy(chainEnemies, chainIndex)
            if not chainEnemy then
                break
            end

            damageEnemy(unit, chainEnemy, damage)
        end
    end))
end
