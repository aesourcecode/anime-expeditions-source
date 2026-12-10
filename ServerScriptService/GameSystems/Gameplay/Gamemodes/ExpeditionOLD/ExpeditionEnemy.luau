local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")

local EnemyClass = require(ServerScriptService.GameSystems.EnemySystem.EnemyClass)
local EnemyUtils = require(ReplicatedStorage.Shared.EnemyUtils)
local ExpeditionsInfo = require(ReplicatedStorage.Shared.Information.Expeditions)
local GameUpgradesInfo = require(ReplicatedStorage.Shared.Information.GameUpgradesInfo)
local Information = require(ReplicatedStorage.Shared.Information)
local Signal = require("@packages/Signal")
local TableUtils = require(ReplicatedStorage.Shared.Utils.Table)
local Types = require(ReplicatedStorage.Shared.Types)

local random = Random.new()

export type EnemyInfo = EnemyClass.EnemyInfo & {}

local ExpeditionEnemy = {}
ExpeditionEnemy.__index = ExpeditionEnemy

type ExpeditionEnemy = typeof(setmetatable({} :: {}, ExpeditionEnemy))
export type Class = ExpeditionEnemy & EnemyClass.Class

function ExpeditionEnemy.new(enemyInfo: EnemyInfo): Class
    local enemyType = enemyInfo.Type or "Basic 1"
    local isBoss = string.find(enemyType, "Boss") ~= nil
    local baseHealth = enemyInfo.Health

    local enemyHealthBonus = (enemyInfo.EnemyHealthBonus or 0) / 100
    local bossHealthBonus = (enemyInfo.BossHealthBonus or 0) / 100
    local generalElementResistance = (enemyInfo.GeneralElementResistance or 0) / 100
    local generalArchetypeResistance = (enemyInfo.GeneralArchetypeResistance or 0) / 100

    local newHealth = baseHealth
    if not enemyInfo.BypassScaling then
        newHealth = isBoss and baseHealth * (1 + bossHealthBonus) or baseHealth * (1 + enemyHealthBonus)
    end

    local modifiers = enemyInfo.Modifiers or {}
    if enemyInfo.HasActiveProject and not enemyInfo.BypassScaling then
        if random:NextNumber() <= 0.1 then
            table.insert(modifiers, "ExpeditionProject")
        end
    end

    local enemyInfo: EnemyInfo = TableUtils.Merge(enemyInfo, {
        Health = math.floor(newHealth),
        Modifiers = modifiers
    })

    local self = setmetatable(EnemyClass.new(enemyInfo) :: any, ExpeditionEnemy) :: Class
    setmetatable(ExpeditionEnemy, EnemyClass)

    local resistances = self:GetResistances() or {}
    for resistanceType, value in resistances do
        local generalResistance = Information.Archetypes.ArchetypeData[resistanceType] and generalArchetypeResistance
            or generalElementResistance
        self:RemoveResistance(resistanceType, value * generalResistance)
    end

    self.Maid:GiveTask(self.ResistanceAdded:Connect(function(resistanceType, value)
        if value <= 0 then
            return
        end
        local generalResistance = Information.Archetypes.ArchetypeData[resistanceType] and generalArchetypeResistance
            or generalElementResistance
        self:RemoveResistance(resistanceType, value * generalResistance)
    end))

    self.AttackBase = Signal.new()
    self.Maid:GiveTask(self.AttackBase)

    -- self.TimeManager:Delay(0.1, function() self:PlayAnimation("SummonEnemyAnim") end)

    return self
end

-- Override EnemyClass.Finish to start attacking instead of destroying
function ExpeditionEnemy.Finish(self: Class)
    self.Replica:Set({ "Finished" }, true)
    self.Replica:Set({ "Attacking" }, true)

    -- self:SetWalkAnimationName("Walk")
    self.Finished:Fire()

    -- Attack loop
    local spawnInfo = self:GetSpawnInfo()
    if spawnInfo.NoAttacking then
        return
    end

    local lastAttackTime = self.TimeManager.Time
    self.Maid:GiveTask(RunService.Heartbeat:Connect(function()
        if not next(self) or not self.Alive then
            return
        end
        if not getmetatable(self) then
            return
        end

        -- Hit rate
        local hitRate = self:GetHitRate()
        local now = self.TimeManager.Time
        if now - lastAttackTime < hitRate then
            return
        end
        lastAttackTime = now

        -- Perform hit
        self:Hit()
    end))
end

function ExpeditionEnemy.GetHitDamage(self: Class): number
    local finalDamage = self.SpawnInfo.AttackDamage or ExpeditionsInfo.DifficultyInfo[1].AttackDamage
    return finalDamage
end

function ExpeditionEnemy.GetHitRate(self: Class): number
    if self.IsFrozen then
        return math.huge
    end

    local baseHitRate = self.SpawnInfo.AttackRate or ExpeditionsInfo.DifficultyInfo[1].AttackRate
    local slowMulti = self:GetSlowMulti()

    local finalSpeed = baseHitRate * (1 + slowMulti)
    local gameSpeed = self.TimeManager.Speed
    return finalSpeed / gameSpeed
