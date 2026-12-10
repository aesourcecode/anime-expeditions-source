local ServerScriptService = game:GetService("ServerScriptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local EnemyUtils = require(ReplicatedStorage.Shared.EnemyUtils)
local EnemyClass = require(ServerScriptService.GameSystems.EnemySystem.EnemyClass)
local StatusEffectClass = require(script.Parent)

local StatusEffect = {}
StatusEffect.__index = StatusEffect

type Class = typeof(setmetatable({} :: {}, StatusEffect)) & StatusEffectClass.Class

local function isValidEnemy(enemy: EnemyClass.Class?): boolean
    return enemy and enemy.Alive
end

local function isValidUnit(unit): boolean
    return unit and next(unit) and unit:IsActive()
end

local function getPathProgress(enemy: EnemyClass.Class): number
    local cframe = enemy:GetCFrame()
    if not cframe then
        return 0
    end

    return EnemyUtils:GetTotalPathProgress(
        cframe.Position,
        enemy:GetMapID(),
        enemy:GetPathIndex(),
        enemy:GetWaypointIndex(),
        enemy:GetId()
    )
end

local function getNextChainEnemy(unit, currentEnemy: EnemyClass.Class): EnemyClass.Class?
    local currentCFrame = currentEnemy:GetCFrame()
    if not currentCFrame then
        return
    end

    local currentProgress = getPathProgress(currentEnemy)
    local currentPathIndex = currentEnemy:GetPathIndex()
    local closestEnemy = nil
    local closestDistance = math.huge

    for _, enemy in unit:GetEnemiesInRange(5, currentCFrame) do
        if enemy == currentEnemy then
            continue
        end
        if not isValidEnemy(enemy) then
            continue
        end
        if enemy:GetPathIndex() ~= currentPathIndex then
            continue
        end

        local enemyProgress = getPathProgress(enemy)
        if enemyProgress >= currentProgress then
            continue
        end

        local distance = math.abs(currentProgress - enemyProgress)
        if distance < closestDistance then
            closestEnemy = enemy
            closestDistance = distance
        end
    end

    return closestEnemy
end

function StatusEffect.new(enemy: EnemyClass.Class, params: StatusEffectClass.Parameters): Class
    local self = setmetatable(StatusEffectClass.new(enemy, params) :: any, StatusEffect) :: Class
    setmetatable(StatusEffect, StatusEffectClass)

    self.TickDuration = params.TickDuration or self.EffectInfo.TickDuration or self.TickDuration
    self.StunDuration = params.StunDuration or self.EffectInfo.StunDuration or 1
    self.Ticks = 0

    return self
end

function StatusEffect.GetBonus(self: Class, enemy: EnemyClass.Class): number
    local bonus = 0

    for _, statusEffect in enemy.StatusEffects do
        bonus += statusEffect.Parameters.ChainBonus or 0
    end

    return bonus
end

function StatusEffect.ChainLightning(self: Class)
    local unit = self.Unit
    local target = self.Target
    if not isValidUnit(unit) then
        return
    end
    if not isValidEnemy(target) then
        return
    end

    local currentEnemy = target
    local bonusApplied = {}
    local maxChains = 3
    local hitCount = 0

    while hitCount < maxChains and isValidEnemy(currentEnemy) do
        local enemy = getNextChainEnemy(unit, currentEnemy)
        if not enemy then
            break
        end

        unit:DamageEnemy(enemy, {
            Damage = self.Damage * self.Scaling,
            AttackType = "StatusEffect",
            DamageType = "Electricity",
            SkillName = "ElectricityChain",
            AttackId = self.AttackId
        })

        hitCount += 1

        if not bonusApplied[enemy] then
            bonusApplied[enemy] = true
            maxChains += self:GetBonus(enemy)
        end

        currentEnemy = enemy
    end
end

function StatusEffect.Apply(self: Class)
    StatusEffectClass.Apply(self)

    local thread = task.spawn(function()
        local lastTickTime = self.TimeManager.Time

        while self and next(self) and self.IsActive and isValidEnemy(self.Target) do
            if self.TimeManager.Time - lastTickTime < self.TickDuration then
                repeat
                    task.wait()
                until not self
                    or not next(self)
                    or not self.IsActive
                    or not isValidEnemy(self.Target)
                    or self.TimeManager.Time - lastTickTime >= self.TickDuration
            end

            if not self or not next(self) or not self.IsActive or not isValidEnemy(self.Target) then
                break
            end

            local unit = self.Unit
            if isValidUnit(unit) then
                local stunEffect = unit:ApplyStatusEffect(self.Target, "Stun", {
                    Duration = self.StunDuration
                })

                if stunEffect then
                    unit:GetSignal("ElectricityStunned"):Fire(self.Target, stunEffect, self)
                    self:ChainLightning()
                end
            end

            lastTickTime = self.TimeManager.Time
        end
    end)

    self.Maid:Add(function()
        pcall(task.cancel, thread)
    end)
end

return StatusEffect
