local HttpService = game:GetService("HttpService")
local ServerScriptService = game:GetService("ServerScriptService")
local EnemyClass = require(ServerScriptService.GameSystems.EnemySystem.EnemyClass)
local Maid = require("@packages/Maid")

local RESISTANCE_CYCLE = { "Physical", "Magical" }
local Generations = {}

local function GetCollectiveHPPercent(generation): number
    if generation.MaxHP <= 0 then
        return 1
    end
    local total = 0
    for _, hp in generation.CloneHPs do
        total += hp
    end
    return total / generation.MaxHP
end

local function DistributeToClones(generation, callback: (clone: any) -> ())
    for clone in generation.Clones do
        if clone and next(clone) and clone.Alive then
            callback(clone)
        end
    end
end

local function SetArchetypeResistance(generation)
    for _, cleanup in generation.ResistanceCleanups do
        pcall(cleanup)
    end
    table.clear(generation.ResistanceCleanups)

    DistributeToClones(generation, function(clone)
        local cleanup = clone:AddResistance(generation.ResistanceType, generation.ResistanceValue)
        table.insert(generation.ResistanceCleanups, cleanup)
    end)
end

local function DecrementAliveCount(generation)
    generation.AliveCount -= 1
    if generation.AliveCount <= 0 then
        for _, cleanup in generation.ResistanceCleanups do
            pcall(cleanup)
        end
        Generations[generation.GenerationId] = nil
    end
end

local function CreateGeneration(generationId: string, props: {})
    local generation = {
        GenerationId = generationId,
        ThresholdIndex = props.ThresholdIndex or 0,
        Thresholds = props.Thresholds or { 0.8, 0.5, 0.2 },
        Modifiers = props.Modifiers or { "Reinforced", "Soldier", "Veil" },
        RegenModifiers = props.RegenModifiers or {},
        ResistanceType = props.ResistanceType or "Physical",
        ResistanceValue = props.ResistanceValue or math.random(40, 75),
        MaxHP = 0,
        CloneHPs = {},
        Clones = {},
        ResistanceCleanups = {},
        IsSplitting = false,
        AliveCount = 0
    }
    Generations[generationId] = generation
    return generation
end

local ExpeditionFlowerBoss = {}
ExpeditionFlowerBoss.__index = ExpeditionFlowerBoss

export type Class = typeof(setmetatable(
    {} :: {
        Owner: EnemyClass.Class,
        Properties: {}?,
        Maid: Maid.Class,
        GenerationId: string,
        CloneId: string,
        HasSplit: boolean
    },
    ExpeditionFlowerBoss
))

function ExpeditionFlowerBoss.new(owner: EnemyClass.Class, properties: {}?): Class
    local self = setmetatable({
        Owner = owner,
        Properties = properties or {},
        Maid = Maid.new(),
        GenerationId = nil,
        CloneId = nil,
        HasSplit = false
    }, ExpeditionFlowerBoss)
    return self
end

function ExpeditionFlowerBoss.Initialize(self: Class)
    local owner = self.Owner
    local props = self.Properties

    local generationId = props.GenerationId or HttpService:GenerateGUID(false)
    local cloneId = HttpService:GenerateGUID(false)
    self.GenerationId = generationId
    self.CloneId = cloneId
    self.HasSplit = false

    local generation = Generations[generationId]
    if not generation then
        generation = CreateGeneration(generationId, props)
    end

    local maxHp = owner:GetMaxHealth()
    generation.Clones[owner] = true
    generation.CloneHPs[cloneId] = maxHp
    generation.MaxHP += maxHp
    generation.AliveCount += 1

    local resistanceCleanup = owner:AddResistance(generation.ResistanceType, generation.ResistanceValue)
    table.insert(generation.ResistanceCleanups, resistanceCleanup)

    if not props.GenerationId then
        local baseRegen = generation.RegenModifiers[1]
        if baseRegen then
            owner:AddModifiers({ baseRegen })
        end
    end

    local healthConn
    healthConn = owner.HealthChanged:Connect(function(newHealth)
        if self.HasSplit then
            return
        end
        if not owner.Alive then
            return
        end
        if not Generations[generationId] then
            return
        end
        generation.CloneHPs[cloneId] = newHealth or owner:GetHealth()
        self:CheckThreshold()
    end)
    self.Maid:GiveTask(healthConn)

    local destroyedConn
    destroyedConn = owner.Destroyed:Once(function()
        destroyedConn = nil
        if not Generations[generationId] then
            return
        end
        if self.HasSplit then
            return
        end
        generation.Clones[owner] = nil
        generation.CloneHPs[cloneId] = 0
        DecrementAliveCount(generation)
    end)

    owner.Replica:Set({ "Thresholds" }, generation.Thresholds)
end

