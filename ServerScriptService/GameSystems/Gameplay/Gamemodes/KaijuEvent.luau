local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Information = require(ReplicatedStorage.Shared.Information)
local TableUtils = require(ReplicatedStorage.Shared.Utils.Table)
local LootPlan = require(ReplicatedStorage.Shared.LootPlan)
local GeneralUtils = require(ReplicatedStorage.Shared.Utils)
local UnitUtils = require(ReplicatedStorage.Shared.UnitUtils)
local PlayerClasses = require(ServerStorage.Modules.PlayerClasses)
local EnemyClass = require(ServerScriptService.GameSystems.EnemySystem.EnemyClass)
local EnemyPassiveUtils = require(ServerScriptService.GameSystems.EnemySystem.EnemyPassiveUtils)

local GameClass = require(ServerScriptService.GameSystems.Gameplay.ServerGameplay.GameClass)
local RiftClass = require(ServerScriptService.GameSystems.RiftSystem.RiftClass)
local KaijuRiftFlight = require(ReplicatedStorage.Shared.KaijuRiftFlight)

local BaseGamemode = require(ServerScriptService.GameSystems.Gameplay.Gamemodes.Story)

local KaijuEvent = {}
KaijuEvent.__index = KaijuEvent
setmetatable(KaijuEvent, BaseGamemode)

type KaijuEvent = typeof(setmetatable(
    {} :: {
        PendingRiftSpawnCFrame: CFrame?
    },
    KaijuEvent
))

export type Class = KaijuEvent & GameClass.Class

-- Path indexes set for each specific lane
const KAIJU_SPAWN_PATH = 1
const HOMUNCULI_PATH = 2
const BURROW_PATH = 4
const ENVY_PATH = 3

-- Merge/Clash constants
const FIGHT_DURATION = 1.5
const ROAR_DELAY = 5
const ROAR_STUN_DURATION = 2
const CLASH_COOLDOWN = 8 -- game seconds after a roar or merge; passing enemies keep walking to space out clashes
const CLASH_TAG = "Clash" -- enemies from wave batches with this tag stop at the crossing and wait
const PASS_WINDOW = 0.3 -- seconds an enemy walking through counts as at the crossing, so anything touching it still merges

const MERGED_TYPE = "Elite 3"
const MERGED_BOSS_TYPE = "Boss 3"
const MERGED_REWARDS_ACT = "Merged" -- Stage Drop Data Act for merged kill rewards
const MERGED_LEAK_DAMAGE = 3 -- stocks lost when a merged monster reaches base (a merged boss still ends the run)

-- Rift constants
const RIFT_CHANCE = 0.04
const RIFT_PITY = 25
const RIFT_CHANCE_PER_MERGED_KILL = 0.0015
const RIFT_CHANCE_BONUS_CAP = 0.03

-- Reuse map reward pity storage across acts and difficulties.
local RiftPityEntry = {
    Gamemode = "KaijuEvent",
    MapName = "KaijuEvent",
    ActName = "Any",
    Difficulty = "Any",
    Asset = "KaijuEventRift"
}

-- Burrow lane constants
const BURROW_INTERVAL = 3
const BURROW_BATCH = { Type = "Elite 1", Count = 1, Path = BURROW_PATH, Tags = { CLASH_TAG } }

-- Envy constants
const ENVY_INTERVAL = 4
const ENVY_DURATION = 10 -- seconds to find the copied unit
const ENVY_OFFSET = 4 -- studs from the unit it copies
const ENVY_PLACEMENT_ATTEMPTS = 10 -- random spots checked before the copy is placed anyway
const ENVY_TYPE = "Boss 4"
const ENVY_MODEL = "KaijuEnvyEnemy"

-- Each path's side, and the node where its enemies stop to clash (Envy's path never
-- clashes)
const PATHS = {
    [KAIJU_SPAWN_PATH] = { Side = "Kaiju", ClashNode = 34 },
    [HOMUNCULI_PATH] = { Side = "Homunculi", ClashNode = 40 },
    [BURROW_PATH] = { Side = "Kaiju", ClashNode = 6 }
}

const OPPOSITE_SIDE = { Kaiju = "Homunculi", Homunculi = "Kaiju" }
const FLAT = Vector3.new(1, 0, 1)

