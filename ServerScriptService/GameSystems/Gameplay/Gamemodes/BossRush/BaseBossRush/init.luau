local ServerScriptService = game:GetService("ServerScriptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Colors = require(FusionPackage:WaitForChild("Colors"))
local Images = require(FusionPackage:WaitForChild("Images"))

local Information = require(ReplicatedStorage.Shared.Information)
local Nodes = require(ReplicatedStorage.Nodes)
local Types = require(ReplicatedStorage.Shared.Types)
local TableUtils = require(ReplicatedStorage.Shared.Utils.Table)
local GameClass = require(ServerScriptService.GameSystems.Gameplay.ServerGameplay.GameClass)
local MapClass = require(ServerScriptService.GameSystems.Gameplay.ServerGameplay.MapClass)
local EnemyClass = require(ServerScriptService.GameSystems.EnemySystem.EnemyClass)
local CardSelectorClass = require(ServerScriptService.GameSystems.Gameplay.ServerGameplay.CardSelectorClass)

local GameUpgradeSystem = require(ServerScriptService.GameSystems.Gameplay.ServerGameplay.GameUpgradeClass)
local GameUpgradesInfo = require(ReplicatedStorage.Shared.Information.GameUpgradesInfo)
local BossRushCards = require(ReplicatedStorage.Shared.Information.GameUpgradesInfo.Cards.BossRush)

local BaseGamemode = require(ServerScriptService.GameSystems.Gameplay.Gamemodes.Infinite)

local BossRush = {}
BossRush.__index = BossRush

--[[
    Gates spawn on the map, each gate takes u to a whole new "map" to play on (its just extension of the map)
    The main boss is locked/caged/frozen until you defeat and close all gates that spawn
    Players can enter only one gate at a time, and a time limit will count down
    they must survive the boss rush here to close the gate
    Once all gates are done, uncage the boss and let him out on the main path to be defeated

    Path Index 1 is for the main boss
    Path Index 2 is for the separated gate map part, where bosses constantly spawn
]]

export type Class = typeof(setmetatable({} :: {}, BossRush)) & GameClass.Class

function BossRush.new(params: GameClass.Parameters?): Class
    params.Settings = TableUtils.Merge(params.Settings, {
        DontSaveCompletionForPlayer = true
    })
    local self = setmetatable(BaseGamemode.new(params) :: any, BossRush) :: Class
    setmetatable(BossRush, BaseGamemode)

    self.GameUpgrades = GameUpgradeSystem.new({ GameClass = self })

    local totalGates = self:GetTotalGates()
    self.Replica:Set({ "TotalGateCount" }, totalGates)

    self.Gates = {}
    self.CurrentGate = nil
    self.MainBossEnemyClass = nil
    self.FightingMainBoss = false
    self.Settings.WaveSkipVoteDisabled = true

    self.GameCreated:Connect(function()
        self:ClearAllGates()

        if self.CurrentGate then
            self.MapClass:SendPlayers(true)
        end

        self.CurrentGate = nil
        self.MainBossEnemyClass = nil
        self.FightingMainBoss = false

        self.Replica:Set({ "ActiveGateCount" }, 0)
        self.Replica:Set({ "EndTime" }, nil)
        self.Replica:Set({ "GateIndex" }, 0)

        self.GameUpgrades:Reset()

        self:ResumeWaves()
        self:SetPaused(false)

        self.CardSelector = CardSelectorClass.new({
            SelectionAmount = 1,
            VoteTime = 25,
            VotePercentage = 0.60
        })
        self.PlayerGroup:AddReplica(self.CardSelector.Replica)
        self.GameMaid:GiveTask(self.CardSelector)
    end)
    self.GameStarted:Connect(function()
        self:SetupGates()

        local map = self.MapClass:GetMap()
        if not map or not self.Maid.BossTrapModel then
            return
        end

        self.Maid.BossTrapModel.Parent = map
    end)

    self.MapClass.SharedAssetsLoaded:Connect(function(sharedAssets: Instance)
        local bossTrapModel = sharedAssets:FindFirstChild("BossTrapModel")
        if not bossTrapModel then
            return
        end

        self.Maid.BossTrapModel = bossTrapModel
    end)

    return self
end

-- Override Infinite.GetDisplayedRewards to be normal BaseClass.GetDisplayedRewards
function BossRush.GetDisplayedRewards(self: Class, ...): { Types.RewardEntry }
    return GameClass.GetDisplayedRewards(self, ...)
end

function BossRush.SaveCompletion(self: Class, ...)
    GameClass.SaveCompletion(self, ...)
end

function BossRush.SaveCompletionForPlayer(self: Class, ...)
    return GameClass.SaveCompletionForPlayer(self, ...)
end

function BossRush.GetMainBossName(self: Class): string?
    return self.Settings.BossName
end

function BossRush.GetMainBossModelName(self: Class): string?
    return self.Settings.BossModelName
end

function BossRush.GetMinGatesBeforeBoss(self: Class): number?
    return self.Settings.MinGatesBeforeBoss
end

function BossRush.GetMainBossPathIndex(self: Class): number
    return 1
end

function BossRush.GetMainBossSpeed(self: Class): number
    return 1.25
end

function BossRush.CanDecideFightBoss(self: Class, gateIndex: number): boolean
    local currentGateIndex = gateIndex or self:GetCurrentGateIndex() + 1
    local minGatesBeforeBoss = self:GetMinGatesBeforeBoss()
    return currentGateIndex >= minGatesBeforeBoss
end

-- Spawns the main boss that is waiting to be defeated.
function BossRush.SpawnMainBoss(self: Class): EnemyClass.Class
    local bossName = self:GetMainBossName()
    if not bossName then
        print("no boss name told: ", bossName)
        return
    end

    local enemyType = "Boss C1"
    local batch = { Type = enemyType }
    local waveIndex = self:GetWave()
    local enemyHealth = self:GetEnemyHealth(batch, waveIndex)
    local healthScaling = self:GetHealthScaling(waveIndex)
    local enemyTypeInfo = self:GetEnemyInfoFromType(enemyType) or {}
    local path = self:GetMainBossPathIndex()

    local parameters = TableUtils.Merge({
        Name = bossName,
        ModelName = self:GetMainBossModelName() or bossName,
        Type = enemyType,
        Health = enemyHealth * healthScaling,
        Shield = batch.Shield,
        Modifiers = batch.Modifiers or enemyTypeInfo.Modifiers or {},
        Mechanics = enemyTypeInfo.Mechanics,
        PathIndex = path,
        Batch = batch,
        Wave = waveIndex,
        Speed = self:GetMainBossSpeed(),
        WalkAnimationName = "Chained", --"Idle",
        Scale = 3,
        BypassPause = true
    }, self.Settings.MainBossParameters or {})

    local enemy = self:SpawnEnemy(parameters)
    if not enemy then
        print("boss rush main boss not spawned.", parameters)
        return
    end

    enemy.IsFrozen = true
    enemy:MakeUntargetable()
    enemy:Banish()
    enemy:UpdateSpeed()
    self.MainBossEnemyClass = enemy

    self.GameMaid:Add(enemy.Died:Once(function()
        self:End(true)
    end))

    enemy.Destroyed:Once(function()
        if self.Maid.BossTrapModel then
            self.Maid.BossTrapModel.Parent = ReplicatedStorage:FindFirstChild("SharedMapAssets")
        end
    end)

    return enemy
end

-- Release boss to travel the main path
function BossRush.ReleaseBoss(self: Class)
    if not self.MainBossEnemyClass or not next(self.MainBossEnemyClass) or not self.MainBossEnemyClass.Alive then
        return
    end

    if self.Maid.BossTrapModel then
        self.Maid.BossTrapModel.Parent = ReplicatedStorage:FindFirstChild("SharedMapAssets")
    end

    self.MainBossEnemyClass.IsFrozen = nil
    self.MainBossEnemyClass:UnBanish()
    self.MainBossEnemyClass:MakeTargetable()
    self.MainBossEnemyClass:UpdateSpeed()
    self.MainBossEnemyClass:SetWalkAnimationName("Walk")
    self:SetPaused(false)
end

function BossRush.GetTotalGates(self: Class): number
    return self.Settings.GateCount or 6
end

function BossRush.GetActiveGateCount(self: Class): number
    return self.Replica.Data.ActiveGateCount
end

-- Return's the current gate index, starting from 1
function BossRush.GetCurrentGateIndex(self: Class): number
    local totalGates = self:GetTotalGates()
    local activeGateCount = self:GetActiveGateCount()
    return totalGates - activeGateCount
end

function BossRush.GetGatePathIndex(self: Class): number
    return 2
end

-- Override GameClass.GetEnemySpawnPath to spawn on the correct path index.
function BossRush.GetEnemySpawnPath(self: Class): number
    return self:GetGatePathIndex()
end

function BossRush.GetGateDuration(self: Class): number
    local scalingInfo = self.Scaling
    if not scalingInfo or not scalingInfo.SecondsPerGate then
        return 60
    end

    local secondsPerGate = scalingInfo.SecondsPerGate
    local currentGateCount = self:GetActiveGateCount()
    local totalGateCount = self:GetTotalGates()

    local currentGateIndex = totalGateCount - currentGateCount
    local duration = secondsPerGate[currentGateIndex] or secondsPerGate[1]
    print("GATE DURATION IS:", duration)
    return duration
end

function BossRush.GetGateSpawnPart(self: Class): BasePart?
    local map = self.MapClass:GetMap()
    return map and map:FindFirstChild("GateSpawnPart", true)
end

function BossRush.GetGateSpawnLocation(self: Class): (CFrame?, BasePart?)
    local taken = {}
    for _, locationPart in self.Gates do
        taken[locationPart] = true
    end
    local map = self.MapClass:GetMap()
    local gateLocations = map and map:FindFirstChild("GateLocations")
    if not gateLocations then
        return
    end
    local pool = {}
    for _, availablePart in gateLocations:GetChildren() do
        if taken[availablePart] then
            continue
        end
        table.insert(pool, availablePart)
    end
    if #pool <= 0 then
        return
    end
    local locationPart = pool[math.random(1, #pool)]
    return locationPart.CFrame, locationPart
end

function BossRush.CreateGate(self: Class, map: Folder, gateCF: CFrame): Model
    local gate = script.Gate:Clone()
    gate.Name = "CreatedGate"
    gate:PivotTo(gateCF * CFrame.new(0, gate:GetExtentsSize().Y / 2, 0))
    gate.Parent = map
    return gate
end

-- Spawn a gate to be entered and defeated
function BossRush.SpawnGate(self: Class)
    local map = self.MapClass:GetMap()
    local gateCF, locationPart = self:GetGateSpawnLocation()
    if not gateCF or not locationPart then
        return
    end

    local gate = self:CreateGate(map, gateCF)
    local primary = gate.PrimaryPart
    gate:SetAttribute("ActionText", "Enter")
    gate:SetAttribute("MaxActivationDistance", 12)
    gate:AddTag("Interactable")

    gate:AddTag("NPCOverhead")
    gate:SetAttribute("ObjectText", "Gate")
    gate:SetAttribute("SubText", "Enter and defeat the gate!")
    gate:SetAttribute("Image", Images.Icons_26px.Portal)
    gate:SetAttribute("Gradient", Colors.Gradients.Boss)

    self.Gates[gate] = locationPart
    self.GameMaid:Add(gate)
    self:IncrementActiveGateCount(1)
end

-- Remove a gate from the map
function BossRush.DespawnGate(self: Class, gate: Model)
    self.Gates[gate] = nil
    self:IncrementActiveGateCount(-1)

    if gate and gate.Parent then
        gate:Destroy()
    end
end

function BossRush.IncrementActiveGateCount(self: Class, increment: number)
    local count = self:GetActiveGateCount() or 0
    self.Replica:Set({ "ActiveGateCount" }, count + increment)
end

function BossRush.SendBossRushMessage(self: Class)
    self:SendGameWarning({
        Text = "Boss Rush!",
        SubText = "Enter & Defeat at least 2 gates to fight the boss!",
        Duration = 5,
        UseOsTime = true
    })
end

function BossRush.SetupGates(self: Class)
    self:ClearAllGates()
    self.Replica:Set({ "GateIndex" }, 0)

    self.MapClass:UnloadSecondaryMap("Gate")

    self.CurrentGate = nil
    self:SendBossRushMessage()
    self:SpawnMainBoss()
    self:PauseWaves()

    local totalGates = self:GetTotalGates()
    for _ = 1, totalGates do
        self:SpawnGate()
    end
    self.Replica:Set({ "ActiveGateCount" }, totalGates)

    self.GameMaid:Add(Nodes.INTERACTABLE_TRIGGERED:Connect(function(player: Player, foundAsset: unknown)
        if not self.Gates[foundAsset] then
            return
        end
        self:EnterGate(foundAsset)
    end))
    print("gates registered", TableUtils.Count(self.Gates), "replica", self:GetActiveGateCount())
    print("Part template", script:FindFirstChild("Part"))
    print("GateLocations", self.MapClass:GetMap() and self.MapClass:GetMap():FindFirstChild("GateLocations"))

    self:SetPaused(true)
end

function BossRush.ClearAllGates(self: Class)
    for gate in self.Gates do
        self:DespawnGate(gate)
    end
    self.Gates = {}
end

-- Returns a map folder from SharedMapAssets under the map file, where it has secondary
-- maps to load. If there is none, itll just load the same map
function BossRush.GetRandomSecondaryMap(self: Class): MapClass.Map
    local sharedMapAssets = ReplicatedStorage:FindFirstChild("SharedMapAssets")
    if not sharedMapAssets then
        return self.MapClass:GetMap():Clone()
    end

    local children = sharedMapAssets:GetChildren()
    return children[math.random(1, #children)]:Clone()
end

-- Upon entering a gate, teleport to the other "map" Change the spawn part to the new side
-- of the map, and prompt start.
function BossRush.EnterGate(self: Class, gate: Model)
    if self.CurrentGate then
        return
    end
    if not self.Gates[gate] then
        return
    end

    self.CurrentGate = gate

    self.MapClass:LoadSecondaryMap("Gate", self:GetRandomSecondaryMap())

    local previousSpawnPartName = self.MapClass.Replica.Data.SpawnPartName
    self.MapClass.Replica:Set({ "SpawnPartName" }, "GateSpawnPart")
    for _, player in self:GetPlayers() do
        self.MapClass:TeleportCharacterToSpawn(player, true)
    end

    -- Show Path Visualizer
    local gatePathIndex = self:GetGatePathIndex()
    local gatePath = self.MapClass:GetPath(gatePathIndex)
    if gatePath then
        for _, player in self:GetPlayers() do
            Nodes.SHOW_PATH_VISUALIZER:FireClient(player, { [tostring(gatePathIndex)] = gatePath })
        end

        self.GameMaid:Add(self.TimeManager:Delay(5, function()
            for _, player in self.PlayerGroup:GetPlayers() do
                Nodes.HIDE_PATH_VISUALIZER:FireClient(player, { [tostring(gatePathIndex)] = gatePath })
            end
        end))
    else
        warn("BossRush: no gate path found at index", gatePathIndex)
    end

    self:SetWave(0)
    self:GiveFarmIncome()

    local attemptId = self.AttemptID
    GameClass.PromptStartGameVote(self)
    if not self:IsActive() or self.AttemptID ~= attemptId then
        return
    end

    -- Update Scaling
    local parameters = self:GetParameters()
    local currentGateIndex = self:GetCurrentGateIndex() + 1
    local scalingParameters = TableUtils.Merge(parameters, { ActName = `Gate {currentGateIndex}` })
    self:UpdateScaling(scalingParameters)

    self:SetPaused(false)
    self:ResumeWaves()

    -- Mirror :SetEndTime / :AutoEnd
    local deadline = self:GetTime() + self:GetGateDuration()
    self.Replica:Set({ "EndTime" }, deadline)

    self.GameMaid.GateTimer = task.spawn(function()
        while self:IsActive() do
            if self:GetTime() >= deadline then
                self:PauseWaves()

                -- make sure we wait until all enemies (EXCEPT THE
                -- self.MainBossEnemyClass) is defeated
                if self.Replica.Data.EnemyCount > 1 then
                    self.TimeManager:Wait(1)
                    continue
                end

                self:CompleteGate(gate, previousSpawnPartName)
                break
            end
            self.TimeManager:Wait(1)
        end
    end)
end

-- Damage the boss based off of the damage from completing a gate
function BossRush.DamageBossFromGate(self: Class, gateIndex: number)
    local scalingInfo = self.Scaling
    if not scalingInfo then
        return
    end

    local damagePerGate = scalingInfo.DamagePerGate
    local dealtDamage = damagePerGate and (damagePerGate[gateIndex] or damagePerGate[1])
    if not dealtDamage then
        return
    end

    if not self.MainBossEnemyClass then
        return
    end
    self.MainBossEnemyClass:TakeDamage(dealtDamage)
end

function BossRush.GetCardPool(self: Class, amount: number?, excludedKeys: {}?): { string }
    local excludeKeys = self.GameUpgrades:GetExcludedCardKeys(excludedKeys)

    local pool = {}
    for _, elementType in self.Settings.CardElements or {} do
        local candidates = {}
        for key: string, info in BossRushCards do
            if string.find(key, `BossRush{elementType}`) then
                table.insert(candidates, key)
            end
        end

        local rolled = self.GameUpgrades:RollFromPool(candidates, 1, excludeKeys)
        local picked = rolled and rolled[1]
        if picked then
            table.insert(pool, picked)
            excludeKeys[picked] = true
        end
    end

    return pool
end

function BossRush.PromptCards(self: Class, gateIndex: number)
    local pool = self:GetCardPool()
    if not pool or #pool <= 0 then
        return
    end

    local cardDisplayPool = {}
    for i, key in pool do
        cardDisplayPool[i] = GameUpgradesInfo:GetCard(key)
    end

    local attemptId = self.AttemptID
    local selected = self.CardSelector:PromptSelection(self:GetPlayers(), {
        Title = `Pick Card`,
        Text = "Select a card!",
        Cards = cardDisplayPool,
        VotePercentage = 0.60
    })
    if not selected or self.AttemptID ~= attemptId then
        return
    end

    for _, index in selected do
        local cardData = self.GameUpgrades:ApplyCard(pool[index])
        self.CardSelector:AddCard(cardData)
    end
end

function BossRush.TryPromptSkipGates(self: Class): boolean
    if not self:CanDecideFightBoss() then
        return
    end

    local skipped = false
    self:PromptGameVote({
        Title = "Skip & Fight Boss?",
        Text = "Vote to skip gates & start boss fight",
        AcceptText = "Continue",
        DeclineText = "Fight Boss",
        VotePercentage = 0.50,
        EndTime = os.time() + 15,
        OnCompleted = function(result: boolean)
            if result == false then
                skipped = true
            end
        end
    })
    return skipped
end

function BossRush.CompleteGate(self: Class, gate: Model, previousSpawnPartName: string?)
    local attemptId = self.AttemptID
    self.GameMaid.GateTimer = nil
    self.Replica:Set({ "EndTime" }, nil)
    self:SetPaused(true)
    self:PauseWaves()
    self:ClearSummons()
    self:ClearGateEnemies()

    local currentGateIndex = self:GetCurrentGateIndex() + 1
    self:GiveGateRewards(currentGateIndex)

    -- Damage boss from completing gate local currentGateCount = self:GetActiveGateCount()
    -- local currentGateIndex = self:GetCurrentGateIndex() print("Damaging boss from gate
    -- completion!: ", currentGateIndex) self:DamageBossFromGate(currentGateIndex)

    -- Prompt cards from completing gate
    self:PromptCards(currentGateIndex)
    if self.AttemptID ~= attemptId then
        return
    end
    local skippedGates = self:TryPromptSkipGates()
    if self.AttemptID ~= attemptId then
        return
    end

    self.MapClass:UnloadSecondaryMap("Gate")

    self:DespawnGate(gate)
    self.CurrentGate = nil
    self.Replica:Set({ "GateIndex" }, currentGateIndex)

    self.MapClass.Replica:Set({ "SpawnPartName" }, previousSpawnPartName)
    for _, player in self:GetPlayers() do
        self.MapClass:TeleportCharacterToSpawn(player, true)
    end

    if skippedGates or self:GetActiveGateCount() <= 0 then
        self.FightingMainBoss = true
        self:ClearAllGates()
        self:ClearUnits()
        self:RefundAllPlayers()

        self.GameMaid.ReleaseVote = task.spawn(function()
            GameClass.PromptStartGameVote(self)
            if not self:IsActive() then
                return
            end
            self:ReleaseBoss()
        end)
    end
end

function BossRush.ClearGateEnemies(self: Class)
    for i = #self.Enemies, 1, -1 do
        local enemy = self.Enemies[i]
        if enemy == self.MainBossEnemyClass then
            continue
        end
        enemy:Destroy()
    end
end

function BossRush.RefundAllPlayers(self: Class)
    for _, gamePlayer in self.GamePlayers do
        local totalSpent = gamePlayer.GamePlayerStats.TotalYenSpent or 0
        if totalSpent > 0 then
            gamePlayer:AddYen(totalSpent)
        end
    end
end

-- Called by GamePlayerClass.TryPlaceUnit before placing
function BossRush.CanPlayerPlaceUnit(
    self: Class,
    player: Player,
    unitData: any,
    unitId: any,
    placementCFrame: CFrame,
    silent: boolean?
): boolean
    -- Inside a gate, or every gate is cleared
    if self.CurrentGate or self.FightingMainBoss then
        return true
    end

    local gamePlayer = self:GetGamePlayer(player)
    if gamePlayer and not silent then
        gamePlayer.PlayerClass:SendWarning("You can only place units inside gates until they're all cleared!", 5)
    end
    return false
end

-- Give rewards for completing a gate.
function BossRush.GiveGateRewards(self: Class, gateIndex: number)
    for _, player in self:GetPlayers() do
        local parameters = self:GetCompletionParameters(player)
        local gamemode, mapName, difficulty = parameters.Gamemode, parameters.MapName, parameters.Difficulty
        local actName = `Gate {gateIndex}`

        local gamePlayerClass = self:GetGamePlayer(player)
        local hasCompletedCurrentMap = gamePlayerClass
            and gamePlayerClass.PlayerClass:HasMapCompleted(gamemode, mapName, actName, difficulty)
        local isHost = if parameters.IsHost ~= nil then parameters.IsHost else self:GetAnyHost(player) == player

        local queueData = table.clone(parameters)
        queueData.ActName = actName
        local drops = table.clone(Information.StageDrops:GetDrops(queueData, {
            HasCompletedMap = hasCompletedCurrentMap,
            IsHost = isHost
        }))

        -- Eliminate drops that don't have the gate index actName
        for index = #drops, 1, -1 do
            local entry = drops[index]
            if not entry.ActName or entry.ActName ~= actName then
                table.remove(drops, index)
            end
        end

        gamePlayerClass:AddWinRewardDrops(self:GetBuffedRewardEntries(player, drops))
    end
end

return BossRush