end

function ExpeditionEnemy.CanHit(self: Class): boolean
    local replicaData = self.Replica.Data
    if not replicaData.Attacking then
        return false
    end
    if not replicaData.Finished then
        return false
    end
    if EnemyUtils:IsStunned(replicaData) then
        return false
    end
    if EnemyUtils:IsReversed(replicaData) then
        return false
    end
    return true
end

function ExpeditionEnemy.Hit(self: Class)
    if not next(self) or not self.Alive then
        return
    end
    if not getmetatable(self) then
        return
    end
    if not self:CanHit() then
        return
    end

    local damage = self:GetHitDamage()
    self.AttackBase:Fire(self, damage)

    if not getmetatable(self) then
        return
    end
    self:DisplayDamageIndicator(damage > 20 and "Ovrh" or nil, damage)
end

function ExpeditionEnemy.GetDominantElement(self: Class): string?
    local gameClass = self.GameClass
    if not gameClass or not next(gameClass) then
        return
    end

    local elementCounts = {}
    for _, gamePlayer in gameClass.GamePlayers do
        for _, unit in gamePlayer.GameUnits do
            if not unit or not next(unit) then
                continue
            end
            local element = unit:GetElement()
            if not element then
                continue
            end
            elementCounts[element] = (elementCounts[element] or 0) + 1
        end
    end

    local dominant, highest = nil, 0
    for element, count in elementCounts do
        if count > highest then
            dominant = element
            highest = count
        end
    end

    return dominant
end

function ExpeditionEnemy.GetCalculatedDamage(self: Class, rawDamage: number, damageInfo: Types.DamageInfo): number
    local finalDamage = EnemyClass.GetCalculatedDamage(self, rawDamage, damageInfo)
    if damageInfo.TrueDamage then
        return finalDamage
    end

    local gameClass = self.GameClass
    if not gameClass or not next(gameClass) or not gameClass.GameUpgrades then
        return finalDamage
    end

    local unit = damageInfo and damageInfo.Unit
    if not unit or not next(unit) then
        return finalDamage
    end

    -- Elemental1: 10% more damage from elements enemy isn't resistant to
    if gameClass.GameUpgrades:HasBonus("Elemental1") then
        local element = unit:GetElement()
        if element and self:GetResistance(element) <= 0 then
            local bonusInfo = GameUpgradesInfo:GetBonus("Elemental1")
            finalDamage *= (1 + bonusInfo.DamageMulti / 100)
        end
    end

    -- Elemental2: most used element deals 10% more to all enemies
    if gameClass.GameUpgrades:HasBonus("Elemental2") then
        local dominant = self:GetDominantElement()
        if dominant and unit:GetElement() == dominant then
            local bonusInfo = GameUpgradesInfo:GetBonus("Elemental2")
            finalDamage *= (1 + bonusInfo.DamageMulti / 100)
        end
    end

    return finalDamage
end

-- Adjust DOT damage actively, then back to EnemyClass.TakeDamage
function ExpeditionEnemy.TakeDamage(self: Class, damage: number, damageInfo: Types.DamageInfo?)
    local gameClass = self.GameClass
    local damageInfo = damageInfo or {}

    if not next(self) or not self.Alive then
        warn(`[TakeDamage] called on dead/cleared enemy!`)
        return
    end

    if not damageInfo.TrueDamage and gameClass and next(gameClass) and gameClass.GameUpgrades then
        -- Count unique DOT types currently active on this enemy
        local dotCount = 0
        local seenEffects = {}
        for _, statusEffect in self.StatusEffects do
            local effectName = statusEffect.EffectName
            if seenEffects[effectName] then
                continue
            end
            local effectInfo = Information.StatusEffects.Effects[effectName]
            if not effectInfo then
                continue
            end
            local tags = effectInfo.Tags or {}
            if table.find(tags, "Damage") then
                dotCount += 1
                seenEffects[effectName] = true
            end
        end

        -- Dot1: StatusEffect attacks deal +x% per unique DOT on enemy
        if gameClass.GameUpgrades:HasBonus("Dot1") and damageInfo.AttackType == "StatusEffect" then
            if dotCount > 0 then
                local bonusInfo = GameUpgradesInfo:GetBonus("Dot1")
                damage *= (1 + (dotCount * bonusInfo.DamagePerDOT / 100))
            end
        end

        -- Dot2: x+ unique DOTs marks enemy with Corruption
        local dot2BonusInfo = GameUpgradesInfo:GetBonus("Dot2")
        if gameClass.GameUpgrades:HasBonus("Dot2") then
            if dotCount >= dot2BonusInfo.RequiredDOTs then
                self:AddTags({ "Corruption" })
            else
                self:RemoveTags({ "Corruption" })
            end
        end
        -- Corruption amplifies all incoming damage
        if self:HasTag("Corruption") then
            damage *= (1 + dot2BonusInfo.DamageIncrease / 100)
        end
    end

    return EnemyClass.TakeDamage(self, damage, damageInfo)
end

return ExpeditionEnemy