local MergedRarities = LootPlan.newSingle()
MergedRarities:AddLootFromTable({ Rare = 50, Epic = 30, Legendary = 15, Mythic = 5 })

function KaijuEvent.new(params: GameClass.Parameters?): Class
    local self = setmetatable(
        BaseGamemode.new(TableUtils.Merge(params, {
            Difficulty = "Hard",
            MapName = "KaijuEvent"
        })) :: any,
        KaijuEvent
    ) :: Class

    print(`running {script.Name} gamemode`)
    self:UpdateMapData()

    self:SetTutorial("KaijuEvent")

    self.Waiting = { Kaiju = {}, Homunculi = {} }
    self.ClashTimes = { Kaiju = {}, Homunculi = {} }
    self.Replica:Set({ "LaneTimes" }, {})
    self.RiftChanceBonus = 0
    self.PendingRiftSpawnCFrame = nil
    self.ClashCooldownEnd = 0
    self:ResetKaijuHUD(true)

    self.GameCreated:Connect(function()
        self:ResetRiftState()
        self.RiftChanceBonus = 0
        self.ClashCooldownEnd = 0
        self:ResetKaijuHUD(true)
    end)

    self.GameStarted:Connect(function()
        self:ResetRiftState()
    end)

    self.GameEnded:Connect(function()
        self:ResetKaijuHUD(false)
    end)

    self.EnemyAdded:Connect(function(enemy: EnemyClass.Class)
        self:TrackEnemy(enemy)
    end)

    self.WaveStarted:Connect(function(wave: number)
        if wave % BURROW_INTERVAL == 0 then
            self.GameMaid:Add(task.spawn(function()
                self:SpawnBatch(BURROW_BATCH, wave)
            end))
        end
        if wave % ENVY_INTERVAL == 0 then
            self:StartEnvy()
        end
    end)

    -- Spawn the rift selected before the rewards were displayed.
    self.GameEnded:Connect(function(isVictory: boolean, endInfo: {})
        local spawnCFrame = self.PendingRiftSpawnCFrame
        if not spawnCFrame or self.Maid.Rift then
            return
        end

        task.defer(function()
            if self.PendingRiftSpawnCFrame ~= spawnCFrame then
                return
            end

            print(`Monster Clash Event helicopter started spawning`)

            self:SendGameWarning({
                Text = "Helicopter Incoming!",
                SubText = "Enter the helicopter once it arrives!",
                Duration = 5,
                UseOsTime = true,
                PersistAfterGameEnd = true
            })
        end)

        local startedAt = workspace:GetServerTimeNow()
        local eventInfo = Information.Events.KaijuEvent
        local rift = self:SpawnRift({
            RiftName = "KaijuEventRift",
            SpawnCFrame = spawnCFrame,
            AppearOnSpawn = false,
            ArrivalStartedAt = startedAt,
            ArrivalDuration = KaijuRiftFlight.Duration,
            QueueData = TableUtils.Merge(self:GetQueueData(), {
                RiftName = "KaijuEventRift",
                GamemodeDisplayName = if eventInfo then `{eventInfo.DisplayName} Rift` else nil
            }),
            GameClass = self :: {},
            ActionText = "Start Rift",
            OnEnter = function(rift: RiftClass.Class, player: Player)
                if player ~= self:GetAnyHost() then
                    local playerClass = PlayerClasses[player]
                    if playerClass then
                        playerClass:SendWarning(`Only the host can start the rift!`)
                    end
                    return
                end

                rift:StartRift({
                    Players = table.clone(self:GetPlayers()),
                    Leader = player
                })
            end
        })
        self.Maid.Rift = rift

        -- Real time: the arrival continues after the match clock stops.
        local arrivalThread = task.delay(KaijuRiftFlight.Duration, function()
            if self.Maid.Rift == rift then
                rift:SetActive(true)
                self:HandleAuto()
            end
        end)
        rift.Maid:Add(function()
            pcall(task.cancel, arrivalThread)
        end)
    end)

    return self
end

function KaijuEvent.IsRift(self: Class): boolean
    return self:GetParameters().RiftName ~= nil
end

function KaijuEvent.IsRestartDisabled(
    self: Class
): boolean -- restart sends back to normal gamemode, non rift variant as QOL
    if self:IsRift() and self.Result ~= true then
        return true
    end
    return BaseGamemode.IsRestartDisabled(self)
