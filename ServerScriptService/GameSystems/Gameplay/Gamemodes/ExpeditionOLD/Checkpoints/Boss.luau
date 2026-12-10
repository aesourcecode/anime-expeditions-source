local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Nodes = require(ReplicatedStorage.Nodes)
local Information = require(ReplicatedStorage.Shared.Information)
local BaseNode = require(script.Parent.BaseNode)

local Boss = setmetatable({}, { __index = BaseNode })
Boss.__index = Boss

export type Class =
    typeof(setmetatable(
        {} :: {
            originalWaves: {},
            originalIterationDelay: number
        },
        Boss
    ))
    & BaseNode.Class

function Boss.new(gameClass: BaseNode.Game): Class
    local self: Class = setmetatable(BaseNode.new(gameClass, script.Name) :: any, Boss) :: Class
    self.originalWaves = gameClass.Waves
    self.originalIterationDelay = gameClass.Settings.EnemyIterationDelay
    return self
end

function Boss.Reset(self: Class)
    local gameClass = self.GameClass
    if not gameClass or not next(gameClass) then
        return
    end
    self.Maid:DoCleaning()
    self:RestoreState()
    self.originalWaves = gameClass.Waves
    self.originalIterationDelay = gameClass.Settings.EnemyIterationDelay
end

function Boss.RestoreState(self: Class)
    local gameClass = self.GameClass
    if not gameClass or not next(gameClass) then
        return
    end
    gameClass.Waves = self.originalWaves
    gameClass.Settings.EnemyIterationDelay = self.originalIterationDelay
end

function Boss.OnNodeReached(self: Class)
    self:SpeedBoostDuration(5)
    self:ChangeSpawningPaths()

    if not self:Wait(5) then
        return
    end

    local gameClass = self.GameClass
    local parameters = gameClass:GetParameters()
    gameClass:SetStatus(script.Name)

    self.Maid.BossLogic = self:Delay(0, function()
        self:SendGameWarning({
            Text = "Boss Incoming!",
            SubText = "A powerful presence approaches...",
            Duration = 4,
            UseOsTime = true
        })
        gameClass.Waves = gameClass.MapData.BossWaves or gameClass.Waves
        gameClass.Settings.EnemyIterationDelay = 1.5
        gameClass:SetPaused(false)

        local managesEnemySpawning = self:DoesManageEnemySpawning()
        if not managesEnemySpawning then
            gameClass:SetSpawningPaused(false)
        end
        if not self:Wait(3) then
            return
        end

        local enemy = self:SpawnBoss()

        -- Wait until all bosses are dead Instead of using .Died, because some bosses have
        -- mechanics like splitting that destroys the original boss.
        local gracePeriod = 2
        local emptyFor = 0
        repeat
            if not self:Wait(0.5) then
                return
            end

            local isBossAlive = false
            for _, e in gameClass.Enemies do
                if next(e) and e.Alive and e:IsBoss() then
                    isBossAlive = true
                    break
                end
            end

            emptyFor = isBossAlive and 0 or (emptyFor + 0.5)
        until emptyFor >= gracePeriod

        for _, player in gameClass:GetPlayers() do
            gameClass:SaveCompletionForPlayer(player, true)
            Nodes.QUEST_INCREMENT_OBJECTIVE:InvokeSelf(player, "DefeatExpeditionBoss", 1, parameters)
        end

        if not self:Wait(1) then
            return
        end
        gameClass:ClearEntities()
        self:RestoreState()
        gameClass:SendNodeCompleted(true)
    end)
end

function Boss.GetBossInfo(self: Class)
    local gameClass = self.GameClass
    local enemyType = "Boss C1"
    local batch = { Type = enemyType }
    local waveIndex = gameClass:GetWave()
    local enemyHealth = gameClass:GetEnemyHealth(batch, waveIndex)
    local healthScaling = gameClass:GetHealthScaling(waveIndex)
    local displayName = gameClass:GetEnemyNameFromType(enemyType)
    local modelName = gameClass:GetModelNameFromType(enemyType)
    local path = gameClass:GetEnemySpawnPath(batch)
    local enemyTypeInfo = gameClass:GetEnemyInfoFromType(enemyType)

    return {
        Name = displayName,
        ModelName = modelName,
        Type = enemyType,
        Health = enemyHealth * healthScaling,
        Speed = batch.Speed,
        Shield = batch.Shield,
        Modifiers = batch.Modifiers or {},
        Mechanics = enemyTypeInfo.Mechanics,
        Batch = batch,
        PathIndex = path,
        Wave = waveIndex,
        Scale = 3,
        BypassPause = true
    }
end

function Boss.DoesManageEnemySpawning(self: Class): boolean
    local bossInfo = self:GetBossInfo()
    local mechanics = bossInfo.Mechanics or {}

    for mechanic, data in mechanics do
        local mechanicInfo = Information.GameMechanics:Get(mechanic) or {}
        if mechanicInfo.ManageEnemySpawning then
            return true
        end
    end
    return false
end

function Boss.SpawnBoss(self: Class)
    local gameClass = self.GameClass
    local enemy = gameClass:SpawnEnemy(self:GetBossInfo())
    if not enemy then
        return
    end

    self:Delay(0.1, function()
        enemy:PlayAnimation("BossSummon")
    end)

    self:SendNodeStarted()

    return enemy
end

return Boss