function ExpeditionFlowerBoss.CheckThreshold(self: Class)
    if not next(self) then
        return
    end

    local generationId = self.GenerationId
    local generation = Generations[generationId]
    if not generation then
        return
    end
    if generation.IsSplitting then
        return
    end

    local nextIndex = generation.ThresholdIndex + 1
    local threshold = generation.Thresholds[nextIndex]
    if not threshold then
        return
    end
    if GetCollectiveHPPercent(generation) > threshold then
        return
    end

    generation.ThresholdIndex = nextIndex
    generation.IsSplitting = true

    local nextResistanceIndex = (nextIndex % #RESISTANCE_CYCLE) + 1
    generation.ResistanceType = RESISTANCE_CYCLE[nextResistanceIndex]
    generation.ResistanceValue = math.random(40, 75)
    SetArchetypeResistance(generation)

    local modifier = generation.Modifiers[nextIndex]
    local oldRegen = generation.RegenModifiers[nextIndex]
    local newRegen = generation.RegenModifiers[nextIndex + 1]

    DistributeToClones(generation, function(clone)
        if oldRegen then
            clone:RemoveModifiers({ oldRegen })
        end
        if newRegen then
            clone:AddModifiers({ newRegen })
        end
    end)

    local anyClone = next(generation.Clones)
    if anyClone and anyClone.GameClass and next(anyClone.GameClass) then
        anyClone.GameClass:SendGameWarning({
            Text = "Watch out!",
            SubText = "The boss is splitting!",
            Duration = 3,
            UseOsTime = true
        })
    end

    local currentClones = {}
    for clone in generation.Clones do
        if clone and next(clone) and clone.Alive then
            table.insert(currentClones, clone)
        end
    end

    for _, clone in currentClones do
        if modifier then
            clone:AddModifiers({ modifier })
        end
        if clone.Mechanics then
            clone.Mechanics:Fire("ExpeditionFlowerBoss", "Split", clone)
        end
    end

    task.defer(function()
        if Generations[generationId] then
            generation.IsSplitting = false
        end
    end)
end

function ExpeditionFlowerBoss.Split(self: Class, owner: any)
    if self.HasSplit then
        return
    end
    self.HasSplit = true

    if not owner.Alive then
        return
    end

    local generationId = self.GenerationId
    local generation = Generations[generationId]
    if not generation then
        return
    end

    generation.Clones[owner] = nil
    generation.CloneHPs[self.CloneId] = 0

    local gameClass = owner.GameClass
    if not gameClass or not next(gameClass) then
        DecrementAliveCount(generation)
        owner:Destroy()
        return
    end

    local currentHealth = owner:GetHealth()
    local halfHealth = math.max(1, math.floor(currentHealth / 2))
    local spawnInfo = owner:GetSpawnInfo()

    local nextThresholdIndex = generation.ThresholdIndex + 1
    local nextThreshold = generation.Thresholds[nextThresholdIndex]
    if nextThreshold then
        local rootMaxHealth = spawnInfo.MaxHealth or spawnInfo.Health or 1
        local minHealth = math.ceil(rootMaxHealth * nextThreshold)
        halfHealth = math.max(halfHealth, minHealth)
    end

    local halfAttackDamage = math.max(1, math.floor((spawnInfo.AttackDamage or 100) / 2))
    local currentModifiers = owner:GetModifiers()
    local currentScale = math.max(0.3, (owner.Replica.Data.Scale or spawnInfo.Scale or 1) * 0.8)
    local _newGenerationId = HttpService:GenerateGUID(false)

    local wasFinished = owner.Replica.Data.Finished

    local mapClass = gameClass.MapClass
    local ratio = mapClass:GetPathProgressRatio(spawnInfo.PathIndex, owner:GetWaypointIndex(), owner.PathProgress)

    local currentEnemyCF = owner:GetCFrame()
    if currentEnemyCF then
        owner.Replica:FireAllClients("vfx", "Emit", { VFX = "FlowerSplit" })
    end

    for i = 1, 2 do
        local clonePath = gameClass:GetEnemySpawnPath({})
        local assignedPathIndex = clonePath or spawnInfo.PathIndex
        local path = mapClass and mapClass:GetPath(assignedPathIndex)

        local safeWaypointIndex, safePathProgress = mapClass:GetWaypointFromRatio(assignedPathIndex, ratio)
        local childGenerationId = HttpService:GenerateGUID(false)
        gameClass:SpawnEnemy({
            Name = spawnInfo.Name,
            ModelName = spawnInfo.ModelName,
            Type = spawnInfo.Type,
            Health = halfHealth,
            MaxHealth = halfHealth,
            Speed = spawnInfo.Speed,
            Modifiers = table.clone(currentModifiers),
            AttackDamage = halfAttackDamage,
            Mechanics = {
                ExpeditionFlowerBoss = {
                    GenerationId = childGenerationId, --newGenerationId,
                    ThresholdIndex = generation.ThresholdIndex,
                    Thresholds = generation.Thresholds,
                    Modifiers = generation.Modifiers,
                    RegenModifiers = generation.RegenModifiers,
                    ResistanceType = generation.ResistanceType,
                    ResistanceValue = generation.ResistanceValue
                }
            },
            PathProgress = safePathProgress,
            WaypointIndex = safeWaypointIndex,
            PathIndex = assignedPathIndex,
            Wave = spawnInfo.Wave,
            Scale = currentScale,
            BypassPause = true,
            IsClone = true
        })
    end

    owner:Destroy()
    DecrementAliveCount(generation)
end

function ExpeditionFlowerBoss.Destroy(self: Class)
    self.Maid:Destroy()
    table.clear(self)
    setmetatable(self, nil)
end

return ExpeditionFlowerBoss