end

function KaijuEvent.Restart(self: Class)
    if self:IsRestartDisabled() then
        return
    end

    if self:IsRift() then
        local parameters = table.clone(self:GetParameters())
        parameters.RiftName = nil
        self:SetParameters(parameters)
        self:UpdateMapData()
    end
    return GameClass.Restart(self)
end

function KaijuEvent.ResetRiftState(self: Class)
    self.PendingRiftSpawnCFrame = nil
    self.Maid.Rift = nil
end

function KaijuEvent.HandleEndResult(self: Class, isVictory: boolean, endInfo: {}?): {}
    local result = BaseGamemode.HandleEndResult(self, isVictory, endInfo)
    self.PendingRiftSpawnCFrame = nil

    if not isVictory or self:IsRift() then
        return result
    end

    local host = self:GetAnyHost()
    local playerClass = host and PlayerClasses[host]
    if not playerClass then
        return result
    end

    -- Match the eligibility check used when saving completions.
    local requiredAssetInfo = self:GetRequiredAssetInfo()
    if requiredAssetInfo[host] == false then
        return result
    end

    local pityData = playerClass:GetPityData(RiftPityEntry)
    local nextPity = math.min((pityData.Pity or 0) + 1, RIFT_PITY)
    local chance = RIFT_CHANCE + self.RiftChanceBonus

    if nextPity >= RIFT_PITY or GeneralUtils:RollChance(chance) then
        self.PendingRiftSpawnCFrame = self:GetRiftSpawnCFrame()

        if not self.PendingRiftSpawnCFrame then
            warn(`{script.Name}: RiftSpawnPart missing from map`)
        end
    end

    -- Only the host gains progress or resets pity. Preserve progress if the map is
    -- missing its spawn point.
    playerClass:SetPity(RiftPityEntry, if self.PendingRiftSpawnCFrame then 0 else nextPity)

    return result
end

function KaijuEvent.ShouldCollapseResults(self: Class): boolean
    return self.PendingRiftSpawnCFrame ~= nil or BaseGamemode.ShouldCollapseResults(self)
end

function KaijuEvent.HandleAuto(self: Class)
    if self.PendingRiftSpawnCFrame then
        local rift = self.Maid.Rift
        local host = self:GetAnyHost()
        local gamePlayer = host and self:GetGamePlayer(host)
        if rift and rift:IsActive() and gamePlayer and gamePlayer:IsAutoPlayEnabled() then
            rift:Request_EnterRift(host)
        end
        return
    end

    BaseGamemode.HandleAuto(self)
end

function KaijuEvent.GetRiftSpawnCFrame(self: Class): CFrame?
    local map = self.MapClass:GetMap()
    if not map then
        return
    end

    local spawnPart = map:FindFirstChild("RiftSpawnPart", true)
    if not spawnPart or not spawnPart:IsA("BasePart") then
        return
    end

    return spawnPart.CFrame
end

function KaijuEvent.GetEnemySpawnPath(self: Class, batch: {}): number
    return batch.Path or 1
end

-- Wave batch tables are shared by every enemy they spawn, so each enemy gets its own copy
-- of the batch's tags
function KaijuEvent.ModifyEnemySpawnInfo(self: Class, info: EnemyClass.EnemyInfo): EnemyClass.EnemyInfo
    info.Tags = table.clone(info.Tags)
    return BaseGamemode.ModifyEnemySpawnInfo(self, info)
end

-- // HUD All HUD deadlines share the TimeManager/SessionTime epoch and respect game speed
-- and pause.
function KaijuEvent.ResetKaijuHUD(self: Class, active: boolean)
    self.KaijuHUDActive = active
    self.RoarDeadlines = { Kaiju = {}, Homunculi = {} }
    self.Replica:Set({ "KaijuHUD" }, { RoarTimes = {} })
end

function KaijuEvent.SetEnvyHUDStatus(self: Class, status: string, foundBy: string?)
    if not self.KaijuHUDActive then
        return
    end

    local now = self.TimeManager.Time
    local previous = self.Replica.Data.KaijuHUD.Envy
    local startedAt = if status == "Hidden" then now else (previous and previous.StartedAt or now)
    local endsAt = if status == "Hidden" then now + ENVY_DURATION else (previous and previous.EndsAt or now)

    self.Replica:Set({ "KaijuHUD", "Envy" }, {
        Status = status,
        StartedAt = startedAt,
        EndsAt = endsAt,
        ChangedAt = now,
        FoundBy = foundBy
    })
