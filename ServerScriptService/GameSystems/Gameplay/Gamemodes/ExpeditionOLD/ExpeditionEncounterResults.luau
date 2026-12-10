local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local HttpService = game:GetService("HttpService")

local information = require(ReplicatedStorage.Shared.Information)

local unitUtils = require(ReplicatedStorage.Shared.UnitUtils)
local checkpointPlayerShop = require(
    ServerScriptService.GameSystems.Gameplay.Gamemodes.ExpeditionOLD.Checkpoints.Checkpoint.CheckpointPlayerShop
)

local expeditionUnit = require(ServerScriptService.GameSystems.Gameplay.Gamemodes.ExpeditionOLD.ExpeditionUnit)
local nodes = require(ReplicatedStorage.Nodes)

local statusEffectClass = require(ServerScriptService.GameSystems.StatusEffectSystem.StatusEffectClass)
local enemyClass = require(ServerScriptService.GameSystems.EnemySystem.EnemyClass)
local gamePlayerClass = require(ServerScriptService.GameSystems.Gameplay.Gamemodes.ExpeditionOLD.ExpeditionPlayer)
local gameClass = require(ServerScriptService.GameSystems.Gameplay.ServerGameplay.GameClass)

local TableUtils = require(ReplicatedStorage.Shared.Utils.Table)

local ExpeditionsInfo = require(ReplicatedStorage.Shared.Information.Expeditions)
local GameUpgradesInfo = require(ReplicatedStorage.Shared.Information.GameUpgradesInfo)

local EncounterResults = {}

const NO_UNITS_TO_SACRIFICE_MESSAGE = "You have no units to sacrifice!"

-- // Types

type Cleanup = () -> ()
type ErrorMessage = string

type GamePlayerClass = gamePlayerClass.Class
type GameClass = gameClass.Class -- its being the generic one cuz it would give us a cycle error

-- // Handlers

local Handlers = {}

Handlers.StartUnitQuest = function(
    gameClass: GameClass,
    gamePlayer: GamePlayerClass,
    result: { Objectives: {}, DisplayName: string, Gradient: ColorSequence, Reward: {} }
)
    local questId = result.Quest

    gamePlayer:StartSessionQuest(questId, {
        DisplayName = result.DisplayName,
        Gradient = result.Gradient,
        Objectives = result.Objectives
    })

    local connection
    connection = gamePlayer.SessionQuestCompleted:Connect(function(completedQuestId)
        if completedQuestId ~= questId then
            return
        end
        connection:Disconnect()

        local rewardCleanup = EncounterResults:ApplyAll(gameClass, gamePlayer, { result.Reward })

        if not rewardCleanup then
            return
        end
        gameClass.GameMaid:Add(rewardCleanup)
    end)

    return function()
        connection:Disconnect()
    end
end

Handlers.PassiveCapacity = function(
    gameClass: GameClass,
    gamePlayer: GamePlayerClass,
    result: { Unit: string, Passive: string, Capacity: number }
)
    local attributeName = result.Passive .. "CapacityOverride"

    local function applyCapacity(unit)
        if unit:GetUnitName() ~= result.Unit then
            return
        end

        unit:SetAttribute(attributeName, result.Capacity)
    end

    for _, unit in gamePlayer.GameUnits do
        applyCapacity(unit)
    end

    local connection = gameClass.UnitAdded:Connect(applyCapacity)

    return function()
        connection:Disconnect()
    end
end

Handlers.BuffEnemyByType = function(
    gameClass: GameClass,
    gamePlayer: GamePlayerClass,
    result: {
        TargetType: "Miniboss" | "Boss",
        DamageTakenBonus: number?,
        NormalHealthBonus: number?
    }
)
    local function applyBuff(enemy)
        local isMiniboss = enemy:IsMiniboss()
        local isBoss = enemy:IsBoss()
        local isTarget = (result.TargetType == "Miniboss" and isMiniboss) or (result.TargetType == "Boss" and isBoss)

        if result.DamageTakenBonus and isTarget then
            enemy:AddDebuff("Damage", result.DamageTakenBonus / 100)
        end

        if result.NormalHealthBonus and not isMiniboss and not isBoss then
            local newMax = math.round(enemy:GetMaxHealth() * (1 + result.NormalHealthBonus / 100))
            enemy.Replica:Set({ "MaxHealth" }, newMax)
            enemy.Replica:Set({ "BaseHealth" }, newMax)
            enemy.Replica:Set({ "Health" }, newMax)
        end
    end

    for _, enemy in gameClass.Enemies do
        applyBuff(enemy)
    end

    local connection = gameClass.EnemyAdded:Connect(applyBuff)
    return function()
        connection:Disconnect()
    end
