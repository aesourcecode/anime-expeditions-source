-- Soul Furnace lifecycle and integration with the shared game classes.
local ServerScriptService = game:GetService("ServerScriptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BaseInfiniteEvent = require(ServerScriptService.GameSystems.Gameplay.Gamemodes.Event.BaseInfiniteEvent)
local GameClass = require(ServerScriptService.GameSystems.Gameplay.ServerGameplay.GameClass)
local Infinite = require(ServerScriptService.GameSystems.Gameplay.Gamemodes.Infinite)
local Information = require(ReplicatedStorage.Shared.Information)
local GeneralUtils = require(ReplicatedStorage.Shared.Utils)
local Config = require(script.Config)
local ForgeCatalog = require(script.ForgeCatalog)
local State = require(script.State)
local Waves = require(script.Waves)
local ForgeShop = require(script.ForgeShop)
local ForgeEffects = require(script.ForgeEffects)

local BOOST_STATS = { DamageBoost = "Damage", RangeBoost = "Range", SpeedBoost = "SPA" }

local BREAKTHROUGH_DURATION = 4
local FORGE_FAIL_MESSAGES = {
    QueueFull = "The forge queue is full.",
    PathLimit = "No more paths can be changed.",
    InsufficientSouls = "Not enough souls.",
    HeatLocked = "Fill more Heat Bars to unlock this.",
    BoostCapped = "That boost is already maxed."
}
local BREAKTHROUGH_TEXT = {
    Minibosses = "Mini bosses now join the waves",
    ForgeTierII = "Forge Tier II unlocked",
    ElementalResistances = "Enemies resist an element on each path",
    ForgeTierIII = "Forge Tier III unlocked",
    ArchetypalResistances = "Enemies resist an archetype on each path"
}

type Connection = typeof((nil :: GameClass.Class).GameStarted:Connect(function() end))
type PlayerRemovingConnect = (unknown, (Player) -> ()) -> Connection
type ChangedConnect = (unknown, () -> ()) -> Connection

local SoulFurnace = setmetatable({}, BaseInfiniteEvent)
SoulFurnace.__index = SoulFurnace

function SoulFurnace.new(parameters)
    local self = setmetatable(BaseInfiniteEvent.new(parameters), SoulFurnace)
    self.SoulFurnaceState = nil
    self.SoulFurnaceRandom = Random.new()
    self.SoulFurnaceRequestTimes = {}
    self.SoulFurnaceDropId = 0
    self.SoulFurnaceLaneResistances = {}
    self.SoulFurnaceWaveSettings = {}
    self.SoulFurnaceShops = {}
    self.SoulFurnaceForgeResults = {}
    self.SoulFurnaceCandyPaid = {}
    self.SoulFurnaceAutoForgeScheduled = {}
    self.SoulFurnaceAutoForging = {}
    -- AutoRejoin may restore before wallets exist; apply when AddPlayer / Reset runs.
    self.SoulFurnacePendingAutoForge = {}
    self:UpdateScaling()

    self.Maid:GiveTask(self.GameCreated:Connect(function()
        self:ResetSoulFurnace()
    end))
    self.Maid:GiveTask(self.GamePlayerAdded:Connect(function(gamePlayer)
        if self.SoulFurnaceState then
            local owner = tostring(gamePlayer.Player.UserId)
            State.AddPlayer(self.SoulFurnaceState, owner)
            self:ApplyPendingAutoForge(owner)
            self:CreateSoulFurnaceShop(gamePlayer.Player)
            self:ReplicateSoulFurnace()
        end
    end))
    self.Maid:GiveTask((self.GamePlayerRemoving.Connect :: PlayerRemovingConnect)(
        self.GamePlayerRemoving,
        function(player)
            self:SettleSoulFurnaceCandy(player)
            local owner = tostring(player.UserId)
            if self.SoulFurnaceState then
                State.ClearForges(self.SoulFurnaceState, owner)
            end
            if self.GameMaid then
                self.GameMaid[`SoulFurnaceForge{owner}`] = nil
                self.GameMaid[`SoulFurnaceShop{owner}`] = nil
            end
            self.SoulFurnaceShops[player] = nil
            self.SoulFurnaceRequestTimes[owner] = nil
            self.SoulFurnaceAutoForgeScheduled[owner] = nil
            self.SoulFurnaceAutoForging[owner] = nil
            self.SoulFurnacePendingAutoForge[owner] = nil
        end
    ))
    self.Maid:GiveTask(self.UnitAdded:Connect(function(unit)
        self:ApplySoulFurnaceBoostsToUnit(unit)
        self:ReplicateSoulFurnace()
        self:ScheduleAllAutoForges()
    end))
    for _, changed in { self.UnitRemoved, self.GameStarted } do
        self.Maid:GiveTask((changed.Connect :: ChangedConnect)(changed, function()
            self:ReplicateSoulFurnace()
            self:ScheduleAllAutoForges()
        end))
    end
    self.Maid:GiveTask(self.EnemyAdded:Connect(function(enemy)
        self:ApplySoulFurnaceResistances(enemy)
        self:ReplicateSoulFurnace()
        self:ScheduleAllAutoForges()
    end))
    for _, removed in { self.EnemyRemoved, self.SummonRemoved } do
        self.Maid:GiveTask(removed:Connect(function(entity)
            if self.SoulFurnaceState and self.SoulFurnaceState.Active then
                self:SyncSoulFurnacePaths(entity)
                self:ReplicateSoulFurnace()
                self:ScheduleAllAutoForges()
            end
        end))
    end
    return self
end

-- Infinite.InitializeSessionStats dereferences a nil forcedStats in the current source.
-- Supply a non-nil table and include wins/losses through GameClass.
function SoulFurnace.InitializeSessionStats(self, forcedStats)
    return GameClass.InitializeSessionStats(self, forcedStats or {})
end

-- Settle candy before copying reward history into the rejoin payload. The existing
-- paid-total guard also covers failed teleports and player removal.
function SoulFurnace.GetAutoRejoinData(self, players)
    local players = players or self:GetPlayers()
    for _, player in players do
        self:SettleSoulFurnaceCandy(player)
    end
    local data = GameClass.GetAutoRejoinData(self, players)
    local state = self.SoulFurnaceState
    if not state or typeof(data) ~= "table" or typeof(data.Players) ~= "table" then
        return data
    end
    for _, player in players do
        local owner = tostring(player.UserId)
        local playerData = data.Players[owner]
        local wallet = state.Wallets[owner]
        if typeof(playerData) == "table" and wallet and next(wallet.AutoForgePriorities) then
            playerData.AutoForgePriorities = table.clone(wallet.AutoForgePriorities)
        end
    end
    return data
end

function SoulFurnace.SanitizeAutoForgeSnapshot(self, priorities)
    if typeof(priorities) ~= "table" then
        return nil
    end
    local maxPriority = Config.MaxAutoForgePriority
    local cleaned = {}
    for recipeId, priority in priorities do
        if
            typeof(recipeId) == "string"
            and typeof(priority) == "number"
            and priority == priority
            and priority % 1 == 0
            and priority >= 1
            and priority <= maxPriority
        then
            cleaned[recipeId] = priority
        end
    end
    if not next(cleaned) then
        return nil
    end
    return cleaned
end

function SoulFurnace.ApplyPendingAutoForge(self, owner)
    local pending = self.SoulFurnacePendingAutoForge[owner]
    local state = self.SoulFurnaceState
    local wallet = state and state.Wallets[owner]
    if not pending or not wallet then
        return false
    end
    -- Fresh match: restore priorities only. Cursor stays nil so round-robin starts at #1.
    wallet.AutoForgePriorities = table.clone(pending)
    wallet.AutoForgeCursor = nil
    self.SoulFurnacePendingAutoForge[owner] = nil
    for player in self.GamePlayers do
        if tostring(player.UserId) == owner then
            self:ScheduleAutoForge(player)
            break
        end
    end
    return true
end

function SoulFurnace.RestoreAutoRejoinData(self, autoRejoinData)
    GameClass.RestoreAutoRejoinData(self, autoRejoinData)
    if typeof(autoRejoinData) ~= "table" or typeof(autoRejoinData.Players) ~= "table" then
        return
    end
    local appliedAny = false
    for owner, playerData in autoRejoinData.Players do
        if typeof(owner) ~= "string" or typeof(playerData) ~= "table" then
            continue
        end
        local snapshot = self:SanitizeAutoForgeSnapshot(playerData.AutoForgePriorities)
        if snapshot then
            self.SoulFurnacePendingAutoForge[owner] = snapshot
            if self:ApplyPendingAutoForge(owner) then
                appliedAny = true
            end
        end
    end
    if appliedAny then
        self:ReplicateSoulFurnace()
    end
end

function SoulFurnace.AnnouncePathOpen(self, pathIndex)
    local state = self.SoulFurnaceState
    -- The starting lanes are already open. Only announce forged extra lanes.
    if not state or pathIndex <= Config.BasePathCount or pathIndex > Config.BasePathCount + state.AdditionalPaths then
        return
    end
    if self.MapClass:IsPathDisabled(pathIndex) then
        return
    end
    return GameClass.AnnouncePathOpen(self, pathIndex)
end

function SoulFurnace.UpdateScaling(self, parameters)
    local parameters = parameters or self:GetParameters()
    local scaling = Information.Maps:GetBestScalingEntry(parameters)
    if not scaling then
        scaling = Information.Maps:GetMapScaling({
            Gamemode = "Infinite",
            MapName = "Dressrosa",
            Difficulty = "Hard"
        })
    end
    if not scaling then
        scaling = self.MapData and self.MapData.Scaling
    end
    if scaling then
        self.Scaling = table.clone(scaling)
        self.Scaling.BaseHealth = table.clone(scaling.BaseHealth or {})
        self.Scaling.BaseHealth.Miniboss = self.Scaling.BaseHealth.Miniboss
            or self.Scaling.BaseHealth["Elite 3"]
            or self.Scaling.BaseHealth["Elite 1"]
            or 1
    end
end

-- Soul Furnace has its own progression; it must not raise HighestInfWave.
function SoulFurnace.SaveCompletionForPlayer(self, player, isVictory)
    return GameClass.SaveCompletionForPlayer(self, player, isVictory)
end

function SoulFurnace.ResetSoulFurnace(self)
    -- Keep auto-forge priorities across stage restart (not profile-persisted).
    local savedAutoForge = {}
    if self.SoulFurnaceState then
        for owner, wallet in self.SoulFurnaceState.Wallets do
            if next(wallet.AutoForgePriorities) then
                savedAutoForge[owner] = {
                    Priorities = table.clone(wallet.AutoForgePriorities),
                    Cursor = wallet.AutoForgeCursor
                }
            end
        end
        State.Stop(self.SoulFurnaceState)
    end
    local state = State.new(ForgeCatalog.Build(Config, Information.Traits.TraitData))
    self.SoulFurnaceState = state
    self.SoulFurnaceRequestTimes = {}
    self.SoulFurnaceDropId = 0
    self.SoulFurnaceWaveSettings = {}
    self.SoulFurnaceFinalBoss = nil
    self.SoulFurnaceForgeResults = {}
    self.SoulFurnaceCandyPaid = {}
    self.SoulFurnaceBreakthroughEndsAt = nil
    self.SoulFurnaceAutoForgeScheduled = {}
    self.SoulFurnaceAutoForging = {}
    self.Replica:Set({ "SoulFurnaceDrop" }, nil)
    self:ReplicateSoulFurnaceCatalog()
    for player, gamePlayer in self.GamePlayers do
        local owner = tostring(player.UserId)
        local wallet = State.AddPlayer(state, owner)
        local saved = savedAutoForge[owner]
        if saved then
            wallet.AutoForgePriorities = table.clone(saved.Priorities)
            wallet.AutoForgeCursor = saved.Cursor
        end
        -- AutoRejoin pending wins if present (fresh match after teleport).
        self:ApplyPendingAutoForge(owner)
        -- Trash only clears the match hotbar; reload the real team on restart like
        -- Summer2026Event.
        gamePlayer.HotbarClass:Reset()
        self:CreateSoulFurnaceShop(player)
    end
    self.SoulFurnaceLaneResistances = {}
    for path = 1, Config.BasePathCount + Config.MaxAdditionalPaths do
        self.SoulFurnaceLaneResistances[path] = {
            Element = Information.Elements:GetRandomElement(nil, nil, nil, self.SoulFurnaceRandom),
            Archetype = Information.Archetypes:GetRandomArchetype(nil, nil, nil, self.SoulFurnaceRandom)
        }
    end
    self:SyncSoulFurnacePaths()
    self:ReplicateSoulFurnace()
    self:ScheduleAllAutoForges()
    -- Runs on restart, teardown, and Clear as well as ordinary match end.
    self.GameMaid:GiveTask(function()
        State.Stop(state)
    end)
end

function SoulFurnace.CreateSoulFurnaceShop(self, player)
    local owner = tostring(player.UserId)
    self.SoulFurnaceShops[player] = nil
    self.GameMaid[`SoulFurnaceShop{owner}`] = nil
    local shop = ForgeShop.new(self, player)
    self.SoulFurnaceShops[player] = shop
    self.GameMaid[`SoulFurnaceShop{owner}`] = shop
    self:SetupSoulFurnaceHotbar(player, shop)
end

function SoulFurnace.SetupSoulFurnaceHotbar(self, player, shop)
    local gamePlayer = self:GetGamePlayer(player)
    local hotbar = gamePlayer.HotbarClass
    local maxSlots = hotbar:GetMaxSlots()
    local slotDragging = hotbar.Replica.Data.SlotDraggingEnabled
    local disposed = false
    -- Match Expedition: keep the normal team slots until the run starts.
    local function expandForgeHotbar()
        if disposed or not self:IsActive() or not hotbar.Replica or hotbar.Replica.Destroyed then
            return
        end
        -- Extra capacity is for forged items, never additional inventory units.
        hotbar:SetUnitManagement(false)
        -- Slots must stay draggable without unit management so they can reach the trash
        -- button.
        hotbar.Replica:Set({ "SlotDraggingEnabled" }, true)
        hotbar:SetMaxSlots(maxSlots + Config.ForgeHotbarSlots)
    end
    shop.Maid:GiveTask(self.GameStarted:Connect(expandForgeHotbar))
    expandForgeHotbar() -- Covers players joining an already-active run.
    -- Forged equipment copies an inventory unit into its slot Data; place from that copy
    -- like ExpeditionHotbar does, instead of the saved unit.
    local getSavedAssetData = hotbar.GetAssetDataFromSlotIndex
    hotbar.GetAssetDataFromSlotIndex = function(hotbarSelf, slotIndex)
        local slotData = hotbarSelf:GetSlotData(slotIndex)
        if slotData and slotData.Data then
            return slotData.Data
        end
        return getSavedAssetData(hotbarSelf, slotIndex)
    end
    shop.Maid:GiveTask(function()
        disposed = true -- Also invalidates start callbacks already queued by Signal.
        hotbar.GetAssetDataFromSlotIndex = nil
        if hotbar.Replica and not hotbar.Replica.Destroyed then
            hotbar:SetMaxSlots(maxSlots)
            hotbar.Replica:Set({ "SlotDraggingEnabled" }, slotDragging)
        end
    end)
    for _, signal in { gamePlayer.HotbarClass.ItemAdded, gamePlayer.HotbarClass.ItemRemoved } do
        shop.Maid:GiveTask(signal:Connect(function()
            self:ReplicateSoulFurnace()
        end))
    end
end

function SoulFurnace.StartGameLoop(self)
    local paths = self.MapClass:GetRawPaths()
    for path = 1, Config.BasePathCount do
        assert(paths[path] and #paths[path] >= 2, `Soul Furnace needs numbered waypoints for path {path}`)
    end
    assert(self.Waves and self.Waves[1] and #self.Waves[1] > 0, "Soul Furnace needs infinite wave groups")
    assert(self.Scaling.WaveJump and self.Scaling.WaveScaling, "Soul Furnace needs infinite scaling data")
    assert(self:GetEnemyInfoFromType("Boss"), "Soul Furnace needs a Boss enemy definition")
    assert(self:GetEnemyInfoFromType("Miniboss"), "Soul Furnace needs a Miniboss enemy definition")
    return GameClass.StartGameLoop(self)
end

function SoulFurnace.IsRecipeImplemented(self, recipeId)
    local state = self.SoulFurnaceState
    return state ~= nil and state.Config.Recipes[recipeId] ~= nil
end

-- Static forge catalog for the client UI; replicated once per attempt.
function SoulFurnace.ReplicateSoulFurnaceCatalog(self)
    local recipes = {}
    for recipeId, recipe in self.SoulFurnaceState.Config.Recipes do
        local boostStat = BOOST_STATS[recipeId]
        recipes[recipeId] = {
            Name = recipe.Name,
            Category = recipe.Category,
            Trait = recipe.Trait,
            Cost = recipe.Cost,
            Duration = recipe.Duration,
            RequiredHeat = recipe.RequiredHeat,
            Available = self:IsRecipeImplemented(recipeId),
            BoostStat = boostStat,
            BoostAmount = if boostStat
                then (if boostStat == "SPA" then -Config.BoostAmount else Config.BoostAmount)
                else nil
        }
    end
    local breakthroughs = {}
    for key, level in Config.Breakthroughs do
        breakthroughs[tostring(level)] = BREAKTHROUGH_TEXT[key] or key
    end
    self.Replica:Set({ "SoulFurnaceCatalog" }, {
        Recipes = recipes,
        Breakthroughs = breakthroughs,
        BoostAmount = Config.BoostAmount,
        BoostCap = Config.BoostCap,
        MaxAdditionalPaths = Config.MaxAdditionalPaths,
        ForgeQueueSize = Config.ForgeQueueSize,
        MaxAutoForgePriority = Config.MaxAutoForgePriority,
        MaxAutoForgeDuplicates = Config.MaxAutoForgeDuplicates,
        HealthGrowthPerHeat = Config.HealthGrowthPerHeat,
        CandyGrowthPerHeat = Config.CandyGrowthPerHeat
    })
end

-- Every soul credit goes through here so breakthroughs are announced once.
function SoulFurnace.AddSoulFurnaceSouls(self, amount, heatOnly)
    local state = self.SoulFurnaceState
    if not state then
        return false
    end
    local accepted, levels
    if heatOnly then
        accepted, levels = State.AddHeatSouls(state, amount)
    else
        accepted, levels = State.AddSouls(state, amount)
    end
    if not accepted then
        return false
    end
    -- One credit can cross several bars; banners overlap, so show only the highest
    -- breakthrough.
    for index = #levels, 1, -1 do
        if self:AnnounceSoulFurnaceBreakthrough(levels[index]) then
            break
        end
    end
    self:ScheduleAllAutoForges()
    return true
end

function SoulFurnace.AnnounceSoulFurnaceBreakthrough(self, level)
    for key, breakthroughLevel in Config.Breakthroughs do
        if breakthroughLevel ~= level then
            continue
        end
        self.SoulFurnaceBreakthroughEndsAt = self:GetTime() + BREAKTHROUGH_DURATION
        self:SendGameWarning({
            Label = "BREAKTHROUGH!",
            Text = BREAKTHROUGH_TEXT[key] or key,
            SubText = `{level} Heat Bars filled`,
            Color = Color3.fromRGB(230, 120, 30),
            Duration = BREAKTHROUGH_DURATION
        })
        return true
    end
    return false
end

function SoulFurnace.ReplicateSoulFurnace(self)
    local state = self.SoulFurnaceState
    if not state or not self.Replica then
        return
    end
    local snapshot = State.GetSnapshot(state)
    snapshot.BreakthroughEndsAt = self.SoulFurnaceBreakthroughEndsAt
    snapshot.FinalBossActive = self.SoulFurnaceFinalBoss ~= nil
    snapshot.Breakthroughs = table.clone(Config.Breakthroughs)
    snapshot.LaneResistances = {}
    for path, resistance in self.SoulFurnaceLaneResistances do
        snapshot.LaneResistances[tostring(path)] = {
            Element = if state.HeatLevel >= Config.Breakthroughs.ElementalResistances then resistance.Element else nil,
            Archetype = if state.HeatLevel >= Config.Breakthroughs.ArchetypalResistances
                then resistance.Archetype
                else nil
        }
    end
    self.Replica:Set({ "SoulFurnace" }, snapshot)
    for player, gamePlayer in self.GamePlayers do
        local owner = tostring(player.UserId)
        local wallet = state.Wallets[owner]
        if wallet then
            local active = State.GetActiveForge(state, owner)
            local forge = active and table.clone(active)
            local queue = {}
            for _, job in state.Queues[owner] do
                if job ~= active then
                    table.insert(queue, { Id = job.Id, RecipeId = job.RecipeId })
                end
            end
            if forge then
                -- The client's GameTime is floored, so it can't count down exactly; send
                -- whole seconds left instead.
                forge.SecondsLeft = math.max(math.ceil(forge.ReadyAt - self.TimeManager.Time), 1)
                forge.StartedAt -= self.SoulFurnaceClockOffset or 0
                forge.ReadyAt -= self.SoulFurnaceClockOffset or 0
            end
            local shop = self.SoulFurnaceShops[player]
            if shop and (not shop.Replica or shop.Replica.Destroyed) then
                shop = nil
            end
            if shop then
                shop:Refresh()
            end
            gamePlayer.Replica:Set({ "SoulFurnace" }, {
                Souls = wallet.Souls,
                EarnedSouls = wallet.EarnedSouls,
                EarnedCandy = State.GetCandyReward(state, owner),
                PendingCandy = math.max(
                    0,
                    State.GetCandyReward(state, owner) - (self.SoulFurnaceCandyPaid[owner] or 0)
                ),
                Boosts = table.clone(wallet.Boosts),
                Forge = forge,
                ForgeQueue = queue,
                AutoForgePriorities = table.clone(wallet.AutoForgePriorities),
                AutoForgeCursor = wallet.AutoForgeCursor,
                LastForgeResult = self.SoulFurnaceForgeResults[owner],
                ShopDataKey = shop and shop:GetDataKey(),
                ShopReplicaId = shop and shop.Replica.Id
            })
        end
    end
end

function SoulFurnace.TrackGameTime(self)
    self.SoulFurnaceClockOffset = self.LocalGameStartTime - (self.Replica.Data.GameTime or 0)
    self:ReplicateSoulFurnace()
    return GameClass.TrackGameTime(self)
end

function SoulFurnace.GetWaveEnemies(self, waveIndex)
    local state = self.SoulFurnaceState
    local extraPaths = state and state.AdditionalPaths or 0
    local minibosses = state ~= nil and state.HeatLevel >= Config.Breakthroughs.Minibosses
    local settings = self.SoulFurnaceWaveSettings and self.SoulFurnaceWaveSettings[waveIndex]
    local pathCount = if settings then settings.PathCount else Config.BasePathCount + extraPaths
    local batches = Waves.Build(
        Infinite.GetWaveEnemies(self, waveIndex),
        waveIndex,
        pathCount,
        if settings then settings.Minibosses else minibosses,
        if Config.PathSpawnScaling then Config.PathSpawnPercent[pathCount] else 100
    )
    if waveIndex >= 1 and waveIndex <= Config.EarlyWaveCount then
        -- Waves.Build returns independent, flat batches; shared wave data stays intact.
        for _, batch in batches do
            batch.Iteration = (batch.Iteration or self.Settings.EnemyIterationDelay)
                * Config.EarlyWaveSpawnDelayMultiplier
            if batch.Delay then
                batch.Delay *= Config.EarlyWaveSpawnDelayMultiplier
            end
        end
    end
    return batches
end

function SoulFurnace.Intermission(self, duration)
    local wave = self:GetWave()
    if duration == nil and wave >= 1 and wave <= Config.EarlyWaveCount then
        duration = math.min(self.Settings.IntermissionTime, Config.EarlyWaveIntermissionTime)
    end
    return GameClass.Intermission(self, duration)
end

function SoulFurnace.GetModifiers(self): { [string]: any }
    local mapModifiers = self.MapData and self.MapData.Modifiers
    local parameters = self:GetParameters()
    local modifiers: { [string]: any } = table.clone(mapModifiers or {})

    for modifier, value in parameters.GameModifiers or {} do
        modifiers[modifier] = value
    end

    local wave = self:GetWave() or 0
    modifiers.Speedy = if wave >= 1 and wave <= Config.SpeedyWaveCount then Config.SpeedyPercent else nil

    return modifiers
end

function SoulFurnace.ChangeWave(self, waveIndex, skipWave)
    local speedy = if waveIndex >= 1 and waveIndex <= Config.SpeedyWaveCount then Config.SpeedyPercent else nil

    if self.GameModifiers:Get("Speedy") ~= speedy then
        self.GameModifiers:RemoveModifier("Speedy")

        if speedy then
            self.GameModifiers:AddModifier("Speedy", speedy)
        end
    end

    local state = self.SoulFurnaceState
    self.SoulFurnaceWaveSettings[waveIndex] = {
        PathCount = Config.BasePathCount + (state and state.AdditionalPaths or 0),
        Minibosses = state ~= nil and state.HeatLevel >= Config.Breakthroughs.Minibosses
    }

    return GameClass.ChangeWave(self, waveIndex, skipWave)
end

function SoulFurnace.GetEnemySpawnPath(self, batch)
    local pathCount = Config.BasePathCount + (self.SoulFurnaceState and self.SoulFurnaceState.AdditionalPaths or 0)
    -- A close completed after this wave was composed. Reroute unspawned enemies; enemies
    -- already walking the closed lane finish normally.
    return ((batch.Path or 1) - 1) % pathCount + 1
end

function SoulFurnace.ModifyEnemySpawnInfo(self, info)
    local result = table.clone(info)
    -- Halloween battlepass EXP drops, as Villain Invasion does. Infinite only guarantees
    -- Boss, so Elite is added back.
    result.BattlepassEXP = "HalloweenBattlepassEXP"
    result.BattlepassExpDropRate = 0.05
    result.BattlepassEXPAmount = 10
    result.BattlepassGuaranteedTypes = { "Elite", "Boss" }
    local state = self.SoulFurnaceState
    if state and result.Health then
        result.Health = math.min(Config.MaxSafeInteger, result.Health * State.GetHealthMultiplier(state))
    end
    return result
end

function SoulFurnace.ApplySoulFurnaceResistances(self, enemy)
    local state = self.SoulFurnaceState
    if not state or enemy:IsClone() then
        return
    end
    local path = enemy.SpawnInfo and enemy.SpawnInfo.PathIndex
    local resistance = self.SoulFurnaceLaneResistances[path]
    if not resistance then
        return
    end
    if state.HeatLevel >= Config.Breakthroughs.ElementalResistances then
        enemy:AddResistance(resistance.Element, Config.ElementalResistance)
    end
    if state.HeatLevel >= Config.Breakthroughs.ArchetypalResistances then
        enemy:AddResistance(resistance.Archetype, Config.ArchetypalResistance)
    end
end

function SoulFurnace.ConnectEnemyDeath(self, enemy)
    GameClass.ConnectEnemyDeath(self, enemy)
    if enemy:IsClone() then
        return
    end
    local state = self.SoulFurnaceState
    local enemyClass = State.GetEnemyClass(enemy:GetType())
    local enemyId = enemy:GetId()
    local rewarded = false
    enemy.Maid:GiveTask(enemy.Died:Connect(function(damageInfo)
        if rewarded or self.SoulFurnaceState ~= state or not state or not state.Active or not self:IsActive() then
            return
        end
        if enemy:HasTag("NonWave") then
            return
        end
        rewarded = true
        local player = damageInfo and damageInfo.Owner
        local gamePlayer = player and self:GetGamePlayer(player)
        local owner = if gamePlayer then tostring(player.UserId) else nil
        local amount = Config.SoulDrops[enemyClass]
        -- Roll against the heat before this kill, then credit every wallet and shared
        -- heat once.
        local candy =
            State.RollCandy(state, enemyClass, self.SoulFurnaceRandom:NextNumber(), self.SoulFurnaceRandom:NextNumber())
        -- A Monster Mash kill heats the furnace but pays no wallet, or the forge would
        -- fund itself.
        local summonInfo = damageInfo and damageInfo.SummonInfo
        local heatOnly = summonInfo ~= nil and summonInfo.SoulFurnaceMonsterMash == true
        local accepted = self:AddSoulFurnaceSouls(amount, heatOnly)
        -- Only players still in the match share; a departed player's wallet stays but is
        -- already paid out.
        local recipients = {}
        for matchPlayer in self.GamePlayers do
            table.insert(recipients, tostring(matchPlayer.UserId))
        end
        State.AddCandy(state, owner, candy, recipients)
        local finalBossDefeated = enemy.SpawnInfo
            and enemy.SpawnInfo.SoulFurnaceFinalBoss
            and State.DefeatFinalBoss(state)
        self:ReplicateSoulFurnace()
        if finalBossDefeated then
            -- Commit the candy multiplier/bonus before the standard victory flow settles
            -- rewards.
            self:End(true)
            return
        end
        if not accepted or heatOnly then
            return
        end

        -- Presentation payload only; rewards have already been granted on the server. No
        -- client pickup request can grant souls. The visual client is a later pass.
        local origin = enemy:GetCFrame().Position
        local character = player and player.Character
        local root = character and character:FindFirstChild("HumanoidRootPart")
        local closeEnough = gamePlayer and root and (root.Position - origin).Magnitude <= Config.SoulCollectionRadius
        self.SoulFurnaceDropId += 1
        self.Replica:Set({ "SoulFurnaceDrop" }, {
            Id = self.SoulFurnaceDropId,
            EnemyId = enemyId,
            Origin = origin,
            Amount = amount,
            TargetUserId = if closeEnough then player.UserId else nil,
            Target = if closeEnough then "Player" else "Furnace"
        })
    end))
end

function SoulFurnace.SetSoulFurnacePathVisible(self, pathIndex, visible)
    local map = self.MapClass:GetMap()
    local pathModels = map and map:FindFirstChild("PathModel")
    local lane = pathModels and pathModels:FindFirstChild(tostring(pathIndex))
    if not lane then
        return
    end
    -- Always apply mesh transparency. The lane attribute can be baked into the map asset
    -- from a prior playtest and get out of sync with part Transparency.
    for _, part in lane:GetDescendants() do
        if not part:IsA("BasePart") then
            continue
        end
        if part:GetAttribute("ShownTransparency") == nil then
            part:SetAttribute("ShownTransparency", part.Transparency)
        end
        part.Transparency = if visible then part:GetAttribute("ShownTransparency") else 1
        -- Preserve query/collision checks so towers cannot block a future lane.
    end
    lane:SetAttribute("SoulFurnacePathVisible", visible)
end

function SoulFurnace.SyncSoulFurnacePaths(self, removedEntity)
    local state = self.SoulFurnaceState
    local pathCount = Config.BasePathCount + (state and state.AdditionalPaths or 0)
    local occupied = {}
    for _, entities in { self.Enemies or {}, self.Summons or {} } do
        for _, entity in entities do
            if entity == removedEntity or not entity.Alive then
                continue
            end
            local pathNumber = tonumber(entity:GetPathIndex())
            if pathNumber then
                occupied[math.abs(pathNumber)] = true
            end
        end
    end
    -- GetPath/GetPaths exclude disabled paths, including for enemy movement. Keep closing
    -- lanes available (and visible) until their existing enemies/summons leave.
    for path in self.MapClass:GetRawPaths() do
        local pathNumber = tonumber(path)
        local acceptingSpawns = pathNumber ~= nil and pathNumber >= 1 and pathNumber <= pathCount
        local enabled = acceptingSpawns or (pathNumber ~= nil and occupied[pathNumber] == true)
        self:SetSoulFurnacePathVisible(path, enabled)
        local disabled = self.MapClass:IsPathDisabled(path)
        if enabled and disabled then
            self.MapClass:EnablePath(path)
        elseif not enabled and not disabled then
            self.MapClass:DisablePath(path)
        end
        if acceptingSpawns and self.MapClass:IsPathSummonDisabled(path) then
            self.MapClass:EnableSummonPath(path)
        elseif not acceptingSpawns and not self.MapClass:IsPathSummonDisabled(path) then
            self.MapClass:DisableSummonPath(path)
        end
    end
end

function SoulFurnace.GetProjectedForgeBoost(self, owner, stat)
    local state = self.SoulFurnaceState
    if not state then
        return 0
    end
    local projected = State.GetBoost(state, owner, stat)
    for _, job in state.Queues[owner] or {} do
        if BOOST_STATS[job.RecipeId] == stat then
            projected += Config.BoostAmount
        end
    end
    return projected
end

function SoulFurnace.CanForgeRecipe(self, player, recipeId)
    local state = self.SoulFurnaceState
    if recipeId == "OpenPath" then
        local path = self.MapClass:GetRawPaths()[Config.BasePathCount + state.AdditionalPaths + 1]
        return path ~= nil and #path >= 2
    elseif recipeId == "ClosePath" then
        return true
    elseif BOOST_STATS[recipeId] then
        local stat = BOOST_STATS[recipeId]
        local projected = self:GetProjectedForgeBoost(tostring(player.UserId), stat)
        return projected < Config.BoostCap, "BoostCapped"
    end
    return ForgeEffects.CanApply(self, player, recipeId)
end

function SoulFurnace.GetSoulFurnaceForgeAvailability(self, player, recipeId)
    local state = self.SoulFurnaceState
    if not state or not self:IsActive() or self.Ending then
        return false, "MatchInactive"
    end
    if not self:GetGamePlayer(player) then
        return false, "NotParticipant"
    end
    local allowed, reason = State.CanQueueForge(state, tostring(player.UserId), recipeId)
    if not allowed then
        return false, reason
    end
    local applicable, effectReason = self:CanForgeRecipe(player, recipeId)
    return applicable, if applicable then nil else (effectReason or "Unavailable")
end

function SoulFurnace.ReplicateSummon(self, summon)
    local unitData = summon.SpawnInfo and summon.SpawnInfo.SoulFurnaceUnitData
    if unitData then
        summon.Replica:Set({ "SoulFurnaceUnitData" }, unitData)
    end
    return GameClass.ReplicateSummon(self, summon)
end

function SoulFurnace.FindForgeBoostBuff(self, unit, stackId)
    for _, buff in unit.ReceivedBuffs do
        if buff.GetStackId and buff:GetStackId() == stackId then
            return buff
        end
    end
    return nil
end

function SoulFurnace.ApplyForgeBoostToUnit(self, unit, stat, total)
    if total <= 0 then
        return true
    end
    local stackId = `SoulFurnace{stat}`
    local value = if stat == "SPA" then -total else total
    local existing = self:FindForgeBoostBuff(unit, stackId)
    if existing then
        if existing:GetValue() ~= value then
            existing:SetValue(value)
        end
        return true
    end
    local buff = unit:ApplyBuff(unit, {
        Stat = stat,
        Type = "Multiply",
        Value = value,
        -- No expiry; UnitClass removes the buff when this placed unit is destroyed.
        StackId = stackId,
        SourceText = "Soul Furnace"
    })
    return buff ~= nil
end

function SoulFurnace.ApplySoulFurnaceBoostsToUnit(self, unit)
    local state = self.SoulFurnaceState
    local owner = unit and unit.GetOwner and unit:GetOwner()
    if not state or not state.Active or not owner then
        return
    end
    local wallet = state.Wallets[tostring(owner.UserId)]
    local boosts = wallet and wallet.Boosts
    if not boosts then
        return
    end
    local success, message = pcall(function()
        for stat, total in boosts do
            self:ApplyForgeBoostToUnit(unit, stat, total)
        end
    end)
    if not success then
        warn(`Soul Furnace boost apply failed: {message}`)
    end
end

function SoulFurnace.RefreshForgeBoosts(self, gamePlayer, stat)
    local state = self.SoulFurnaceState
    if not state or not gamePlayer then
        return false
    end
    local total = State.GetBoost(state, tostring(gamePlayer.Player.UserId), stat)
    local success, message = pcall(function()
        for _, unit in gamePlayer:GetUnits() do
            self:ApplyForgeBoostToUnit(unit, stat, total)
        end
    end)
    if not success then
        warn(`Soul Furnace boost failed: {message}`)
        return false
    end
    return true
end

function SoulFurnace.ApplyForgeBoost(self, player, recipeId)
    local state = self.SoulFurnaceState
    local gamePlayer = self:GetGamePlayer(player)
    local stat = BOOST_STATS[recipeId]
    if not state or not gamePlayer or not stat then
        return false
    end
    local owner = tostring(player.UserId)
    local previous = State.GetBoost(state, owner, stat)
    local added = State.AddBoost(state, owner, stat, Config.BoostAmount, Config.BoostCap)
    if not added then
        return false
    end
    if self:RefreshForgeBoosts(gamePlayer, stat) then
        return true
    end
    state.Wallets[owner].Boosts[stat] = previous
    return false
end

function SoulFurnace.CompleteSoulFurnaceForge(self, player, state, job)
    if self.SoulFurnaceState ~= state or not self:IsActive() or not self:GetGamePlayer(player) then
        return
    end
    local currentJob = State.GetActiveForge(state, job.Owner)
    if not currentJob or currentJob.Id ~= job.Id then
        return
    end
    -- Boost finish checks use applied totals only. Queue projection still includes this
    -- job and would look capped before AddBoost runs.
    local applicable, reason
    local boostStat = BOOST_STATS[currentJob.RecipeId]
    if boostStat then
        applicable = State.GetBoost(state, job.Owner, boostStat) < Config.BoostCap
        reason = if applicable then nil else "BoostCapped"
    else
        applicable, reason = self:CanForgeRecipe(player, currentJob.RecipeId)
    end
    if not applicable then
        State.CancelForge(state, job.Owner, job.Id)
        self.SoulFurnaceForgeResults[job.Owner] =
            { Id = job.Id, RecipeId = job.RecipeId, Success = false, Reason = reason or "Unavailable", Refunded = true }
        self:ReplicateSoulFurnace()
        self:ScheduleAutoForge(player)
        return
    end
    local readyJob, finishReason = State.TakeFinishedForge(state, job.Owner, job.Id, self.TimeManager.Time)
    if not readyJob then
        if finishReason == "PathLimit" then
            self.SoulFurnaceForgeResults[job.Owner] =
                { Id = job.Id, RecipeId = job.RecipeId, Success = false, Reason = finishReason, Refunded = true }
        end
        self:ReplicateSoulFurnace()
        self:ScheduleAutoForge(player)
        return
    end
    local success, detail = true, nil
    if readyJob.RecipeId == "OpenPath" or readyJob.RecipeId == "ClosePath" then
        self:SyncSoulFurnacePaths()
    else
        local ok, applied, result = pcall(function()
            if BOOST_STATS[readyJob.RecipeId] then
                return self:ApplyForgeBoost(player, readyJob.RecipeId)
            end
            return ForgeEffects.Apply(self, player, readyJob.RecipeId)
        end)
        success = ok and applied == true
        detail = if ok then result else "EffectFailed"
        if not ok then
            warn(`Soul Furnace forge failed: {applied}`)
        end
        if not success then
            state.Wallets[readyJob.Owner].Souls += readyJob.Cost
        end
    end
    self.SoulFurnaceForgeResults[job.Owner] = {
        Id = job.Id,
        RecipeId = job.RecipeId,
        Success = success,
        Result = if success then detail else nil,
        Reason = if success then nil else (detail or "EffectFailed"),
        Refunded = not success
    }
    self:ReplicateSoulFurnace()
    local gamePlayer = self:GetGamePlayer(player)
    if gamePlayer then
        self:ScheduleAutoForge(gamePlayer.Player)
    end
end

local AUTO_FORGE_PERMANENT_REASONS = {
    BoostCapped = true,
    FinalBossDefeated = true
}

function SoulFurnace.IsRecipeAutoForgeable(self, recipeId)
    local state = self.SoulFurnaceState
    local recipe = state and state.Config.Recipes[recipeId]
    return recipe ~= nil and recipe.Repeatable ~= false
end

function SoulFurnace.CountAutoForgePriorityUses(self, wallet, priority, exceptRecipeId)
    local count = 0
    for recipeId, assigned in wallet.AutoForgePriorities do
        if assigned == priority and recipeId ~= exceptRecipeId then
            count += 1
        end
    end
    return count
end

function SoulFurnace.GetAutoForgeOrderedRecipes(self, wallet)
    local state = self.SoulFurnaceState
    local orderIndex = {}
    for index, recipeId in state.Config.RecipeOrder do
        orderIndex[recipeId] = index
    end
    local enrolled = {}
    for recipeId, priority in wallet.AutoForgePriorities do
        if typeof(priority) == "number" and self:IsRecipeAutoForgeable(recipeId) then
            table.insert(enrolled, { RecipeId = recipeId, Priority = priority })
        end
    end
    table.sort(enrolled, function(a, b)
        if a.Priority ~= b.Priority then
            return a.Priority < b.Priority
        end
        return (orderIndex[a.RecipeId] or math.huge) < (orderIndex[b.RecipeId] or math.huge)
    end)
    return enrolled
end

-- Souls that must stay banked for earlier enrolled recipes that cannot be bought right
-- now.
function SoulFurnace.GetAutoForgeReservedSouls(self, player, enrolled, beforeIndex)
    local state = self.SoulFurnaceState
    local reserved = 0
    for index = 1, beforeIndex - 1 do
        local recipeId = enrolled[index].RecipeId
        local allowed = self:GetSoulFurnaceForgeAvailability(player, recipeId)
        if not allowed then
            local recipe = state.Config.Recipes[recipeId]
            reserved += if recipe then recipe.Cost else 0
        end
    end
    return reserved
end

function SoulFurnace.AdvanceAutoForgeCursor(self, wallet, currentRecipeId)
    local enrolled = self:GetAutoForgeOrderedRecipes(wallet)
    if #enrolled == 0 then
        wallet.AutoForgeCursor = nil
        return
    end
    local currentIndex = 0
    for index, entry in enrolled do
        if entry.RecipeId == currentRecipeId then
            currentIndex = index
            break
        end
    end
    local nextEntry = enrolled[(currentIndex % #enrolled) + 1]
    wallet.AutoForgeCursor = nextEntry and nextEntry.RecipeId or enrolled[1].RecipeId
end

function SoulFurnace.ClearAutoForgePriority(self, wallet, recipeId)
    wallet.AutoForgePriorities[recipeId] = nil
    if wallet.AutoForgeCursor == recipeId then
        self:AdvanceAutoForgeCursor(wallet, recipeId)
    end
end

function SoulFurnace.EnqueueSoulFurnaceForge(self, player, recipeId, showWarning)
    local state = self.SoulFurnaceState
    if not state or not state.Active then
        return false, "MatchInactive"
    end
    if not self:GetGamePlayer(player) then
        return false, "NotParticipant"
    end
    local owner = tostring(player.UserId)
    local allowed, unavailableReason = self:GetSoulFurnaceForgeAvailability(player, recipeId)
    if not allowed then
        if showWarning then
            local message = FORGE_FAIL_MESSAGES[unavailableReason]
            local gamePlayer = self:GetGamePlayer(player)
            if message and gamePlayer and gamePlayer.PlayerClass then
                gamePlayer.PlayerClass:SendWarning(message)
            end
        end
        return false, unavailableReason
    end
    local job, reason = State.QueueForge(state, owner, recipeId)
    if not job then
        return false, reason
    end
    self:ReplicateSoulFurnace()
    local key = `SoulFurnaceForge{owner}`
    local worker = self.GameMaid[key]
    if not worker or coroutine.status(worker) == "dead" then
        self.GameMaid[key] = task.spawn(self.RunSoulFurnaceForge, self, player, state)
    end
    return true
end

function SoulFurnace.ScheduleAutoForge(self, player)
    local owner = tostring(player.UserId)
    if self.SoulFurnaceAutoForgeScheduled[owner] then
        return
    end
    self.SoulFurnaceAutoForgeScheduled[owner] = true
    task.defer(function()
        self.SoulFurnaceAutoForgeScheduled[owner] = nil
        if not self.SoulFurnaceState or not self.SoulFurnaceState.Active then
            return
        end
        if not self:GetGamePlayer(player) then
            return
        end
        self:TryAutoForge(player)
    end)
end

function SoulFurnace.ScheduleAllAutoForges(self)
    for player in pairs(self.GamePlayers) do
        self:ScheduleAutoForge(player)
    end
end

function SoulFurnace.TryAutoForge(self, player)
    local state = self.SoulFurnaceState
    local owner = tostring(player.UserId)
    if not state or not state.Active or self.SoulFurnaceAutoForging[owner] then
        return
    end
    local wallet = state.Wallets[owner]
    if not wallet or not next(wallet.AutoForgePriorities) then
        return
    end
    self.SoulFurnaceAutoForging[owner] = true

    local bought = false
    local prioritiesChanged = false
    while not bought do
        local enrolled = self:GetAutoForgeOrderedRecipes(wallet)
        if #enrolled == 0 then
            if wallet.AutoForgeCursor ~= nil then
                wallet.AutoForgeCursor = nil
                prioritiesChanged = true
            end
            break
        end

        -- Drop permanently finished recipes before the surplus walk.
        local purged = false
        for _, entry in enrolled do
            local allowed, reason = self:GetSoulFurnaceForgeAvailability(player, entry.RecipeId)
            if not allowed and AUTO_FORGE_PERMANENT_REASONS[reason] then
                self:ClearAutoForgePriority(wallet, entry.RecipeId)
                purged = true
                prioritiesChanged = true
            end
        end
        if purged then
            continue
        end

        local startIndex = 1
        local currentRecipeId = wallet.AutoForgeCursor
        local currentFound = false
        for index, entry in enrolled do
            if entry.RecipeId == currentRecipeId then
                startIndex = index
                currentFound = true
                break
            end
        end
        if not currentFound then
            wallet.AutoForgeCursor = enrolled[1].RecipeId
            prioritiesChanged = true
        end

        -- Round-robin from the cursor. Skip only temporary locks (heat, etc.) so surplus
        -- can reach later priorities. If the next recipe is short on souls (raw or after
        -- reserve), wait on it — do not fall back to an earlier cheaper item like #2.
        for offset = 0, #enrolled - 1 do
            local index = (startIndex - 1 + offset) % #enrolled + 1
            local recipeId = enrolled[index].RecipeId
            local allowed, reason = self:GetSoulFurnaceForgeAvailability(player, recipeId)
            if not allowed then
                if reason == "InsufficientSouls" then
                    break
                end
                continue
            end

            local recipe = state.Config.Recipes[recipeId]
            local cost = if recipe then recipe.Cost else 0
            local reserved = self:GetAutoForgeReservedSouls(player, enrolled, index)
            if wallet.Souls < reserved + cost then
                break
            end

            local success = self:EnqueueSoulFurnaceForge(player, recipeId, false)
            if success then
                self:AdvanceAutoForgeCursor(wallet, recipeId)
                bought = true
                prioritiesChanged = true
                self:ScheduleAutoForge(player)
            end
            break
        end

        -- Full cycle with nothing to buy (or enqueue failed / waiting on reserve).
        break
    end

    if prioritiesChanged then
        self:ReplicateSoulFurnace()
    end
    self.SoulFurnaceAutoForging[owner] = nil
end

function SoulFurnace.Request_SetSoulFurnaceAutoForgePriority(self, player, recipeId, priority)
    if typeof(recipeId) ~= "string" or #recipeId > 64 then
        return false, "InvalidRecipe"
    end
    local state = self.SoulFurnaceState
    local gamePlayer = self:GetGamePlayer(player)
    if not state or not state.Active or not gamePlayer then
        return false, "MatchInactive"
    end
    if not self:IsRecipeAutoForgeable(recipeId) then
        return false, "NotRepeatable"
    end
    local wallet = state.Wallets[tostring(player.UserId)]
    if not wallet then
        return false, "NotParticipant"
    end

    local maxPriority = Config.MaxAutoForgePriority
    local maxDuplicates = Config.MaxAutoForgeDuplicates
    local currentPriority = wallet.AutoForgePriorities[recipeId] or 0
    local targetPriority = if typeof(priority) == "number" then priority else currentPriority + 1
    if typeof(targetPriority) ~= "number" or targetPriority ~= targetPriority or targetPriority % 1 ~= 0 then
        return false, "InvalidPriority"
    end

    if typeof(priority) == "number" then
        if targetPriority < 1 or targetPriority > maxPriority then
            return false, "InvalidPriority"
        end
        if self:CountAutoForgePriorityUses(wallet, targetPriority, recipeId) >= maxDuplicates then
            return false, "PriorityTaken"
        end
    else
        while
            targetPriority <= maxPriority
            and self:CountAutoForgePriorityUses(wallet, targetPriority, recipeId) >= maxDuplicates
        do
            targetPriority += 1
        end
    end

    if targetPriority > maxPriority then
        self:ClearAutoForgePriority(wallet, recipeId)
    else
        wallet.AutoForgePriorities[recipeId] = targetPriority
        if wallet.AutoForgeCursor == nil then
            wallet.AutoForgeCursor = recipeId
        end
    end
    self:ReplicateSoulFurnace()
    self:ScheduleAutoForge(player)
    return true
end

function SoulFurnace.Request_DisableSoulFurnaceAutoForgePriority(self, player, recipeId)
    if typeof(recipeId) ~= "string" or #recipeId > 64 then
        return false, "InvalidRecipe"
    end
    local state = self.SoulFurnaceState
    if not state or not self:GetGamePlayer(player) then
        return false, "MatchInactive"
    end
    local wallet = state.Wallets[tostring(player.UserId)]
    if not wallet then
        return false, "NotParticipant"
    end
    self:ClearAutoForgePriority(wallet, recipeId)
    self:ReplicateSoulFurnace()
    self:ScheduleAutoForge(player)
    return true
end

function SoulFurnace.Request_SoulFurnaceForge(self, player, recipeId)
    if typeof(recipeId) ~= "string" or #recipeId > 64 then
        return false, "InvalidRecipe"
    end
    if not self:IsActive() or self.Ending then
        return false, "MatchInactive"
    end
    if not self:GetGamePlayer(player) then
        return false, "NotParticipant"
    end
    local state = self.SoulFurnaceState
    if not state or not state.Active then
        return false, "MatchInactive"
    end
    local owner = tostring(player.UserId)
    local now = os.clock()
    local lastRequest = self.SoulFurnaceRequestTimes[owner]
    if lastRequest and now - lastRequest < 0.25 then
        return false, "RateLimited"
    end
    self.SoulFurnaceRequestTimes[owner] = now
    return self:EnqueueSoulFurnaceForge(player, recipeId, true)
end

-- Works through one player's forge queue in order, then exits.
function SoulFurnace.RunSoulFurnaceForge(self, player, state)
    local owner = tostring(player.UserId)
    local queue = state.Queues[owner]
    local gamePlayer = self:GetGamePlayer(player)
    while self.SoulFurnaceState == state do
        local job = State.StartNextForge(state, owner, self.TimeManager.Time)
        if not job then
            return
        end
        self:ReplicateSoulFurnace()
        -- Use the same authoritative game clock as ReadyAt. Pauses and speed changes
        -- cannot complete a forge early; callbacks cannot cross attempts.
        while
            self.SoulFurnaceState == state
            and state.Active
            and queue[1]
            and queue[1].Id == job.Id
            and self.TimeManager.Time < job.ReadyAt
        do
            task.wait()
            -- Tick the replicated countdown as each whole second passes.
            local seconds = math.ceil(job.ReadyAt - self.TimeManager.Time)
            local wallet = gamePlayer.Replica and gamePlayer.Replica.Data.SoulFurnace
            local forge = wallet and wallet.Forge
            if seconds > 0 and forge and forge.Id == job.Id and forge.SecondsLeft ~= seconds then
                gamePlayer.Replica:Set({ "SoulFurnace", "Forge", "SecondsLeft" }, seconds)
            end
        end
        self:CompleteSoulFurnaceForge(player, state, job)
        -- Not consumed means the match or player is gone; stop rather than spin on it.
        if queue[1] and queue[1].Id == job.Id then
            return
        end
    end
end

-- Refunds a queued or forging item. A cancelled active job lets the worker move on next
-- frame.
function SoulFurnace.Request_CancelSoulFurnaceForge(self, player, jobId)
    local state = self.SoulFurnaceState
    if not state or typeof(jobId) ~= "number" or not self:GetGamePlayer(player) then
        return
    end
    if State.CancelForge(state, tostring(player.UserId), jobId) then
        self:ReplicateSoulFurnace()
        self:ScheduleAutoForge(player)
    end
end

-- Remove a unit or forged item from the hotbar, as Summer2026Event does. Placed units
-- stay on the map.
function SoulFurnace.Request_TrashUnit(self, player, slotIndex)
    local gamePlayer = self:GetGamePlayer(player)
    if not gamePlayer then
        return
    end

    local slotIndex = tostring(slotIndex)
    if not GeneralUtils:VerifyString(slotIndex) then
        return
    end

    local hotbar = gamePlayer.HotbarClass
    local slotData = hotbar:GetSlotData(slotIndex)
    local isRandomUnit = slotData ~= nil and slotData.Data ~= nil and slotData.Data.SoulFurnaceRandomUnit == true
    hotbar:ClearSlot(slotIndex)
    -- Only refund once the slot is really gone, so repeat requests on an empty slot pay
    -- nothing.
    if isRandomUnit and not hotbar:GetSlotData(slotIndex) and self.SoulFurnaceState then
        State.AddWalletSouls(self.SoulFurnaceState, tostring(player.UserId), Config.TrashUnitSouls)
    end
    -- ClearSlot fires UnitRemoved, not ItemRemoved; refresh so HotbarFull recipes unlock.
    self:ReplicateSoulFurnace()
    self:ScheduleAutoForge(player)
end

function SoulFurnace.SettleSoulFurnaceCandy(self, player)
    local state = self.SoulFurnaceState
    local gamePlayer = self:GetGamePlayer(player)
    if not state or not gamePlayer then
        return
    end
    local owner = tostring(player.UserId)
    local amount = State.GetCandyReward(state, owner) - (self.SoulFurnaceCandyPaid[owner] or 0)
    if amount <= 0 then
        return
    end
    if not Information:GetAsset(Config.CandyCurrency) then
        warn(`Soul Furnace reward asset is missing: {Config.CandyCurrency}`)
        return
    end
    -- Reserve before the existing reward API fires callbacks. Never grant twice if result
    -- collection and player removal happen in the same attempt.
    self.SoulFurnaceCandyPaid[owner] = (self.SoulFurnaceCandyPaid[owner] or 0) + amount
    gamePlayer:AddRewardDrop({ Asset = Config.CandyCurrency, Amount = amount }, self:GetRewardSource())
end

function SoulFurnace.GetDisplayedRewards(self, player, isVictory, endInfo)
    self:SettleSoulFurnaceCandy(player)
    return GameClass.GetDisplayedRewards(self, player, true, endInfo) -- changed to always show rewards
end

function SoulFurnace.End(self, isVictory, endInfo)
    if self.SoulFurnaceState then
        State.Stop(self.SoulFurnaceState)
        self:ReplicateSoulFurnace()
    end
    return GameClass.End(self, isVictory, endInfo)
end

return SoulFurnace