end

-- // Clash
function KaijuEvent.TrackEnemy(self: Class, enemy: EnemyClass.Class)
    local path = PATHS[enemy:GetPathIndex()]
    if not path or enemy:HasTag("Merged") then
        return
    end

    local side = path.Side
    enemy:AddHook("WaypointReached", function(waypoint: number)
        if waypoint == path.ClashNode then
            self:EnterClash(enemy, side)
        elseif waypoint < path.ClashNode then
            self:SetClashTime(enemy, side, self:GetClashTime(enemy, path.ClashNode))
        end
    end)
    enemy.Destroyed:Once(function()
        self.Waiting[side][enemy] = nil
        self.RoarDeadlines[side][enemy] = nil
        self:SetClashTime(enemy, side, nil)
    end)

    self:SetClashTime(enemy, side, self:GetClashTime(enemy, path.ClashNode))
end

-- Game time this enemy is expected to reach its clash node at its current speed
function KaijuEvent.GetClashTime(self: Class, enemy: EnemyClass.Class, clashNode: number): number?
    local waypoint = enemy:GetWaypointIndex()
    local speed = enemy:GetCalculatedSpeed()
    if waypoint >= clashNode or speed <= 0 then
        return
    end

    local path = self.MapClass:GetPath(enemy:GetPathIndex())
    local distance = 0
    for node = waypoint, clashNode - 1 do
        local length = ((path[node + 1] - path[node]) * FLAT).Magnitude
        distance += if node == waypoint then length * (1 - enemy.PathProgress) else length
    end

    -- Speed is per real second, the clock runs in game time
    return self.TimeManager.Time + distance / speed * self.TimeManager.Speed
end

function KaijuEvent.SetClashTime(self: Class, enemy: EnemyClass.Class, side: string, clashTime: number?)
    self.ClashTimes[side][enemy] = clashTime
    self:UpdateTimers()
end

-- Replicates when each lane next reaches the crossing, and the soonest time the two lanes
-- could merge there
function KaijuEvent.UpdateTimers(self: Class)
    local laneTimes = self.Replica.Data.LaneTimes
    for side, times in self.ClashTimes do
        local laneTime
        for _, time in times do
            laneTime = if laneTime then math.min(laneTime, time) else time
        end
        if laneTime ~= laneTimes[side] then
            self.Replica:Set({ "LaneTimes", side }, laneTime)
        end
    end

    if self.KaijuHUDActive then
        local roarTimes = self.Replica.Data.KaijuHUD.RoarTimes
        for side, deadlines in self.RoarDeadlines do
            local roarTime
            for _, deadline in deadlines do
                roarTime = if roarTime then math.min(roarTime, deadline) else deadline
            end
            if roarTime ~= roarTimes[side] then
                self.Replica:Set({ "KaijuHUD", "RoarTimes", side }, roarTime)
            end
        end
    end

    -- Enemies that reach the crossing during a cooldown walk through, so they can't merge
    local now = self.TimeManager.Time
    local function isHeld(time: number): boolean
        return time <= now or time >= self.ClashCooldownEnd
    end

    local mergeTime
    for kaiju, kaijuTime in self.ClashTimes.Kaiju do
        for homunculus, homunculusTime in self.ClashTimes.Homunculi do
            -- The first to arrive only waits if it's a clash spawn, otherwise they have
            -- to touch
            local first = if kaijuTime <= homunculusTime then kaiju else homunculus
            local window = if first:HasTag(CLASH_TAG) then ROAR_DELAY else PASS_WINDOW
            if math.abs(kaijuTime - homunculusTime) > window then
                continue
            end
            if not isHeld(kaijuTime) or not isHeld(homunculusTime) then
                continue
            end

            local time = math.max(kaijuTime, homunculusTime)
            mergeTime = if mergeTime then math.min(mergeTime, time) else time
        end
    end

    if mergeTime ~= self.Replica.Data.MergeTime then
        self.Replica:Set({ "MergeTime" }, mergeTime)
    end
end