end

Handlers.BuffArchetypeDamage = function(
    gameClass: GameClass,
    gamePlayer: GamePlayerClass,
    result: { Archetype: "Magical" | "Physical", Value: number }
)
    local ArchetypeDamageAdjustments = table.clone(gameClass.ArchetypeDamageAdjustments or {})
    local currValue = ArchetypeDamageAdjustments[result.Archetype] or 0

    ArchetypeDamageAdjustments[result.Archetype] = currValue + result.Value

    gameClass.ArchetypeDamageAdjustments = ArchetypeDamageAdjustments
    gameClass.Replica:Set({ "ArchetypeDamageAdjustments" }, ArchetypeDamageAdjustments)
end

Handlers.ApplyOnHitEffect = function(gameClass: GameClass, gamePlayer: GamePlayerClass, result: { Effect: string })
    local hookedUnit, hookCleanup

    local function getStrongestUnit()
        local units = TableUtils.Values(gamePlayer.GameUnits)
        if #units == 0 then
            return nil
        end

        local strongestUnit = units[1]
        for _, unit in units do
            if unit:GetDamage() > strongestUnit:GetDamage() then
                strongestUnit = unit
            end
        end
        return strongestUnit
    end

    local function refreshHook()
        local strongestUnit = getStrongestUnit()
        if not strongestUnit or strongestUnit == hookedUnit then
            return
        end

        if hookCleanup then
            hookCleanup()
        end

        hookedUnit = strongestUnit
        hookCleanup = strongestUnit:BeforeDamageDealt(function(damageInfo)
            if not damageInfo.Enemy then
                return
            end
            strongestUnit:ApplyStatusEffect(damageInfo.Enemy, result.Effect)
        end)
    end

    refreshHook()

    local connection = gameClass.UnitAdded:Connect(function(unit)
        if unit:GetOwner() ~= gamePlayer.Player then
            return
        end
        refreshHook()
    end)

    return function()
        connection:Disconnect()
        if not hookCleanup then
            return
        end

        hookCleanup()
    end
end

Handlers.KillEncounterNPCClient = function(gameClass: GameClass, gamePlayer: GamePlayerClass, result: {})
    local encounterNode = gameClass.ActiveNodeHandler

    if not encounterNode or not encounterNode.ActiveUnitKey then
        return
    end

    local data = ExpeditionsInfo:GetEncounterData(encounterNode.ActiveUnitKey)
    local displayName = information:GetAssetDisplayName(data.Unit)

    nodes.ENCOUNTER_PLAY_NPC_DEATH_ANIMATION:FireSelf(gamePlayer.Player, displayName)
end

Handlers.GiveTrait = function(
    gameClass: GameClass,
    gamePlayer: GamePlayerClass,
    result: { Trait: string, Asset: string? }
)
    local function applyTrait(unit: expeditionUnit.Class)
        unit.Replica:Set({ "UnitData", "Trait" }, result.Trait)
        unit:UpdateBaseStats()
        unit:UpdateStats()
    end

    if result.Asset == "All" then
        for _, unit in gamePlayer.GameUnits do
            if unit:IsClone() or unit:GetUnitName() == "ExpeditionTurret" then
                continue
            end
            applyTrait(unit)
        end

        return
    end

    for _, unit in gamePlayer.GameUnits do
        if unit:GetUnitName() ~= result.Asset then
            continue
        end

        applyTrait(unit)
        return
    end
end