function KaijuEvent.EnterClash(self: Class, enemy: EnemyClass.Class, side: string)
    -- Right after a roar or merge, enemies walk through so whatever is leaving clears the
    -- crossing first
    if self.TimeManager.Time < self.ClashCooldownEnd then
        self:SetClashTime(enemy, side, nil)
        return
    end

    if next(self.Waiting[OPPOSITE_SIDE[side]]) then
        self:Merge(enemy, side)
        return
    end

    self.Waiting[side][enemy] = true
    local isClash = enemy:HasTag(CLASH_TAG)
    if isClash then
        self.RoarDeadlines[side][enemy] = self.TimeManager.Time + ROAR_DELAY
    end
    self:SetClashTime(enemy, side, self.TimeManager.Time)

    -- Everyone else walks through, but still merges with anything that touches it at the
    -- crossing
    if not isClash then
        enemy.Maid.ClashTimer = self.TimeManager:Delay(PASS_WINDOW, function()
            self.Waiting[side][enemy] = nil
            self:SetClashTime(enemy, side, nil)
        end)
        return
    end

    -- Clash spawns stop and wait for the other lane, and roar if nobody comes
    enemy:AddModifiers({ "Stationary" })
    enemy.Maid.ClashTimer = self.TimeManager:Delay(ROAR_DELAY, function()
        self:Roar(enemy, side)
    end)
end

function KaijuEvent.Roar(self: Class, enemy: EnemyClass.Class, side: string)
    self.Waiting[side][enemy] = nil
    self.RoarDeadlines[side][enemy] = nil
    self.ClashCooldownEnd = self.TimeManager.Time + CLASH_COOLDOWN
    if self.KaijuHUDActive then
        self.Replica:Set({ "KaijuHUD", "Clash" }, {
            Status = "Roaring",
            StartedAt = self.TimeManager.Time,
            EndsAt = self.TimeManager.Time + ROAR_STUN_DURATION,
            CooldownEnd = self.ClashCooldownEnd
        })
    end
    self:SetClashTime(enemy, side, nil)
    -- enemy:PlayAnimation("Roar")

    for _, unit in self:GetGamePlayerUnits() do
        enemy:StunUnit(unit, { Duration = ROAR_STUN_DURATION })
    end
    enemy:RemoveModifiers({ "Stationary" })
end

function KaijuEvent.Merge(self: Class, arriving: EnemyClass.Class, side: string)
    local group = { arriving }
    self.ClashTimes[side][arriving] = nil
    self.RoarDeadlines[side][arriving] = nil

    for waitingSide, waiting in self.Waiting do
        for enemy in waiting do
            enemy.Maid.ClashTimer = nil
            self.ClashTimes[waitingSide][enemy] = nil
            self.RoarDeadlines[waitingSide][enemy] = nil
            table.insert(group, enemy)
        end
        table.clear(waiting)
    end
    -- Covers the fight, then gives the merged monster time to clear the crossing
    self.ClashCooldownEnd = self.TimeManager.Time + FIGHT_DURATION + CLASH_COOLDOWN
    if self.KaijuHUDActive then
        self.Replica:Set({ "KaijuHUD", "Clash" }, {
            Status = "Merging",
            StartedAt = self.TimeManager.Time,
            EndsAt = self.TimeManager.Time + FIGHT_DURATION,
            CooldownEnd = self.ClashCooldownEnd
        })
    end
    self:UpdateTimers()

    for _, enemy in group do
        enemy:AddModifiers({ "Stationary" })
        enemy:MakeUntargetable(FIGHT_DURATION)
        -- enemy:PlayAnimation("Attack")
    end

    self.GameMaid:Add(self.TimeManager:Delay(FIGHT_DURATION, function()
        local health, isBoss = 0, false
        for _, enemy in group do
            if not enemy.Alive then
                continue
            end
            health += enemy:GetMaxHealth()
            isBoss = isBoss or enemy:IsBoss()
        end

        -- Spawn before destroying, so the wave never counts as cleared in between
        self:SpawnMerged(health, isBoss)

        for _, enemy in group do
            if enemy.Alive then
                enemy:Destroy()
            end
        end
    end))
end

function KaijuEvent.SpawnMerged(self: Class, health: number, isBoss: boolean)
    -- Spawn at full health with 75% of the combined maximum HP.
    local merged = self:SpawnEnemy({
        Type = if isBoss then MERGED_BOSS_TYPE else MERGED_TYPE,
        Health = health * 0.75,
        PathIndex = KAIJU_SPAWN_PATH,
        WaypointIndex = PATHS[KAIJU_SPAWN_PATH].ClashNode,
        Wave = self:GetWave(),
        Tags = { "Merged" },
        BypassPause = true
    })
    if not merged then
        return
    end

    local rarity = MergedRarities:GetRandomLoot()
    merged:SetAttribute("Rarity", rarity)
    merged:OnDeath(function()
        self.RiftChanceBonus = math.min(self.RiftChanceBonus + RIFT_CHANCE_PER_MERGED_KILL, RIFT_CHANCE_BONUS_CAP)
        self:GiveMergedRewards()

        -- Kaiju Hunt progress
        for _, player in self:GetPlayers() do
            local playerClass = PlayerClasses[player]
            if playerClass then
                playerClass:IncrementQuestObjective("KaijuHunt", 1, { Rarity = rarity })
            end
        end
    end)
end

-- Same pattern as Boss Rush gate rewards
function KaijuEvent.GiveMergedRewards(self: Class)
    for _, player in self:GetPlayers() do
        local gamePlayer = self:GetGamePlayer(player)
        if not gamePlayer then
            continue
        end

        local queueData = TableUtils.Merge(self:GetCompletionParameters(player), { ActName = MERGED_REWARDS_ACT })
        local drops = {}
        for _, entry in Information.StageDrops:GetDrops(queueData, { IsHost = self:GetAnyHost(player) == player }) do
            if entry.ActName == MERGED_REWARDS_ACT then
                table.insert(drops, entry)
            end
        end

        gamePlayer:TryWinRewardDrops(self:GetBuffedRewardEntries(player, drops))
    end
end