Handlers.ToyifyEnemies = function(gameClass: GameClass, gamePlayer: GamePlayerClass, result: { Rate: number })
    local rate = result.Rate

    if gameClass.ToyifyConnection then
        return nil, "You already have this effect active!"
    end

    local spawnCount = 0

    gameClass.ToyifyConnection = gameClass.EnemyAdded:Connect(function(enemy)
        if enemy:GetModelName() == "SugarSummon" then
            return
        end
        if enemy:IsBoss() or enemy:IsMiniboss() then
            return
        end

        spawnCount += 1
        if spawnCount % rate ~= 0 then
            return
        end

        task.defer(function()
            if not enemy.Alive then
                return
            end

            local enemyHealth = enemy:GetHealth()
            local pathIndex = enemy.Replica.Data.PathIndex
            local waypointIndex = enemy.Replica.Data.WaypointIndex
            local pathProgress = enemy.Replica.Data.PathProgress
            local waveIndex = enemy:GetSpawnInfo().Wave

            enemy:Destroy()

            gameClass:SpawnEnemy({
                Name = "Harmless Toy",
                ModelName = "SugarSummon",
                Health = enemyHealth,
                AttackDamage = 0,
                PathIndex = pathIndex,
                Wave = waveIndex,
                WaypointIndex = waypointIndex,
                PathProgress = pathProgress,
                BypassPause = true
            })
        end)
    end)

    return function()
        if not gameClass.ToyifyConnection then
            return
        end

        gameClass.ToyifyConnection:Disconnect()
        gameClass.ToyifyConnection = nil
    end
end

Handlers.GiveTraitTome = function(gameClass: GameClass, gamePlayer: GamePlayerClass, result: {})
    local traits = checkpointPlayerShop.RollTraits()
    local trait = traits[1]

    if gameClass.GameModifiers:Get("NoTomes") then
        return nil, "Tomes are disabled!"
    end

    local traitInfo = information.Traits:GetTraitInfo(trait)

    local itemId = gamePlayer.HotbarClass:AddItem({
        Asset = "ExpeditionTome",
        Trait = trait,
        Rarity = traitInfo.Rarity
    }, 1)

    if not itemId then
        return nil, "Your hotbar is full!"
    end
end

Handlers.RemovePayloadUnit = function(
    gameClass: GameClass,
    gamePlayer: GamePlayerClass,
    result: { Random: boolean?, Asset: string? }
)
    -- Unsellable units are never sacrificed (they survive KeepOne alongside the kept one)
    local units = TableUtils.Filter(TableUtils.Values(gamePlayer.GameUnits), function(unit)
        return not unit:IsClone() and unit:IsSellable()
    end)

    if result.Asset == "All" then
        if #units == 0 then
            return nil, NO_UNITS_TO_SACRIFICE_MESSAGE
        end

        gamePlayer.LastSacrificeCount = #units
        gamePlayer.LastSacrificeCFrame = #units > 0 and units[1]:GetCFrame()

        for _, unit in units do
            unit:Destroy()
        end

        return
    end

    if result.Random then
        if #units == 0 then
            return nil, NO_UNITS_TO_SACRIFICE_MESSAGE
        end

        local unit = units[math.random(1, #units)]
        unit:Destroy()
        return
    end

    if result.KeepOne then
        if #units == 0 then
            return nil, NO_UNITS_TO_SACRIFICE_MESSAGE
        end

        local survivorIndex = math.random(1, #units)

        for i, unit in units do
            if i == survivorIndex then
                continue
            end
            unit:Destroy()
        end

        return
    end

    if not result.Asset then
        return
    end

    for _, unit in gamePlayer.GameUnits do
        if unit:GetUnitName() ~= result.Asset or not unit:IsSellable() then
            continue
        end

        unit:Destroy()
        return
    end
end

Handlers.SpawnPayloadUnit = function(
    gameClass: GameClass,
    gamePlayer: GamePlayerClass,
    result: { Unit: string, StatsIncrease: string? }
)
    local sacrificeCount = gamePlayer.LastSacrificeCount or 0
    gamePlayer.LastSacrificeCount = nil

    local payload = gameClass.MapClass:GetPayload()
    if not payload then
        return
    end

    local unitArea = payload:FindFirstChild("UnitArea")
    local placementCFrame

    if unitArea then
        local halfSize = unitArea.Size / 2
        local offsetX = (math.random() * 2 - 1) * halfSize.X
        local offsetZ = (math.random() * 2 - 1) * halfSize.Z
        local boundingBoxSize = unitUtils:GetUnitBoundingBoxSize(result.Unit)
        placementCFrame = unitArea.CFrame * CFrame.new(offsetX, halfSize.Y + boundingBoxSize.Y / 2, offsetZ)
    else
        local anchorPosition = payload.PrimaryPart.CFrame.Position
        local payloadSize = payload:GetExtentsSize()
        local minRadius = math.max(payloadSize.X, payloadSize.Z) / 2 + 5
        local angle = math.random() * math.pi * 2
        local radius = minRadius + math.random(5, 15)
        local offset = Vector3.new(math.cos(angle) * radius, 0, math.sin(angle) * radius)
        placementCFrame = CFrame.new(anchorPosition + offset)
    end

    local newUnit = gamePlayer:CreateUnit({ Asset = result.Unit }, nil, placementCFrame, true, {})
    if not newUnit then
        return
    end

    gamePlayer:AddGameUnit(newUnit, { Init = true, IgnorePlacementCount = true })

    if result.StatsIncrease ~= "Sacrifices" or sacrificeCount == 0 then
        return
    end

    newUnit:ApplyBuff(newUnit, {
        Stat = "Damage",
        Type = "Multiply",
        Value = sacrificeCount * 0.5,
        SourceText = `{information:GetAssetDisplayName(result.Unit)}'s Sacrifice`
    })
end

Handlers.HireUnit = function(
    gameClass: GameClass,
    gamePlayer: GamePlayerClass,
    result: { Unit: string, Level: number?, CritChance: number? }
)
    local helperData = {
        Asset = result.Unit,
        Level = result.Level
    }

    local unitData = gamePlayer:GetMockUnitData(helperData)
    local hireUnitData = TableUtils.Merge(unitData, { HireId = HttpService:GenerateGUID(false) })
    local itemId, itemData = gamePlayer.HotbarClass:AddItem(hireUnitData)

    if not itemId then
        return nil, "Your hotbar is full!"
    end

    gamePlayer.PlayerClass:IncrementQuestObjective("HireExpeditionUnit", 1, {})

    if not result.Buffs and not result.Upgrade then
        return print("Returned")
    end

    local connection

    connection = gameClass.UnitAdded:Connect(function(unit)
        if unit:GetUnitID() ~= itemId then
            return
        end
        connection:Disconnect()

        if result.Upgrade then
            local upg = result.Upgrade < 0 and unit:GetMaxUpgrade() or result.Upgrade
            unit:UpgradeTo(upg)
        end

        if result.Buffs then
            for _, buffData in result.Buffs do
                unit:ApplyBuff(
                    unit,
                    TableUtils.Merge({
                        SourceText = "Encounter Reward"
                    }, buffData)
                )
            end
        end
    end)

    return function()
        connection:Disconnect()
    end
end

Handlers.IncreaseCheckpointCosts = function(gameClass, gamePlayer, result)
    local gameClassKeyChanges: { [string]: number } = {}
    local reverted = false
    local function revert()
        if reverted then
            return
        end
        reverted = true
        for key, increase in gameClassKeyChanges do
            gameClass[key] = (gameClass[key] or 0) - increase
            if gameClass[key] == 0 then
                gameClass[key] = nil
            end
        end
    end
    for _, costName in { "Item", "Hire" } do -- price increase
        local key = costName .. "CostIncrease"
        local increase = (result[key] or 0)
        gameClassKeyChanges[key] = increase
        gameClass[key] = (gameClass[key] or 0) + increase
    end
    local connection
    connection = gameClass.NodeCompleted:Connect(function()
        revert()
        connection:Disconnect()
    end)
    return function()
        revert()
        connection:Disconnect()
    end
end

Handlers.GiveHotbarItem = function(
    gameClass: GameClass,
    gamePlayer: GamePlayerClass,
    result: { Asset: string?, List: { string }?, Amount: number?, Random: boolean? }
)
    local asset = result.Random and result.List[math.random(1, #result.List)] or result.Asset
    local itemId = gamePlayer.HotbarClass:AddItem({ Asset = asset }, result.Amount or 1)
    if not itemId then -- encounter still gets eaten but at least refund if somehow it makes it here
        return nil, "Your hotbar is full!"
    end
end

Handlers.GiveItem = function(
    gameClass: GameClass,
    gamePlayer: GamePlayerClass,
    result: { Asset: string, Amount: number? }
)
    gamePlayer:TryRewardDrop({
        Asset = result.Asset,
        Amount = result.Amount
    })
end

Handlers.ApplyBossDOT = function(
    gameClass: GameClass,
    gamePlayer: GamePlayerClass,
    result: { DOT: string, Duration: number?, Permanent: boolean?, Damage: number? }
)
    local cn -- connection

    local function applyBossDOT(enemy: enemyClass.Class)
        if not enemy.Alive then
            return
        end

        local effect = statusEffectClass.new(enemy, {
            EffectName = result.DOT,
            Duration = result.Duration,
            Damage = result.Damage,

            TimeManager = gameClass.TimeManager
        })

        effect:Apply()

        if not result.Permanent then
            return
        end

        effect.Ended:Connect(function(alive)
            if not alive then
                return
            end
            applyBossDOT(enemy)
        end)
    end

    cn = gameClass.EnemyAdded:Connect(function(enemy: enemyClass.Class)
        if not enemy:IsBoss() then
            return
        end

        cn:Disconnect()
        applyBossDOT(enemy)
    end)

    return function()
        cn:Disconnect()
    end
end

-- it only executes when n nodeType is "Assault" or "Defense" (and once), targetNodeTypes
-- is {"Assault", "Defense"},
Handlers.ScheduleUnitMiniboss = function(
    gameClass: GameClass,
    gamePlayer: GamePlayerClass,
    result: { [any]: any }
): Cleanup?
    local unitName = result.Unit
    local displayName = result.UnitDisplayName or unitName
    local mechanics = result.Mechanics

    local connection
    connection = gameClass.NodeStarted:Connect(function(nodeType: string)
        if nodeType ~= "Assault" and nodeType ~= "Defense" then
            return
        end

        gameClass.GameMaid:GiveTask(gameClass.TimeManager:delay(math.random(5, 10), function()
            local enemyType = "Miniboss"
            local batch = { Type = "Boss 1" } -- bc miniboss isnt in any scaling stuff
            local waveIndex = gameClass:GetWave()
            local enemyHealth = gameClass:GetEnemyHealth(batch, waveIndex)
            local healthScaling = gameClass:GetHealthScaling(waveIndex)
            local path = gameClass:GetEnemySpawnPath(batch)
            local parameters = {
                Name = displayName,
                ModelName = unitName,
                Type = enemyType,
                Health = enemyHealth * healthScaling,
                Speed = batch.Speed,
                Shield = batch.Shield,
                Mechanics = mechanics,
                Batch = batch,
                Wave = waveIndex,
                PathIndex = path,
                Scale = 1.5,
                BypassPause = true
            }
            gameClass:SpawnEnemy(parameters)
        end))
        connection:Disconnect()
    end)
    gameClass.GameMaid:GiveTask(connection)
end

Handlers.HelperWeightBoost = function(
    gameClass: GameClass,
    gamePlayer: GamePlayerClass,
    result: { Set: "DOT", Value: number }
)
    local HelperUnitWeights = gameClass.HelperUnitWeights

    if not HelperUnitWeights then
        HelperUnitWeights = {}
        gameClass.HelperUnitWeights = HelperUnitWeights
    end

    local Value = gameClass.HelperUnitWeights[result.Set] or 0

    gameClass.HelperUnitWeights[result.Set] = Value + result.Value
end

Handlers.CardWeightBoost = function(
    gameClass: GameClass,
    gamePlayer: GamePlayerClass,
    result: { Set: "DOT", Value: number }
)
    gameClass.CardWeightBoosts = gameClass.CardWeightBoosts or {}
    gameClass.CardWeightBoosts[result.Set] = (gameClass.CardWeightBoosts[result.Set] or 0) + result.Value
end

Handlers.BuffCard = function(gameClass: GameClass, gamePlayer: GamePlayerClass, result: { Card: string })
    gameClass.GameUpgrades:ApplyCard(result.Card)
end

Handlers.BuffStat = function(gameClass: GameClass, gamePlayer: GamePlayerClass, result: { Stat: string, Value: number })
    gameClass.GameUpgrades:ApplyBuff({
        Stat = result.Stat,
        Value = result.Value,
        Type = result.BuffType,
        SourceText = result.SourceText,
        Player = gamePlayer.Player
    })
end

-- // Encounters Methods

local HotbarItemResultTypes: { [string]: boolean } = {
    GiveHotbarItem = true,
    HireUnit = true,
    GiveTraitTome = true
}

function EncounterResults:GrantsHotbarItem(resultList: { { Type: string } }?): boolean
    if not resultList then
        return false
    end

    for _, result in resultList do
        if HotbarItemResultTypes[result.Type] then
            return true
        end
    end

    return false
end

function EncounterResults:ApplyAll(
    gameClass,
    gamePlayer: GamePlayerClass,
    resultList,
    targetNodeTypes: { string? }?
): (Cleanup, ErrorMessage)
    if targetNodeTypes and #targetNodeTypes > 0 then
        gameClass.PendingEncounterResults = gameClass.PendingEncounterResults or {}

        table.insert(gameClass.PendingEncounterResults, {
            GamePlayer = gamePlayer,
            ResultList = resultList,
            TargetNodeTypes = targetNodeTypes
        })

        return
    end

    local cleanups: { Cleanup } = {}
    local declineMessage

    for _, result in resultList do
        local handler = Handlers[result.Type]
        if not handler then
            warn(`No handler for Encounter result type: {result.Type}`)
            continue
        end

        local success, cleanup, failureMessage = pcall(handler, gameClass, gamePlayer, result)
        if not success then
            warn(`Encounter result handler {result.Type} errored: {cleanup}`)
            continue
        end

        if cleanup then
            table.insert(cleanups, cleanup)
        end

        if not failureMessage then
            continue
        end

        declineMessage = failureMessage
        break
    end

    local combinedCleanup

    if #cleanups > 0 then
        local resolved = false

        combinedCleanup = function()
            if resolved then
                return
            end
            resolved = true

            for _, cleanup in cleanups do
                cleanup()
            end
        end
    end

    return combinedCleanup, declineMessage
end

function EncounterResults:CheckPendingForNodeType(gameClass: GameClass, nodeType: string)
    local pending = gameClass.PendingEncounterResults
    if not pending then
        return
    end

    local remaining = {}

    for _, entry in pending do
        if table.find(entry.TargetNodeTypes, nodeType) then
            local cleanup = self:ApplyAll(gameClass, entry.GamePlayer, entry.ResultList)

            if cleanup then
                gameClass.GameMaid:Add(cleanup)
            end

            continue
        end

        table.insert(remaining, entry)
    end

    gameClass.PendingEncounterResults = remaining
end

-- ITS ALL GENERIC (ALL PLAYERS), we can change that but idk now
function EncounterResults:EvaluateConditionBonus(gameClass, condition): number
    if condition.Type == "DOTCount" then
        local owned = TableUtils.Keys(gameClass.GameUpgrades:GetCards())
        local dotCount = GameUpgradesInfo:GetSetsAmount(owned)["DOT"] or 0

        if dotCount >= condition.Threshold then
            return condition.Value
        end
    elseif condition.Type == "UnitsPlaced" then
        local placedNames = {}

        for _, gamePlayer: GamePlayerClass in gameClass.GamePlayers do
            for _, unit in gamePlayer.GameUnits do
                placedNames[unit:GetUnitName()] = true
            end
        end

        for _, unitName in condition.Units do
            if not placedNames[unitName] then
                return 0
            end
        end

        return condition.Value
    elseif condition.Type == "HasTrait" then
        for _, gamePlayer in gameClass.GamePlayers do
            for _, unit in gamePlayer.GameUnits do
                if unit:GetTrait() == condition.Trait then
                    return condition.Value
                end
            end
        end
    end

    return 0
end

return EncounterResults