-- // Envy Envy copies a random player's placed unit as a real unit that doesn't attack.
-- Clicking the copy removes it, otherwise Envy runs the Envy path to base
function KaijuEvent.StartEnvy(self: Class)
    if self.GameMaid.EnvyMimic then
        return
    end

    local unit = EnemyPassiveUtils:GetRandomUnits(nil, {
        GameID = self.GameID,
        Filter = function(unit)
            return not unit:IsFarm() and not unit:IsClone()
        end
    })[1]
    if not unit then
        return
    end

    self:SendGameWarning({
        Text = "Jealousy Shifted into a Unit!",
        SubText = "Find and click on it before it spawns as a monster!",
        Duration = 3,
        UseOsTime = true
    })

    local mimic = unit:Clone({
        CFrame = self:GetEnvyMimicCFrame(unit),
        Upgrade = unit:GetUpgrade(),
        HiddenUnitManager = true,
        Unsellable = true,
        Unupgradeable = true,
        SelectedOnPlacement = false,
        DisablePlacementSound = true,
        PassivesDisabled = true,
        AbilitiesDisabled = true
    })
    -- Set before replicating so clients receive it with the unit
    mimic:SetAttribute("EnvyMimic", true)
    mimic:Initialize()
    mimic:PauseAttackLoop()

    -- Replicated without joining the player's units, so it never counts for placement,
    -- caps, buffs or passives
    self:ReplicateClone(mimic)

    -- Destroyed on reveal, timeout, restart or game end
    self.GameMaid.EnvyMimic = mimic

    -- Copy attack visuals without starting the mimic's attack loop.
    mimic.Maid:Add(unit.AttackStarted:Connect(function(skillName, _attackType, attackInfo)
        if self.GameMaid.EnvyMimic ~= mimic or not next(mimic) then
            return
        end

        local targetCFrame = attackInfo.TargetCFrame
        local attackParams = attackInfo.AttackParams or {}
        local mimicCFrame = mimic:GetCFrame()

        mimic:SetTargetPosition(targetCFrame.Position)
        mimic:CastVFX({
            VFXName = attackParams.VFXName or unit:GetUnitName(),
            SkillName = skillName,
            UnitAttackCFrame = UnitUtils:GetFacingTargetCFrame(mimicCFrame.Position, targetCFrame.Position),
            TargetCFrame = targetCFrame,
            -- Overlapping attacks (e.g. Starrk's) would otherwise cut each other's VFX on
            -- the mimic too
            Overlap = attackParams.AllowOverlap
        })
    end))

    self:SetEnvyHUDStatus("Hidden")
    self.GameMaid.EnvyTimeout = self.TimeManager:Delay(ENVY_DURATION, function()
        self:SetEnvyHUDStatus("Escaped")
        self.GameMaid.EnvyMimic = nil
        self:SpawnEnvy()
    end)
end

-- A valid placement spot beside the copied unit, same check as a normal placement
function KaijuEvent.GetEnvyMimicCFrame(self: Class, unit): CFrame
    local unitName = unit:GetUnitName()
    local cframe
    for _ = 1, ENVY_PLACEMENT_ATTEMPTS do
        local angle = math.random() * math.pi * 2
        cframe = unit:GetCFrame() + Vector3.new(math.cos(angle), 0, math.sin(angle)) * ENVY_OFFSET
        if UnitUtils:IsPlacementAllowed(unitName, cframe, { GameID = self.GameID }) then
            return cframe
        end
    end

    -- No valid spot found, place it on the last one tried
    return cframe
end

function KaijuEvent.Request_RevealEnvy(self: Class, player: Player)
    if not self.GameMaid.EnvyMimic or not self:HasPlayer(player) then
        return
    end

    self.GameMaid.EnvyTimeout = nil
    self.GameMaid.EnvyMimic = nil
    self:SetEnvyHUDStatus("Found", player.DisplayName)
end

function KaijuEvent.SpawnEnvy(self: Class)
    self:SendGameWarning({
        Text = "Jealousy Spawned as a Monster!",
        SubText = "",
        Duration = 3,
        UseOsTime = true
    })

    local wave = self:GetWave()
    self:SpawnEnemy({
        Type = ENVY_TYPE,
        Name = "Jealousy",
        ModelName = ENVY_MODEL,
        Health = self:GetEnemyHealth({ Type = ENVY_TYPE }, wave) * self:GetHealthScaling(wave),
        PathIndex = ENVY_PATH,
        Wave = wave
    })
end

-- Merged monsters cost more stocks when they leak. Merged bosses keep the default boss
-- damage
function KaijuEvent.OnEnemyReachedBase(self: Class, enemy: EnemyClass.Class)
    if enemy:HasTag("Merged") and not enemy:IsBoss() and not enemy:IsDisabledBaseDamage() then
        self:TakeBaseDamage(MERGED_LEAK_DAMAGE)
        return
    end
    BaseGamemode.OnEnemyReachedBase(self, enemy)
end

function KaijuEvent.UpdateScaling(self: Class, parameters: GameClass.Parameters?)
    local parameters = table.clone(parameters or self:GetParameters())
    parameters.Gamemode = "Event"
    parameters.Type = if self:IsRift() then "KaijuEventRift" else "KaijuEvent"
    GameClass.UpdateScaling(self, parameters)
end

function KaijuEvent.GetStageRewards(self: Class, player: Player)
    local rewards = BaseGamemode.GetStageRewards(self, player)
    if not self:IsRift() then
        return rewards
    end

    local parameters = self:GetParameters()
    local riftRewards = Information.StageDrops:GetDrops(TableUtils.Merge(parameters, {
        Gamemode = parameters.RiftName
    }))
    return TableUtils.Extend(rewards, riftRewards)
end

function KaijuEvent.UpdateMapData(self: Class, parameters: GameClass.Parameters?)
    local storedParameters = self:GetParameters()
    local eventInfo = Information.Events.KaijuEvent
    local riftDisplayName = if storedParameters.RiftName == "KaijuEventRift" and eventInfo
        then `{eventInfo.DisplayName} Rift`
        else nil

    if storedParameters.GamemodeDisplayName ~= riftDisplayName then
        local updatedParameters = table.clone(storedParameters)
        updatedParameters.GamemodeDisplayName = riftDisplayName
        self:SetParameters(updatedParameters)
    end

    local lookupParameters = table.clone(parameters or self:GetParameters())
    lookupParameters.Gamemode = "Event"
    return BaseGamemode.UpdateMapData(self, lookupParameters)
end

function KaijuEvent.IsAnnouncePathDisabled(self: Class): boolean
    return true
end

return KaijuEvent
