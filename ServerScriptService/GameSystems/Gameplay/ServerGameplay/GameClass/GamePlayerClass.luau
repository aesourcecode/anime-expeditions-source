local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")
local SoundService = game:GetService("SoundService")

local AutoPlayUtils = require(ReplicatedStorage.Shared.Information.AutoPlayUtils)
local GameHotbarClass = require(ServerScriptService.GameSystems.Gameplay.ServerGameplay.GameClass.GameHotbarClass)
local Information = require(ReplicatedStorage.Shared.Information)
local Maid = require("@packages/Maid")
local Nodes = require(ReplicatedStorage.Nodes)
local PhantomClass = require(ServerScriptService.GameSystems.PhantomSystem.PhantomUnitClass)
local PlayerClasses = require(ServerStorage.Modules.PlayerClasses)
local ReplicaService = require("@game/ServerStorage/Modules/ReplicaServerBindings")
local ReplicaUtils = require(ReplicatedStorage.Shared.ReplicaUtils)
local SessionRewardTracker = require(ServerStorage.Modules.SessionRewardTracker)
local Signal = require("@packages/Signal")
local StarMissionTracking = require(ReplicatedStorage.Shared.StarMissionTracking)
local TableUtils = require(ReplicatedStorage.Shared.Utils.Table)
local TimeManager = require(ReplicatedStorage.Shared.TimeManager)
local Types = require(ReplicatedStorage.Shared.Types)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)
local UnitUtils = require(ReplicatedStorage.Shared.UnitUtils)
local Utils = require(ReplicatedStorage.Shared.Utils)

local replicaToken = ReplicaService.Token("GamePlayerData")
local activePlayers = {}
local PassiveDirectory = ServerScriptService.GameSystems.UnitSystem.UnitClass.Passives

local AUTO_ABILITY_RETRY_INTERVAL = 1

export type PlacementResult = "InvalidPosition" | "MaxPlacement" | "InsufficientYen" | "Unplaceable" | UnitClass.Class
export type AddUnitParams = {
    Init: boolean?,
    IgnorePlacementCount: boolean?,
    IgnorePlacementStats: boolean?,
    AutoUpgradeDisabled: boolean?,
    ConsumeHotbarItem: boolean?
}

export type Parameters = {
    StartingYen: number?,
    UnitManagement: boolean?,
    GameID: string?,
    GameClass: Types.GameClass,
    MapID: string?,
    TimeManager: TimeManager.Class?
}

local gamePlayerStats = {
    TotalYenSpent = 0,
    TotalYenGained = 0,
    TotalUpgrades = 0,

    TotalUniqueUnitsPlaced = 0,
    TotalMagicalPlaced = 0,
    TotalPhysicalPlaced = 0,
    TotalPsychicPlaced = 0,
    TotalEvolvedPlaced = 0,
    TotalFarmsPlaced = 0,

    TotalDarkPlaced = 0,
    TotalTerraPlaced = 0,
    TotalFlamePlaced = 0,
    TotalSecretPlaced = 0,
    TotalMythicPlaced = 0,
    TotalLegendaryPlaced = 0,

    TotalDebuffs = 0,
    TotalTeamEquipment = 0
}
export type GamePlayerStats = typeof(gamePlayerStats)

local GamePlayerClass = {}
GamePlayerClass.__index = GamePlayerClass

export type Class = typeof(setmetatable(
    {} :: {
        Replica: ReplicaService.Replica,
        TimeManager: TimeManager.Class,

        Player: Player,
        PlayerClass: PlayerClasses.Class,
        SessionRewards: SessionRewardTracker.Class,
        HotbarClass: GameHotbarClass.Class,
        GameClass: Types.GameClass,
        AutoUpgrading: boolean,
        AutoPlacing: boolean,
        AutoPlaying: boolean,
        AutoPassScheduled: boolean,
        AutoPlayRandom: Random,
        AutoAbilityOverrides: { [string]: boolean },
        AutoAbilityStartWaves: { [string]: number },
        AutoUpgradeLimits: { [string]: number },
        OnGameStartPassivesStarted: boolean,
        OnGameStartPassivesMaid: Maid.Class?,
        OnGameStartPassiveMaids: { [string]: Maid.Class },

        GameClones: { [string]: UnitClass.Class },
        GameUnits: { [string]: UnitClass.Class },
        GamePhantoms: { [string]: PhantomClass.Class },
        GamePlayerStats: GamePlayerStats,
        NextPhantomPlaceOrder: number,
        StarMissionStatPaths: { [string]: { string } }?,
        Parameters: Parameters,
        MapID: string?,

        Destroying: Signal.Signal<>,
        UnitRemoved: Signal.Signal<UnitClass.Class>,
        PhantomRemoved: Signal.Signal<PhantomClass.Class>,
        CloneRemoved: Signal.Signal<UnitClass.Class>,
        AbilityCooldownEnded: Signal.Signal<string>,
        AbilityUsed: Signal.Signal<string, string, {}>,
        PhantomPlaced: Signal.Signal<PhantomClass.Class>,
        UnitPlaced: Signal.Signal<UnitClass.Class>,
        ClonePlaced: Signal.Signal<UnitClass.Class>,
        EnemyKilled: Signal.Signal<UnitClass.Enemy>,

        YenChanged: Signal.Signal<number>,
        Maid: Maid.Class
    },
    GamePlayerClass
))

function GamePlayerClass.new(player: Player, params: Parameters?)
    local params: Parameters = params or {}
    local self: Class = setmetatable({
        Replica = ReplicaService.New({
            Token = replicaToken,
            WriteLib = ReplicatedStorage.ReplicaWriteLib,
            Data = {
                Yen = params.StartingYen or 0,
                Income = {},
                PlacementCounts = {},
                AutoAbilities = {},
                AutoUpgradePriorities = {},
                AutoUpgradePaused = false,
                AutoPlayEnabled = false,
                SessionRewards = {},
                DroppedRewards = {},
                WinRewards = {},
                LockedUnits = {},

                TotalUnitPlacementCap = nil,
                TotalUnitsPlaced = 0,

                TotalKills = 0,
                TotalTakedowns = 0,
                TotalDamage = 0,

                GameID = params.GameID
            }
        }),

        Player = player,
        Name = player.Name,
        PlayerClass = PlayerClasses[player],
        GameClass = params.GameClass,
        HotbarClass = nil,
        TimeManager = params.TimeManager,

        AutoUpgrading = false,
        AutoPlacing = false,
        AutoPlaying = false,
        AutoPassScheduled = false,
        AutoPlayRandom = Random.new(),
        AutoAbilityOverrides = {},
        AutoAbilityStartWaves = {},
        AutoUpgradeLimits = {},
        OnGameStartPassivesStarted = false,
        OnGameStartPassivesMaid = nil,
        OnGameStartPassiveMaids = {},
        AutoAbilityUseHistory = {},
        LockedSlots = {},

        -- there is TOO much values to replicate and half of this values is useless on
        -- client
        GamePlayerStats = {},

        GameClones = {},
        GameUnits = {},
        GamePhantoms = {},
        NextPhantomPlaceOrder = 0,

        Parameters = params,
        MapID = params.MapID,

        Destroying = Signal.new(),
        UnitRemoved = Signal.new(),
        PhantomRemoved = Signal.new(),
        CloneRemoved = Signal.new(),

        AbilityCooldownEnded = Signal.new(),
        AbilityUsed = Signal.new(),
        PhantomPlaced = Signal.new(),
        UnitPlaced = Signal.new(),
        ClonePlaced = Signal.new(),
        YenChanged = Signal.new(),
        EnemyKilled = Signal.new(),

        Maid = Maid.new()
    }, GamePlayerClass)

    self.SessionRewards = SessionRewardTracker.new(self.Replica)
    self.PlayerClass.SessionRewardTracker = self.SessionRewards
    self.Maid:GiveTask(self.SessionRewards)

    self.Replica:Set({ "ID" }, tostring(self.Replica.Id))
    self.Replica:Subscribe(player)

    self.Maid:GiveTask(self.PhantomPlaced)
    self.Maid:GiveTask(self.ClonePlaced)
    self.Maid:GiveTask(self.UnitPlaced)
    self.Maid:GiveTask(self.YenChanged)

    if not self.TimeManager then
        self.TimeManager = TimeManager.new()
        self.Maid:GiveTask(self.TimeManager)
    end

    -- Ability activation can fail and its cooldown never ends on failure, so auto
    -- abilities must be retried on an interval instead of event-driven
    local pendingAutoAbilities: { string } = {}
    local function TryAllAutoAbilities()
        -- Snapshot pairs so activation side effects can't invalidate iteration
        table.clear(pendingAutoAbilities)
        for gameUnitId, abilities in self:GetAutoAbilities() do
            if not self.GameUnits[gameUnitId] then
                continue
            end

            for abilityName in abilities do
                table.insert(pendingAutoAbilities, gameUnitId)
                table.insert(pendingAutoAbilities, abilityName)
            end
        end

        for index = 1, #pendingAutoAbilities, 2 do
            self:TryAutoAbilities(pendingAutoAbilities[index], pendingAutoAbilities[index + 1])
        end
    end

    self.Maid:GiveTask(task.spawn(function()
        while task.wait(AUTO_ABILITY_RETRY_INTERVAL) do
            if not self.GameClass:IsActive() then
                continue
            end
            TryAllAutoAbilities()
        end
    end))

    self.Maid:GiveTask(self.GameClass.GameStarted:Connect(TryAllAutoAbilities))

    self.Maid:GiveTask(self.GameClass.Paused:Connect(function(paused: boolean)
        if paused then
            return
        end
        TryAllAutoAbilities()
    end))

    self.Maid:GiveTask(self.EnemyKilled:Connect(function()
        self:IncrementTotalKills(1)
    end))

    activePlayers[player] = self

    self.Maid:GiveTask(function()
        activePlayers[player] = nil
    end)

    return self
end

function GamePlayerClass.RefreshStarMissionStats(self: Class)
    local parameters = self.GameClass:GetParameters()
    local mapInfo = Information.Maps:GetMapData(parameters.Gamemode, parameters.MapName)
    local acts = if mapInfo then mapInfo.ActProgression or {} else {}
    local actData = Information.Maps:GetActData(parameters.Gamemode, parameters.MapName, parameters.ActName)
    local actIndex = table.find(acts, parameters.ActName) or (actData and actData.ProgressionIndex) or 1
    local quests = Information.Quests.Quests.Star or {}
    local paths = {}
    local values = {}

    for stat in StarMissionTracking.GetPlayerStats(quests, parameters, actIndex) do
        paths[stat] = { "StarMissionStats", stat }
        values[stat] = self.GamePlayerStats[stat] or 0
    end

    self.StarMissionStatPaths = paths
    self.Replica:Set({ "StarMissionStats" }, values)
end

function GamePlayerClass.InitializeGamePlayerStats(self: Class)
    for stat, value in gamePlayerStats do
        self.GamePlayerStats[stat] = value
    end
    self:RefreshStarMissionStats()
end

function GamePlayerClass.IncrementGamePlayerStat(self: Class, stat: string, amount: number?)
    local oldValue = self.GamePlayerStats[stat] or 0
    local value = oldValue + (amount or 1)
    self.GamePlayerStats[stat] = value

    -- O(1) lookup; unrelated stats generate no additional replication.
    local path = self.StarMissionStatPaths and self.StarMissionStatPaths[stat]
    if path and value ~= oldValue then
        -- Share the existing batch/cleanup path, coalescing bursts of debuffs.
        ReplicaUtils:SetBatched(self.Replica, path, value, 0.1)
    end
end

function GamePlayerClass.ResetGamePlayerStats(self: Class)
    self.GamePlayerStats = {}
    self:InitializeGamePlayerStats()
end

function GamePlayerClass.Initialize(self: Class)
    self:RegisterHotbar()
    self:InitializeGamePlayerStats()

    if not self.GameClass:IsLeaderboardDisabled() then
        self:CreateLeaderstats()
    end

    self.Replica.OnServerEvent:Connect(function(player: Player, requestName: string, ...)
        assert(typeof(requestName) == "string", `invalid requestName {requestName}`)
        if player ~= self.Player then
            return
        end

        local index = `Request_{requestName}`
        if not self[index] then
            warn(`Unknown request {requestName}`)
            return
        end
        self[index](self, ...)
    end)

    local function startGameActions()
        self:StartOnGameStartPassives()
        self:TryAutoPlacement()
        self:TryAutoPlayPlacement()
    end

    self.Maid:Add(self.GameClass.GameStarted:Connect(startGameActions))

    if self.GameClass:IsActive() then
        task.defer(startGameActions)
    end

    self.Maid:Add(self.GameClass.GameCreated:Connect(function()
        self:ClearLeaderstats()
    end))

    -- Provide unit vfx TODO cleanup?
    for _, unitName in self:GetEquippedUnits() do
        UnitUtils:ProvideAllVFXAssets(self.Player, unitName)
    end

    self.HotbarClass.UnitAdded:Connect(function(unitId: string)
        local unitData = self.HotbarClass:GetAssetDataFromAssetID(unitId)
        if not unitData or not unitData.Asset then
            return
        end

        local unitName = unitData.Asset
        UnitUtils:ProvideAllVFXAssets(self.Player, unitName)

        if self.GameClass:IsActive() then
            self:StartOnGameStartPassivesForUnit(unitId, unitData, unitId)
        end
    end)

    -- // Attempt Auto Upgrading on yen change
    self.YenChanged:Connect(function()
        self:ScheduleAutoPass()
    end)

    -- Players can just sell and place NEW unit, no need to do THIS shit Also it prevents
    -- players from comparing 2 version if THEIR own unit
    self.Maid:GiveTask(self.PlayerClass.UnitChanged:Connect(function(unitId: string)
        if not self.PlayerClass:IsUnitManagementAllowed() then
            return
        end

        local unitData = self.PlayerClass:GetUnitData(unitId)
        local units = self:GetUnitsFromUnitID(unitId)

        for _, unit in units do
            if not next(unit) then
                continue
            end
            if not unit:IsClone() then
                local unitDataCopy = table.clone(unitData)
                local isTraitless = self.GameClass.GameModifiers:Get("Traitless")
                unitDataCopy.Trait = if isTraitless then nil else unitDataCopy.Trait
                unit.Replica:Set({ "UnitData" }, unitDataCopy)
            end
            unit:UpdateEquipmentData()
            unit:SetUpgrade(unit:GetUpgrade())
        end
    end))

    -- // Set in game stateGetUnitData
    local gameId = self:GetGameID()
    self.PlayerClass:SetCurrentGameId(gameId)

    self.Maid:Add(function()
        if not self.PlayerClass or not next(self.PlayerClass) then
            return
        end
        self.PlayerClass:SetCurrentGameId(nil)
    end)

    self.Maid:Add(self.GameClass.WaveStarted:Connect(function(waveIndex: number)
        self:ScheduleAutoPass()

        if not self.PlayerClass:GetSettingValue("AutoSellFarmsOnLastWave") then
            return
        end

        local gamemode = self.GameClass:GetParameters().Gamemode
        if gamemode == "Expedition" then
            return
        end

        local maxWave = self.GameClass:GetMaxWave()
        if not maxWave or waveIndex ~= maxWave then
            return
        end

        local farmsToSell = {}
        for gameUnitId, unit in self.GameUnits do
            if unit:IsFarm() then
                table.insert(farmsToSell, gameUnitId)
            end
        end

        for _, gameUnitId in farmsToSell do
            self:SellUnit(gameUnitId)
        end
    end))
end

-- // Server Methods
function GamePlayerClass.RegisterHotbar(self: Class, hotbarClass)
    local hotbarClass = hotbarClass or GameHotbarClass
    self.HotbarClass = hotbarClass.new(self.Player, self.Parameters :: any)
    self.HotbarClass:Initialize()
    self.Maid:GiveTask(self.HotbarClass)

    self.HotbarClass.UnitRemoved:Connect(function(unitId: string)
        self:StopOnGameStartPassivesForUnit(unitId)

        if not self.PlayerClass:IsUnitManagementAllowed() then
            return
        end
        -- An unequipped unit can't stay on the map, even an unsellable one (e.g. Aizen
        -- before Upgrade 2)
        local unitsToDestroy = self:GetUnitsFromUnitID(unitId, true)
        for _, unit in unitsToDestroy do
            self:SellUnit(unit.ID, true, true)
        end
    end)
end

function GamePlayerClass.StopOnGameStartPassivesForUnit(self: Class, unitKey: string)
    local unitPassiveMaid = self.OnGameStartPassiveMaids[unitKey]
    if not unitPassiveMaid then
        return
    end

    unitPassiveMaid:Destroy()
    self.OnGameStartPassiveMaids[unitKey] = nil
end

function GamePlayerClass.StartOnGameStartPassivesForUnit(
    self: Class,
    unitKey: string,
    unitData: Types.UnitData?,
    unitId: Types.UnitID?
)
    if self.OnGameStartPassiveMaids[unitKey] then
        return
    end

    if not self.OnGameStartPassivesStarted then
        self:StartOnGameStartPassives()
        return
    end

    local gameStartPassiveMaid = self.OnGameStartPassivesMaid
    if not gameStartPassiveMaid then
        return
    end

    local unitData = unitData or self.HotbarClass:GetAssetDataFromAssetID(unitKey)
    if not unitData or not unitData.Asset then
        return
    end

    local unitInfo = Information:GetAsset(unitData.Asset)
    local upgradeInfo = unitInfo and unitInfo.UpgradeInfo and unitInfo.UpgradeInfo[0]
    local passives = upgradeInfo and upgradeInfo.Passives or {}
    local onGameStartPassives = {}

    for _, passiveName in passives do
        local passiveInfo = Information.Passives:GetInfo(passiveName)
        if not passiveInfo or not passiveInfo.OnGameStart then
            continue
        end
        table.insert(onGameStartPassives, passiveName)
    end

    if #onGameStartPassives <= 0 then
        return
    end

    local unitPassiveMaid = Maid.new()
    self.OnGameStartPassiveMaids[unitKey] = unitPassiveMaid
    gameStartPassiveMaid:Add(unitPassiveMaid)
    unitPassiveMaid:Add(function()
        if next(self) then
            self.OnGameStartPassiveMaids[unitKey] = nil
        end
    end)

    local context = {
        GameStartPassive = true,
        GamePlayerClass = self,
        GameClass = self.GameClass,
        PlayerClass = self.PlayerClass,
        Player = self.Player,
        UnitData = table.clone(unitData),
        UnitID = unitId,
        TimeManager = self.TimeManager
    }

    function context.GetUnitName(contextSelf)
        return contextSelf.UnitData.Asset
    end

    function context.GetUnitData(contextSelf)
        return contextSelf.UnitData
    end

    function context.GetUnitID(contextSelf)
        return contextSelf.UnitID
    end

    for _, passiveName in onGameStartPassives do
        local passiveModule = PassiveDirectory:FindFirstChild(passiveName, true)
        if not passiveModule then
            continue
        end

        local passiveMaid = Maid.new()
        unitPassiveMaid:Add(passiveMaid)

        local success, result = pcall(require, passiveModule)
        if not success then
            warn(result)
            continue
        end

        local passiveParameters = TableUtils.Merge(Information.Passives:GetParameterValues(passiveName), {
            Passive = passiveName
        })
        success, result = pcall(
            result :: (typeof(context), typeof(passiveParameters), Maid.Class) -> unknown,
            context,
            passiveParameters,
            passiveMaid
        )
        if not success then
            warn(result)
        end
    end
end

function GamePlayerClass.StartOnGameStartPassives(self: Class)
    if self.OnGameStartPassivesStarted then
        return
    end
    self.OnGameStartPassivesStarted = true

    local gameStartPassiveMaid = Maid.new()
    self.OnGameStartPassivesMaid = gameStartPassiveMaid
    self.GameClass.GameMaid:Add(gameStartPassiveMaid)
    gameStartPassiveMaid:Add(function()
        if next(self) then
            self.OnGameStartPassivesStarted = false
            self.OnGameStartPassivesMaid = nil
            table.clear(self.OnGameStartPassiveMaids)
        end
    end)

    for slotIndex = 1, self.HotbarClass:GetMaxSlots() do
        local unitData = self.HotbarClass:GetAssetDataFromSlotIndex(slotIndex)
        local unitId = self.HotbarClass:GetAssetIDFromSlotIndex(slotIndex)
        if not unitData or not unitData.Asset then
            continue
        end

        self:StartOnGameStartPassivesForUnit(unitId or tostring(slotIndex), unitData, unitId)
    end
end

function GamePlayerClass.CreateLeaderstats(self: Class)
    local leaderstats = self.Player:FindFirstChild("leaderstats")
    if leaderstats then
        leaderstats:Destroy()
    end

    leaderstats = Instance.new("Folder")
    leaderstats.Name = "leaderstats"
    leaderstats.Parent = self.Player

    local damage = Instance.new("NumberValue")
    damage.Name = "Damage"
    damage.Parent = leaderstats

    local isPrimary = Instance.new("BoolValue")
    isPrimary.Name = "IsPrimary"
    isPrimary.Value = true
    isPrimary.Parent = damage

    local Takedowns = Instance.new("NumberValue")
    Takedowns.Name = "Takedowns"
    Takedowns.Parent = leaderstats

    local TotalKills = Instance.new("NumberValue")
    TotalKills.Name = "Kills"
    TotalKills.Parent = leaderstats

    self.Maid:Add(leaderstats)
end

function GamePlayerClass.GetGameUnitCount(self: Class, includePhantoms: boolean)
    local total = 0

    for gameUnitId, unit in self.GameUnits do
        if unit:IsClone() then
            continue
        end
        total += 1
    end

    if includePhantoms then
        for _ in self.GamePhantoms do
            total += 1
        end
    end
    return total
end

function GamePlayerClass.GetUnitElementsCount(self: Class): { [string]: number }
    local elements = {}

    for gameUnitId, unit in self.GameUnits do
        if unit:IsClone() or not unit:GetElement() then
            continue
        end
        local element = unit:GetElement()
        elements[element] = (elements[element] or 0) + 1
    end

    return elements
end

function GamePlayerClass.GetTotalUnitsPlaced(self: Class, includePhantoms: boolean)
    return self.Replica.Data.TotalUnitsPlaced
end

function GamePlayerClass.GetTotalUnitPlacementCap(self: Class)
    return self.Replica.Data.TotalUnitPlacementCap
end

function GamePlayerClass.SetTotalUnitPlacementCap(self: Class, amount: number?)
    self.Replica:Set({ "TotalUnitPlacementCap" }, amount)
end

function GamePlayerClass.IncrementTotalUnitsPlaced(self: Class, unit: UnitClass.Class)
    local old = self:GetTotalUnitsPlaced()
    self.Replica:Set({ "TotalUnitsPlaced" }, old + 1)

    local isFarm = unit:IsFarm()
    if isFarm then
        self:IncrementGamePlayerStat("TotalFarmsPlaced", 1)
    end

    local element = unit:GetElement()
    self:IncrementGamePlayerStat(`Total{element}Placed`, 1)

    local archeType = unit:GetArchetype()
    self:IncrementGamePlayerStat(`Total{archeType}Placed`, 1)

    local unitInfo = unit:GetUnitInfo()
    local rarity = unitInfo and unitInfo.Rarity or "Rare"
    self:IncrementGamePlayerStat(`Total{rarity}Placed`, 1)

    local unitName = unit:GetUnitName()
    local isEvolved = Information.Evolutions:IsEvolvedUnit(unitName)
    if isEvolved then
        self:IncrementGamePlayerStat(`TotalEvolvedPlaced`, 1)
    end

    if not self.GamePlayerStats.TotalUnitsPlacedByName then
        self.GamePlayerStats.TotalUnitsPlacedByName = {}
    end

    if not self.GamePlayerStats.TotalUnitsPlacedByName[unitName] then
        self.GamePlayerStats.TotalUnitsPlacedByName[unitName] = 0
        self:IncrementGamePlayerStat(`TotalUniqueUnitsPlaced`, 1)
    end
    self.GamePlayerStats.TotalUnitsPlacedByName[unitName] += 1
end

-- Inverse of IncrementTotalUnitsPlaced: used when a place is swapped away (e.g. Traitor
-- replace) so star missions count the unit that stays, not the bait that was removed.
function GamePlayerClass.DecrementTotalUnitsPlaced(self: Class, unit: UnitClass.Class)
    local old = self:GetTotalUnitsPlaced()
    if old > 0 then
        self.Replica:Set({ "TotalUnitsPlaced" }, old - 1)
    end

    if unit:IsFarm() then
        self:IncrementGamePlayerStat("TotalFarmsPlaced", -1)
    end

    local element = unit:GetElement()
    self:IncrementGamePlayerStat(`Total{element}Placed`, -1)

    local archeType = unit:GetArchetype()
    self:IncrementGamePlayerStat(`Total{archeType}Placed`, -1)

    local unitInfo = unit:GetUnitInfo()
    local rarity = unitInfo and unitInfo.Rarity or "Rare"
    self:IncrementGamePlayerStat(`Total{rarity}Placed`, -1)

    local unitName = unit:GetUnitName()
    if Information.Evolutions:IsEvolvedUnit(unitName) then
        self:IncrementGamePlayerStat(`TotalEvolvedPlaced`, -1)
    end

    local byName = self.GamePlayerStats.TotalUnitsPlacedByName
    if byName and byName[unitName] then
        byName[unitName] -= 1
        if byName[unitName] <= 0 then
            byName[unitName] = nil
            self:IncrementGamePlayerStat(`TotalUniqueUnitsPlaced`, -1)
        end
    end
end

function GamePlayerClass.IncrementTotalUpgrades(self: Class, unit: UnitClass.Class)
    local unitName = unit:GetUnitName()

    if not self.GamePlayerStats.TotalUnitsUpgradedByName then
        self.GamePlayerStats.TotalUnitsUpgradedByName = {}
    end

    if not self.GamePlayerStats.TotalUnitsUpgradedByName[unitName] then
        self.GamePlayerStats.TotalUnitsUpgradedByName[unitName] = 0
        self:IncrementGamePlayerStat(`TotalUniqueUnitsUpgraded`, 1)
    end

    if unit:IsUpgradeable() then
        self:IncrementGamePlayerStat("TotalUpgrades", 1)
        self.GamePlayerStats.TotalUnitsUpgradedByName[unitName] += 1
    end
end

function GamePlayerClass.ClearLeaderstats(self: Class)
    local leaderstats = self.Player:FindFirstChild("leaderstats")
    if not leaderstats then
        return
    end

    for _, stat in leaderstats:GetChildren() do
        stat.Value = 0
    end
end

function GamePlayerClass.IncrementLeaderstatValue(self: Class, key: string, amount: number)
    local leaderstats = self.Player:FindFirstChild("leaderstats")
    if not leaderstats or not leaderstats:FindFirstChild(key) then
        return
    end

    local current = leaderstats[key].Value
    leaderstats[key].Value = current + amount
end

function GamePlayerClass.HasSufficientYen(self: Class, amount: number): boolean
    local currentYen: number = self:GetYen()
    return currentYen >= amount
end

function GamePlayerClass.ToggleUnitManagement(self: Class, isAllowed: boolean)
    self.HotbarClass:SetUnitManagement(isAllowed)
end

function GamePlayerClass.GetGameID(self: Class): string
    return self.Replica.Data.GameID
end

function GamePlayerClass.SetGameID(self: Class, gameId: string)
    self.Replica:Set({ "GameID" }, gameId)
end

function GamePlayerClass.GetYen(self: Class): number
    return self:GetGameCurrency("Yen")
end

function GamePlayerClass.SetYen(self: Class, amount: number): number
    return self:SetGameCurrency("Yen", amount)
end

function GamePlayerClass.AddYen(self: Class, amount: number?): number
    self:IncrementGamePlayerStat("TotalYenGained", amount)
    return self:IncrementGameCurrency("Yen", amount)
end

function GamePlayerClass.RemoveYen(self: Class, amount: number?): number
    self:IncrementGamePlayerStat("TotalYenSpent", amount)
    return self:DecrementGameCurrency("Yen", amount)
end

function GamePlayerClass.IncrementTotalDamage(self: Class, amount: number)
    self:IncrementLeaderstatValue("Damage", amount)
    local newDamage = self.Replica.Data.TotalDamage + amount
    ReplicaUtils:SetBatched(self.Replica, { "TotalDamage" }, newDamage, 1)
end

function GamePlayerClass.IncrementTotalKills(self: Class, amount: number)
    self:IncrementLeaderstatValue("Kills", amount)
    local newDamage = self.Replica.Data.TotalKills + amount
    ReplicaUtils:SetBatched(self.Replica, { "TotalKills" }, newDamage, 1)
end

function GamePlayerClass.IncrementTotalTakedowns(self: Class, amount: number)
    self:IncrementLeaderstatValue("Takedowns", amount)
    local newDamage = self.Replica.Data.TotalTakedowns + amount
    ReplicaUtils:SetBatched(self.Replica, { "TotalTakedowns" }, newDamage, 1)
end

function GamePlayerClass.GetTotalDamage(self: Class): number
    return self.Replica.Data.TotalDamage
end

function GamePlayerClass.GetTotalTakedowns(self: Class): number
    return self.Replica.Data.TotalTakedowns
end

function GamePlayerClass.GetTotalKills(self: Class): number
    return self.Replica.Data.TotalKills
end

function GamePlayerClass.GetGameCurrency(self: Class, currencyName: string): number
    return self.Replica.Data[currencyName]
end

function GamePlayerClass.SetGameCurrency(self: Class, currencyName: string, amount: number): number
    self.Replica:Set({ currencyName }, amount)

    if currencyName == "Yen" then
        self.YenChanged:Fire(amount)
    end
    return amount
end

function GamePlayerClass.IncrementGameCurrency(self: Class, currencyName: string, amount: number?): number
    local currentAmount = self:GetGameCurrency(currencyName)
    local amount = amount or 1

    ReplicaUtils:SetDeferred(self.Replica, { currencyName }, currentAmount + amount, 0.1)

    if currencyName == "Yen" then
        self.YenChanged:Fire(currentAmount + amount)
    end
    return amount
end

function GamePlayerClass.DecrementGameCurrency(self: Class, currencyName: string, amount: number?): number
    local currentAmount = self:GetGameCurrency(currencyName)
    local amount = amount or 1
    self.Replica:Set({ currencyName }, currentAmount - amount)

    if currencyName == "Yen" then
        self.YenChanged:Fire(currentAmount - amount)
    end
    return -amount
end

function GamePlayerClass.GetUnitPlacementCount(self: Class, unitName: string): number
    return self.Replica.Data.PlacementCounts[unitName] or 0
end

function GamePlayerClass.IncrementUnitPlacementCount(self: Class, unitName: string)
    local placementCount = self:GetUnitPlacementCount(unitName)
    self.Replica:Set({ "PlacementCounts", unitName }, placementCount + 1)
end

function GamePlayerClass.DecrementUnitPlacementCount(self: Class, unitName: string)
    local placementCount = self:GetUnitPlacementCount(unitName)
    if placementCount - 1 > 0 then
        self.Replica:Set({ "PlacementCounts", unitName }, placementCount - 1)
    else
        self.Replica:Set({ "PlacementCounts", unitName }, nil)
    end
end

function GamePlayerClass.IsPlacementLimitAllowed(self: Class, unitName: string, unitData: {}?): boolean
    local unitInfo = Information:GetAsset(unitName)
    assert(unitInfo, `Unit info not found for unit: {unitName}`)

    local isTraitless = self.GameClass.GameModifiers:Get("Traitless")

    local unitData = unitData or {}
    local trait = isTraitless and "" or unitData.Trait
    local traitInfo = Information.Traits:GetTraitInfo(trait) or {}

    local placementCount = self:GetUnitPlacementCount(unitName)
    local unitPlacementLimit = unitInfo.PlacementLimit
    local traitPlacementLimit = traitInfo.PlacementLimit or unitPlacementLimit

    if not unitPlacementLimit or not traitPlacementLimit then
        return false
    end

    return placementCount < (math.min(unitPlacementLimit, traitPlacementLimit))
end

function GamePlayerClass.GetUnitStatParameters(self: Class, unitData: Types.UnitData): UnitUtils.StatParameters
    local unitInfo = Information:GetAsset(unitData.Asset)
    assert(unitInfo, `Unit info not found for unit: {unitData.Asset}`)

    local isTraitless = self.GameClass.GameModifiers:Get("Traitless")

    return TableUtils.Merge(UnitUtils:GetStatParametersFromUnitData(unitData), {
        Equipment = unitData.EquipmentData or self.PlayerClass:GetUnitEquipmentData(unitData),
        GameModifiers = self.GameClass.GameModifiers:GetAll(),
        Trait = isTraitless and "" or unitData.Trait
    })
end

function GamePlayerClass.GetUnits(self: Class, includePhantoms: boolean?): { [string | number]: UnitClass.Class }
    if includePhantoms then
        return TableUtils.Extend(self.GameUnits, self.GamePhantoms)
    end
    return self.GameUnits
end

function GamePlayerClass.GetPlacementCost(self: Class, unitData: Types.UnitData): number
    local unitInfo: Types.UnitInfo = Information:GetAsset(unitData.Asset)
    assert(unitInfo, `Unit info not found for unit: {unitData.Asset}`)

    local statParameters = self:GetUnitStatParameters(unitData)
    local placementCost = unitInfo.UpgradeInfo[0].Cost
    local calculatedCost = UnitUtils:GetCalculatedStat("Cost", placementCost, statParameters)
    return calculatedCost
end

function GamePlayerClass.GetWaveIncome(self: Class): { [UnitClass.Class]: number }
    local unitIncomes = {}

    for _, gameUnit in self.GameUnits do
        unitIncomes[gameUnit] = gameUnit:GetWaveIncome()
    end
    return unitIncomes
end

function GamePlayerClass.SendGameWarning(self: Class, params: Types.GameWarningParameters)
    local now = if params.UseOsTime then os.time() else self.GameClass:GetTime()
    local duration = params.Duration or 3

    Nodes.SEND_GAME_WARNING:FireClient(self.Player, {
        Text = params.Text,
        SubText = params.SubText,
        Label = params.Label,
        Icon = params.Icon,
        Color = params.Color,
        EndTime = now + duration,
        StartTime = if params.ShowTimer then now else nil,
        UseOsTime = params.UseOsTime,
        PersistAfterGameEnd = params.PersistAfterGameEnd
    })
end

-- // Game Units
function GamePlayerClass.GetGameUnits(self: Class)
    return self.GameUnits
end

function GamePlayerClass.GetUnitsFromUnitID(self: Class, unitId: string, includePhantoms: boolean?): { UnitClass.Class }
    local toCheck: { UnitClass.Class } = { self.GameUnits, self.GameClones }
    local output = {}

    if includePhantoms then
        table.insert(toCheck, self.GamePhantoms)
    end

    for _, category in toCheck do
        for _, unit in category do
            if unit:GetUnitID() ~= unitId then
                continue
            end
            table.insert(output, unit)
        end
    end

    return output
end

function GamePlayerClass.GetEquippedUnits(self: Class)
    return self.PlayerClass:GetHotbarUnits()
end

function GamePlayerClass.GetEquippedUnitTags(self: Class): { string }
    local equippedUnits = self:GetEquippedUnits()
    local output = {}

    for _, unitName in equippedUnits do
        local unitInfo = Information:GetAsset(unitName)
        if not unitInfo then
            continue
        end

        local upgradeInfo = unitInfo.UpgradeInfo or {}
        local placementStats = upgradeInfo[0] or {}
        local tags = placementStats.Tags or {}

        for _, tag in tags do
            if table.find(output, tag) then
                continue
            end
            table.insert(output, tag)
        end
    end
    return output
end

function GamePlayerClass.GetEquippedUnitExpValues(self: Class): { [string]: { UnitID: Types.UnitID, EXP: number } }
    local hotbarData = self.PlayerClass:GetHotbarData()
    -- local hotbarUnits = self.HotbarClass:GetSlots()
    local output = {}

    for key, unitId in hotbarData do
        local unitData = self.PlayerClass:GetUnitData(unitId)
        if not unitData then
            continue
        end

        local exp = unitData and unitData.EXP or 0

        output[key] = {
            UnitID = unitId,
            EXP = exp
        }
    end
    return output
end

function GamePlayerClass.GetEquippedUnitGainedExp(
    self: Class,
    oldExpValues: { [string]: { UnitID: Types.UnitID, EXP: number } }
)
    local newExpValues = self:GetEquippedUnitExpValues()
    local output = {}

    -- in expeditions, units are removed from hotbar
    for key, newValues in newExpValues do
        local oldValues = oldExpValues[key]
        if not oldValues then
            continue
        end

        local oldExp = oldValues.EXP or 0
        local newExp = newValues.EXP or 0
        local diff = math.max(newExp - oldExp, 0)

        output[key] = {
            UnitID = newValues.UnitID,
            EXP = diff
        }
    end
    return output
end

-- Returns the combined upgrade count of all owned, placed units
function GamePlayerClass.GetTotalUpgradeCount(self: Class, ignoreFarms: boolean?): number
    local output = 0

    for _, unit in self.GameUnits do
        if not unit:IsUpgradeable() then
            continue
        end
        if ignoreFarms and unit:IsFarm() then
            continue
        end

        output += unit:GetUpgrade()
    end
    return output
end

function GamePlayerClass.TryPlaceUnit(
    self: Class,
    unitData: Types.UnitData,
    unitId: Types.UnitID?,
    placementCFrame: CFrame
)
    if self.GameClass.CanPlayerPlaceUnit then
        local succeed = self.GameClass:CanPlayerPlaceUnit(self.Player, unitData, unitId, placementCFrame)
        if not succeed then
            return
        end
    end

    if not self.GameClass:IsActive() then
        self:TryPlacePhantom(unitData, unitId, placementCFrame)
        return
    end

    local result, reason = self:PlaceUnit(unitData, unitId, placementCFrame)
    if not result then
        if reason == "InsufficientYen" and self.PlayerClass:GetSettingValue("AutoPlacePhantoms") then
            self:TryPlacePhantom(unitData, unitId, placementCFrame)
            return
        end

        local reasonWarnings = {
            InsufficientYen = "You don't have enough Yen for that!",
            InvalidPosition = "You cannot place a unit there!",
            MaxPlacement = "Max placement limit reached!",
            Unplaceable = "This unit cannot be placed!"
        }
        self.PlayerClass:SendWarning(reasonWarnings[reason] or reason)
    end
end

function GamePlayerClass.TryPlacePhantom(
    self: Class,
    unitData: Types.UnitData,
    unitId: Types.UnitID?,
    placementCFrame: CFrame
)
    local result, reason = self:PlacePhantom(unitData, unitId, placementCFrame)
    if result then
        self:TryAutoPlacement()
    else
        local reasonWarnings = {
            InvalidPosition = "You cannot place a unit there!",
            MaxPlacement = "Max placement limit reached!",
            Unplaceable = "This unit cannot be placed!"
        }
        self.PlayerClass:SendWarning(reasonWarnings[reason] or reason)
    end
end

function GamePlayerClass.TryRelocateUnit(self: Class, gameUnitId: string, placementCFrame: CFrame): boolean
    if self.GameClass.UnitActionsLocked then
        return
    end
    local unit = self.GameUnits[gameUnitId] -- or self.GameClones[gameUnitId] if this needed uncomment idk if it is
    if not unit or not unit:CanRelocate() then
        return false
    end

    local unitData = unit:GetUnitData()
    local extraPlacementData = {
        GameID = self:GetGameID(),
        MapId = self.MapID
    }

    local canPlace = self:VerifyUnitPlacement(unitData, placementCFrame, false, extraPlacementData)
    if not canPlace then
        self.PlayerClass:SendWarning(`You cannot place a unit there!`)
        return false
    end

    if not unit:Relocate(placementCFrame) then
        self.PlayerClass:SendWarning(`You cannot place a unit there!`)
        return false
    end
    self.PlayerClass:PlaySound(SoundService.SFX.Mechanics.PlaceUnit, placementCFrame.Position)

    return true
end

function GamePlayerClass.PlacePhantom(
    self: Class,
    unitData: Types.UnitData,
    unitId: Types.UnitID?,
    placementCFrame: CFrame
): (PhantomClass.Class?, string?)
    local unitName = unitData.Asset
    local unitInfo = Information:GetAsset(unitName)
    assert(unitInfo, `Unit info not found for unit: {unitName}`)

    local canPlace, reason = self:CanPlaceUnit(unitData, unitId, placementCFrame)
    if not canPlace then
        return nil, reason
    end

    local dataCopy = table.clone(unitData)
    local isTraitless = self.GameClass.GameModifiers:Get("Traitless")
    dataCopy.Trait = if isTraitless then nil else dataCopy.Trait

    local skinName = unitData.SkinName or self.PlayerClass:Get({ "SkinData", unitData.Skin, "Asset" })
    local accessoryName = self.PlayerClass:Get({ "AccessoryData", unitData.Accessory, "Asset" })
    local aoeColor = self.PlayerClass:Get({ "ProfileData", "EquippedAOEColor" })

    local parameters = {
        Owner = self.Player,
        CFrame = placementCFrame,
        UnitData = dataCopy,
        UnitID = unitId,

        SkinName = skinName,
        AccessoryName = accessoryName,
        AOEColor = aoeColor,

        GamePlayerClass = self,
        GameClass = self.GameClass,
        MapClass = self.GameClass.MapClass,

        GameID = self:GetGameID(),
        MapID = self.MapID,
        TimeManager = self.TimeManager,
        SelectedOnPlacement = false
    } :: PhantomClass.Params

    local newUnit = PhantomClass.new(parameters)
    newUnit:Initialize()

    self.NextPhantomPlaceOrder += 1
    newUnit:SetPlaceOrder(self.NextPhantomPlaceOrder)

    self.Maid:GiveTask(newUnit)
    self.GamePhantoms[newUnit.ID] = newUnit
    self.PhantomPlaced:Fire(newUnit)
    self:IncrementUnitPlacementCount(unitName)

    newUnit.Maid:GiveTask(function()
        self.GamePhantoms[newUnit.ID] = nil
        self:DecrementUnitPlacementCount(unitName)
        self.PhantomRemoved:Fire(newUnit)
    end)

    if self.PlayerClass:GetSettingValue("AutoUpgradeOnPlacement") and newUnit:IsUpgradeable() then
        local priority = newUnit:IsFarm() and 1 or 2
        self:ChangeUnitAutoUpgradePriority(newUnit.ID, priority)
    end

    return newUnit
end

function GamePlayerClass.ConsumeHotbarItem(self: Class, unitId: Types.AssetID?, unitData: Types.UnitData?): boolean
    if not unitId then
        return false
    end

    local slotIndex = self.HotbarClass:GetIndexFromAssetID(unitId)
    local slotData = slotIndex and self.HotbarClass:GetSlotData(slotIndex)
    if not slotData then
        return false
    end

    local hotbarData = unitData or slotData.Data
    if self.GameClass:GetGamemode() ~= "Expedition" and not (hotbarData and hotbarData.MockUnit) then
        return false
    end

    return self.HotbarClass:RemoveItem(unitId) == true
end

function GamePlayerClass.AddGameUnit(self: Class, newUnit: UnitClass.Class, params: AddUnitParams)
    local params = params or {}
    local unitName = newUnit:GetUnitName()

    if params.Init then
        newUnit:Initialize()
    end

    self.Maid:GiveTask(newUnit)
    self.GameUnits[newUnit.ID] = newUnit
    self.UnitPlaced:Fire(newUnit)
    local consumedHotbarItem = params.ConsumeHotbarItem
            and self:ConsumeHotbarItem(newUnit:GetUnitID(), newUnit:GetUnitData())
        or false

    if not params.IgnorePlacementCount then
        self:IncrementUnitPlacementCount(unitName)
    end

    if not params.IgnorePlacementStats and not newUnit:IsClone() then
        self:IncrementTotalUnitsPlaced(newUnit)

        -- Mid-match swaps (e.g. Byakuya Full Release Physical -> Magical) must move star
        -- mission archetype counters; placement only records the archetype at place time
        newUnit.Maid:GiveTask(newUnit.ArchetypeChanged:Connect(function(newArchetype, oldArchetype)
            if oldArchetype then
                self:IncrementGamePlayerStat(`Total{oldArchetype}Placed`, -1)
            end
            if newArchetype then
                self:IncrementGamePlayerStat(`Total{newArchetype}Placed`, 1)
            end
        end))
    end

    newUnit.Maid:GiveTask(newUnit.DealtDamage:Connect(function(dealtDamage: number, enemy)
        if enemy and enemy.Sandbox then
            return
        end
        self:IncrementTotalDamage(dealtDamage)
    end))

    newUnit.Maid:GiveTask(newUnit.Takedown:Connect(function(eliminations: number, enemy)
        if enemy and enemy.Sandbox then
            return
        end
        self:IncrementTotalTakedowns(eliminations)
    end))

    newUnit.Maid:GiveTask(function()
        self:DisableUnitAutoUpgrade(newUnit.ID)
        self:ClearAutoAbilities(newUnit.ID)
        self.AutoAbilityOverrides[newUnit.ID] = nil
        self.AutoAbilityStartWaves[newUnit.ID] = nil
        self.AutoUpgradeLimits[newUnit.ID] = nil
        if not params.IgnorePlacementCount then
            self:DecrementUnitPlacementCount(unitName)
        end

        self.GameUnits[newUnit.ID] = nil
        self.UnitRemoved:Fire(newUnit)
    end)

    if
        not params.AutoUpgradeDisabled
        and self.PlayerClass:GetSettingValue("AutoUpgradeOnPlacement")
        and newUnit:IsUpgradeable()
    then
        local priority = newUnit:IsFarm() and 1 or 2
        self:ChangeUnitAutoUpgradePriority(newUnit.ID, priority)
    end

    if self.PlayerClass:GetSettingValue("LockFarmsOnPlacement") and newUnit:IsFarm() then
        self:ToggleUnitLock(newUnit.ID, true)
    end

    return newUnit, consumedHotbarItem
end

function GamePlayerClass.CreateUnit(
    self: Class,
    unitData: Types.UnitData,
    unitId: Types.UnitID?,
    placementCFrame: CFrame,
    forcePlace: boolean?,
    params: {}?
): UnitClass.Class?
    if not unitData then
        warn(`{self.Player.Name} tried to place unit that doesn't exist`)
        return
    end

    local params = params or {}
    local dataCopy = table.clone(unitData)
    local skinName = unitData.SkinName or self.PlayerClass:Get({ "SkinData", unitData.Skin, "Asset" })
    local accessoryName = self.PlayerClass:Get({ "AccessoryData", unitData.Accessory, "Asset" })
    local aoeColor = self.PlayerClass:Get({ "ProfileData", "EquippedAOEColor" })

    -- Traitless
    local isTraitless = self.GameClass.GameModifiers:Get("Traitless")
    dataCopy.Trait = if isTraitless then nil else dataCopy.Trait

    return UnitClass.new({
        Owner = self.Player,
        GamePlayerID = tostring(self.Replica.Id),
        CFrame = placementCFrame,
        UnitData = dataCopy,
        UnitID = unitId,

        SkinName = skinName,
        AccessoryName = accessoryName,
        AOEColor = aoeColor,

        EquipmentData = dataCopy.EquipmentData,

        GameClass = self.GameClass,
        MapClass = self.GameClass.MapClass,
        GamePlayerClass = self :: {},

        GameID = self:GetGameID(),
        MapID = self.MapID,
        TimeManager = self.TimeManager,
        MaxUpgrade = params.MaxUpgrade,
        SelectedOnPlacement = params.SelectedOnPlacement,
        CanRelocate = params.CanRelocate,
        CanNeverRelocate = params.CanNeverRelocate,
        IsSubUnit = params.IsSubUnit
    })
end

function GamePlayerClass.VerifyUnitPlacement(
    self: Class,
    unitData: Types.UnitData,
    placementCFrame: CFrame,
    forcePlace: boolean,
    extraPlacementData: {}?
): (boolean, string)
    local unitName = unitData.Asset
    if not forcePlace and not UnitUtils:IsPlacementAllowed(unitName, placementCFrame, extraPlacementData) then
        return false, "InvalidPosition"
    end
    return true
end

function GamePlayerClass.CanPlaceUnit(
    self: Class,
    unitData: Types.UnitData,
    unitId: Types.UnitID?,
    placementCFrame: CFrame,
    forcePlace: boolean?
): (boolean, string?)
    if self.GameClass.UnitActionsLocked then
        return false, "Unit actions are temporarily locked"
    end
    if not unitData then
        warn(`{self.Player.Name} tried to place unit that doesn't exist`)
        return false, "No Data"
    end

    local unitName = unitData.Asset
    local placementStats = UnitUtils:GetUpgradeStats(unitName, 0) or {}
    if not forcePlace and placementStats.Unplaceable then
        return false, "Unplaceable"
    end

    local extraPlacementData = {
        Player = self.Player,
        GameID = self:GetGameID(),
        MapId = self.MapID
    }

    local canPlace, reason = self:VerifyUnitPlacement(unitData, placementCFrame, forcePlace, extraPlacementData)
    if not canPlace then
        return false, reason
    end

    if not self:IsPlacementLimitAllowed(unitName, unitData) then
        return false, "MaxPlacement"
    end

    local totalPlacementCount = self:GetGameUnitCount(true)
    if self:GetTotalUnitPlacementCap() and totalPlacementCount >= self:GetTotalUnitPlacementCap() then
        return false, "MaxPlacement"
    end

    local globalPlacementCap = self.GameClass:GetGlobalUnitPlacementCap()
    if globalPlacementCap and self.GameClass:GetTotalPlacedUnits() >= globalPlacementCap then
        return false, "MaxPlacement"
    end

    local canPlace, reason = self.GameClass.GameModifiers:CanPlaceUnit({
        Player = self.Player,
        UnitName = unitName,
        UnitID = unitId,
        PlacementCFrame = placementCFrame,
        GameID = self:GetGameID(),
        MapID = self.MapID
    })

    if not canPlace then
        return false, reason
    end
    return true
end

function GamePlayerClass.PlaceUnit(
    self: Class,
    unitData: Types.UnitData,
    unitId: Types.UnitID?,
    placementCFrame: CFrame,
    forcePlace: boolean?,
    selectedOnPlacement: boolean?,
    params: {}?
): (UnitClass.Class?, string?)
    local unitName = unitData.Asset
    local unitInfo = Information:GetAsset(unitName)
    assert(unitInfo, `Unit info not found for unit: {unitName}`)
    local params = params or {}

    local canPlace, reason = self:CanPlaceUnit(unitData, unitId, placementCFrame, forcePlace)
    if not canPlace then
        return nil, reason
    end

    local placementCost
    if not params.FreePlacement then
        placementCost = self:GetPlacementCost(unitData)
        if not placementCost or not self:HasSufficientYen(placementCost) then
            return nil, "InsufficientYen"
        end
        self:RemoveYen(placementCost)
    end

    local newUnit = self:CreateUnit(unitData, unitId, placementCFrame, forcePlace, {
        MaxUpgrade = params.MaxUpgrade,
        SelectedOnPlacement = selectedOnPlacement
    })

    if params.AutoAbilities ~= nil then
        self.AutoAbilityOverrides[newUnit.ID] = params.AutoAbilities == true
    end
    local autoAbilityStartWave = tonumber(params.AutoAbilityStartWave)
    if autoAbilityStartWave and autoAbilityStartWave > -1 then
        self.AutoAbilityStartWaves[newUnit.ID] = math.floor(autoAbilityStartWave)
    end
    if placementCost then
        newUnit:SetMetaValue("PlacementCost", placementCost)
    end

    self:AddGameUnit(newUnit, {
        Init = true,
        AutoUpgradeDisabled = params.AutoUpgradeDisabled
    })

    if not params.AutoUpgradeDisabled and params.AutoUpgradeMaxUpgrade then
        self.AutoUpgradeLimits[newUnit.ID] = params.AutoUpgradeMaxUpgrade
    end

    self:ConsumeHotbarItem(unitId, unitData)

    self.PlayerClass:IncrementQuestObjective("PlaceUnit", 1, {
        AssetName = unitName,
        Gamemode = self.GameClass:GetGamemode()
    })

    return newUnit
end

function GamePlayerClass.GetUnitsEquipment(self: Class): {}
    local output = {}

    for index, unitId in self.PlayerClass.Replica.Data.HotbarData do
        local unitData = self.PlayerClass:GetUnitData(unitId)
        local equipmentData = self.PlayerClass:GetUnitEquipmentData(unitData)

        output[unitData.Asset] = {}
        for i, v in equipmentData do
            table.insert(output[unitData.Asset], v.Asset)
        end
    end

    return output
end

function GamePlayerClass.UpgradeUnit(self: Class, gameUnitId: any, upgrade: unknown): boolean?
    if self.GameClass.UnitActionsLocked then
        return
    end
    if self.GamePhantoms[gameUnitId] then
        return
    end

    local unit = self.GameUnits[gameUnitId] or self.GameClones[gameUnitId]
    if not unit then
        return
    end

    if not unit:IsUpgradeable() then
        self.PlayerClass:SendWarning(`This unit is not upgradeable!`)
        return
    end

    local currentUpgrade = unit:GetUpgrade()
    local nextUpgrade = currentUpgrade + 1
    local targetUpgrade = upgrade or nextUpgrade

    assert(Utils:VerifyNumber(targetUpgrade), `{self.Name} sent an invalid upgrade`)
    targetUpgrade = math.min(targetUpgrade, unit:GetMaxUpgrade())
    if targetUpgrade <= currentUpgrade or not unit:HasUpgrade(targetUpgrade) then
        return
    end

    local totalUpgrades = self:GetTotalUpgradeCount()
    local upgradeCap = unit.GameClass.GameModifiers:GetUpgradeCap({
        Player = self.Player,
        Unit = unit
    })

    local reachedUpgrade = currentUpgrade

    for upgrade = currentUpgrade + 1, targetUpgrade do
        if not unit:HasUpgrade(upgrade) then
            break
        end
        if upgradeCap and totalUpgrades >= upgradeCap then
            self.PlayerClass:SendWarning(`You reached max total upgrades due to Upgrade Cap Modifier!`)
            self:DisableAllUnitAutoUpgrade()
            break
        end

        local upgradeCost = unit:GetUpgradeCost(upgrade)
        if not upgradeCost or not self:HasSufficientYen(upgradeCost) then
            break
        end

        self:RemoveYen(upgradeCost)
        unit:UpgradeTo(upgrade)
        self:IncrementTotalUpgrades(unit)

        reachedUpgrade = upgrade
        totalUpgrades = self:GetTotalUpgradeCount()
    end

    if reachedUpgrade == currentUpgrade then
        return
    end

    local soundPosition = unit:GetCFrame().Position
    self.PlayerClass:PlaySound(SoundService.SFX.Mechanics.UpgradeUnit, soundPosition)
    return true
end

function GamePlayerClass.IsUnitSellable(self: Class, gameUnitId: any): (boolean, string)
    local unit = self.GameUnits[gameUnitId] or self.GamePhantoms[gameUnitId]
    if not unit then
        return false
    end
    if unit:IsLocked() then
        return false, `This unit is locked!`
    end
    if not unit:IsSellable() then
        return false, `This unit is not sellable!`
    end
    return true
end

function GamePlayerClass.SellUnit(self: Class, gameUnitId: any, isMassSell: boolean?, ignoreSellable: boolean?): boolean
    if self.GameClass.UnitActionsLocked then
        return
    end
    if not ignoreSellable then
        local isAllowed, reason = self:IsUnitSellable(gameUnitId)
        if not isAllowed then
            if reason and not isMassSell then
                self.PlayerClass:SendWarning(reason)
            end
            return false
        end
    end

    local unit = self.GameUnits[gameUnitId] or self.GamePhantoms[gameUnitId]
    if not unit then
        return false
    end
    local sellValue = unit:GetSellValue()
    local soundPosition = unit:GetCFrame().Position
    unit:Destroy()

    self.PlayerClass:PlaySound(SoundService.SFX.Mechanics.SellUnit, soundPosition)
    self:AddYen(sellValue)
    return true
end

function GamePlayerClass.SellAllUnits(self: Class)
    local unitsToSell = {}

    for gameUnitId in self.GameUnits do
        table.insert(unitsToSell, gameUnitId)
    end
    for gameUnitId in self.GamePhantoms do
        table.insert(unitsToSell, gameUnitId)
    end

    local totalSellValue = 0
    local soundPosition

    for _, gameUnitId in unitsToSell do
        if not self:IsUnitSellable(gameUnitId) then
            continue
        end

        local unit = self.GameUnits[gameUnitId] or self.GamePhantoms[gameUnitId]
        if not unit then
            continue
        end

        totalSellValue += unit:GetSellValue()
        soundPosition = soundPosition or unit:GetCFrame().Position
        unit:Destroy()
    end

    if not soundPosition then
        return
    end

    self.PlayerClass:PlaySound(SoundService.SFX.Mechanics.SellUnit, soundPosition)
    if totalSellValue > 0 then
        self:AddYen(totalSellValue)
    end
end

function GamePlayerClass.ToggleUnitLock(self: Class, gameUnitId: string, state: boolean?)
    local allUnits = self:GetUnits(true)
    local unit = allUnits[gameUnitId]
    if not unit then
        return
    end

    local currentState = unit:IsLocked()
    local newState = state or not currentState
    unit:SetLock(newState)
end

function GamePlayerClass.ChangeUnitPriority(self: Class, gameUnitId: any, priority: unknown)
    local unit = self.GameUnits[gameUnitId] or self.GamePhantoms[gameUnitId]
    if not unit then
        return
    end

    unit:ChangeTargetPriority(priority)
end

function GamePlayerClass.IsAutoPlayAllowed(self: Class): boolean
    local gameClass = self.GameClass
    local parameters = gameClass:GetParameters()
    return AutoPlayUtils:IsGamemodeAllowed(parameters.Gamemode)
end

function GamePlayerClass.IsAutoPlayEnabled(self: Class): boolean
    return self:IsAutoPlayAllowed() and self.Replica.Data.AutoPlayEnabled == true
end

function GamePlayerClass.SetAutoPlayEnabled(self: Class, isEnabled: boolean)
    if isEnabled and not self:IsAutoPlayAllowed() then
        self.PlayerClass:SendWarning("Auto Play is not available!")
        return
    end

    self.Replica:Set({ "AutoPlayEnabled" }, isEnabled)

    if isEnabled then
        self:ScheduleAutoPass()
    end
end

function GamePlayerClass.GetAutoPlayData(self: Class): {}
    return AutoPlayUtils:NormalizeData(self.PlayerClass:Get({ "AutoPlayData" }))
end

function GamePlayerClass.GetAutoPlayPreset(self: Class): {}?
    local autoPlayData = self:GetAutoPlayData()
    return autoPlayData.Presets[autoPlayData.SelectedPresetIndex]
end

function GamePlayerClass.IsAutoPlaySequentialUpgrade(self: Class): boolean
    if not self:IsAutoPlayEnabled() then
        return false
    end

    local preset = self:GetAutoPlayPreset()
    return preset and preset.UpgradeMode == "Sequential" or false
end

function GamePlayerClass.GetAutoPlaySlotPlacementLimit(self: Class, unitData: Types.UnitData, slotData: {}): number?
    local placementLimit = tonumber(slotData.PlacementLimit)
    if not placementLimit then
        return
    end

    local unitName = unitData.Asset
    local unitInfo = Information:GetAsset(unitName)
    assert(unitInfo, `Unit info not found for unit: {unitName}`)

    local isTraitless = self.GameClass.GameModifiers:Get("Traitless")
    local trait = isTraitless and "" or unitData.Trait
    local traitInfo = Information.Traits:GetTraitInfo(trait) or {}

    local unitPlacementLimit = unitInfo.PlacementLimit
    local traitPlacementLimit = traitInfo.PlacementLimit or unitPlacementLimit
    local maxPlacementLimit = math.min(unitPlacementLimit, traitPlacementLimit)

    if placementLimit <= -1 then
        return maxPlacementLimit
    end
    return math.clamp(math.floor(placementLimit), 1, maxPlacementLimit)
end

function GamePlayerClass.GetAutoPlaySlotMaxUpgrade(self: Class, unitData: Types.UnitData, slotData: {}): number?
    local maxUpgrade = tonumber(slotData.MaxUpgrade)
    if not maxUpgrade then
        return
    end

    local unitInfo = Information:GetAsset(unitData.Asset)
    local upgradeInfo = unitInfo and unitInfo.UpgradeInfo or {}
    local unitMaxUpgrade = #upgradeInfo

    if unitMaxUpgrade < 1 then
        return
    end

    if maxUpgrade <= -1 then
        return unitMaxUpgrade
    end
    return math.clamp(math.floor(maxUpgrade), 1, unitMaxUpgrade)
end

function GamePlayerClass.IsAutoPlaySlotWaveAllowed(self: Class, slotData: {}): boolean
    local currentWave = self.GameClass:GetWave() or 0
    local minWave = tonumber(slotData.MinWave)
    local maxWave = tonumber(slotData.MaxWave)

    if minWave and minWave > -1 and currentWave < minWave then
        return false
    end
    if maxWave and maxWave > -1 and currentWave > maxWave then
        return false
    end
    return true
end

function GamePlayerClass.ApplyAutoPlaySlotSettings(self: Class, unit: UnitClass.Class, slotData: {})
    local targeting = slotData.Targeting
    if typeof(targeting) == "string" and table.find(unit:GetAllowedTargetPriorities(), targeting) then
        unit:SetTargetPriority(targeting)
    end

    if slotData.AutoAbilities == false then
        self:ClearAutoAbilities(unit.ID)
    end
end

function GamePlayerClass.GetAutoPlayPlacementCFrame(
    self: Class,
    unitData: Types.UnitData,
    unitId: Types.UnitID?,
    preset: {},
    slotData: {}?
): CFrame?
    local mapClass = self.GameClass.MapClass
    local map = mapClass:GetMap()
    local parameters = mapClass:GetParameters()
    local mapKey = AutoPlayUtils:GetMapKey(parameters, mapClass:GetSpawnPartName()) or mapClass:GetMapID()
    local zones = AutoPlayUtils:GetSlotZones(slotData, mapKey)
    local unitName = unitData.Asset
    local halfHeight = UnitUtils:GetUnitBoundingBoxSize(unitName).Y / 2

    local function tryZone(anchorCFrame: CFrame?, minRadius: number, maxRadius: number): CFrame?
        if not anchorCFrame then
            return
        end

        for _ = 1, AutoPlayUtils.PlacementAttempts do
            local placementCFrame = AutoPlayUtils:GetRandomPlacementCFrame(
                anchorCFrame,
                minRadius,
                maxRadius,
                halfHeight,
                map,
                self.AutoPlayRandom
            )
            if self:CanPlaceUnit(unitData, unitId, placementCFrame) then
                return placementCFrame
            end
        end
    end

    if #zones > 0 then
        -- Spread successive copies across the configured zones. A blocked zone may use
        -- another configured zone, but never silently falls back to the shared area.
        local placementCount = self:GetUnitPlacementCount(unitName)
        for offset = 0, #zones - 1 do
            local zone = zones[(placementCount + offset) % #zones + 1]
            local anchor = AutoPlayUtils:GetAnchorCFrameFromPosition(zone, map)
            local placement = tryZone(anchor, 0, zone.Radius)
            if placement then
                return placement
            end
        end
        return
    end

    local isFarm = UnitUtils:IsUnitNameFarm(unitName)
    local minRadius = if isFarm then preset.NonFarmUnitRange else 0
    local maxRadius = if isFarm then preset.FarmUnitRange else preset.NonFarmUnitRange
    return tryZone(AutoPlayUtils:GetAnchorCFrame(mapClass, preset), minRadius, maxRadius)
end

function GamePlayerClass.TryAutoPlayPlacement(self: Class)
    if self.AutoPlaying then
        return
    end
    if not self:IsAutoPlayEnabled() then
        return
    end
    if not self.GameClass:IsActive() then
        return
    end

    local preset = self:GetAutoPlayPreset()
    if not preset then
        return
    end

    local gamemode = self.GameClass:GetParameters().Gamemode
    local maxWave = self.GameClass:GetMaxWave()
    local skipFarmPlacement = self.PlayerClass:GetSettingValue("AutoSellFarmsOnLastWave")
        and gamemode ~= "Expedition"
        and maxWave
        and self.GameClass:GetWave() >= maxWave

    local ID = math.random(0, 99999)
    self.AutoPlaying = true
    self.AutoPlayID = ID
    task.delay(0.25, function()
        if self.AutoPlayID == ID and self.AutoPlaying then
            self.AutoPlaying = false
        end
    end)

    local success, result = pcall(function()
        for slotIndex = 1, self.HotbarClass:GetMaxSlots() do
            if self.LockedSlots[slotIndex] then
                continue
            end
            self.LockedSlots[slotIndex] = true

            local ok, err = pcall(function()
                local slotKey = tostring(slotIndex)
                local slotData = preset.Slots[slotKey] or AutoPlayUtils:GetDefaultSlot(slotIndex)

                if not slotData.Enabled then
                    return
                end
                if not self:IsAutoPlaySlotWaveAllowed(slotData) then
                    return
                end

                local unitData = self.HotbarClass:GetAssetDataFromSlotIndex(slotIndex)
                local unitId = self.HotbarClass:GetAssetIDFromSlotIndex(slotIndex)

                if not unitData or not unitData.Asset then
                    return
                end

                local unitName = unitData.Asset
                if Information:GetAssetType(unitName) ~= "Unit" then
                    return
                end
                if skipFarmPlacement and UnitUtils:IsUnitNameFarm(unitName) then
                    return
                end
                if not self:IsPlacementLimitAllowed(unitName, unitData) then
                    return
                end

                local placementLimit = self:GetAutoPlaySlotPlacementLimit(unitData, slotData)
                if placementLimit and self:GetUnitPlacementCount(unitName) >= placementLimit then
                    return
                end

                local placementCost = self:GetPlacementCost(unitData)
                if not self:HasSufficientYen(placementCost) then
                    return
                end

                local placementCFrame = self:GetAutoPlayPlacementCFrame(unitData, unitId, preset, slotData)
                if not placementCFrame then
                    return
                end
                if
                    self.GameClass.CanPlayerPlaceUnit
                    and not self.GameClass:CanPlayerPlaceUnit(self.Player, unitData, unitId, placementCFrame, true)
                then
                    return
                end
                local maxUpgrade = self:GetAutoPlaySlotMaxUpgrade(unitData, slotData)
                local placedUnit = self:PlaceUnit(unitData, unitId, placementCFrame, false, false, {
                    AutoAbilities = slotData.AutoAbilities,
                    AutoAbilityStartWave = slotData.AutoAbilityStartWave,
                    AutoUpgradeDisabled = slotData.AutoUpgrade ~= true,
                    AutoUpgradeMaxUpgrade = maxUpgrade
                })

                if placedUnit then
                    self:ApplyAutoPlaySlotSettings(placedUnit, slotData)
                end
                if placedUnit and slotData.AutoUpgrade then
                    self:ChangeUnitAutoUpgradePriority(placedUnit.ID, slotData.AutoUpgradePriority)
                end
            end)

            self.LockedSlots[slotIndex] = nil
            if not ok then
                warn(err)
            end
        end
    end)

    if not success then
        warn(result)
    end

    self.AutoPlaying = false
end

function GamePlayerClass.GetAutoUpgradePriorities(self: Class): { [string]: number }
    return self.Replica.Data.AutoUpgradePriorities
end

function GamePlayerClass.GetAutoUpgradePriority(self: Class, gameUnitId: string): number?
    local autoUpgradePriorities = self:GetAutoUpgradePriorities()
    return autoUpgradePriorities[gameUnitId]
end

function GamePlayerClass.ChangeUnitAutoUpgradePriority(self: Class, gameUnitId: any, priority: any?)
    local unit = self.GameUnits[gameUnitId] or self.GamePhantoms[gameUnitId]
    if not unit then
        return
    end

    local autoUpgradePriorities = self:GetAutoUpgradePriorities()
    local currentPriority = autoUpgradePriorities[gameUnitId] or 0
    local targetPriority = priority or currentPriority + 1

    assert(Utils:VerifyNumber(targetPriority, 1, 7, true), `Invalid targetPriority {targetPriority}`)

    if targetPriority <= 6 and unit:IsUpgradeable() then
        self.Replica:Set({ "AutoUpgradePriorities", gameUnitId }, targetPriority)
        self:ScheduleAutoPass()
    else
        self.Replica:Set({ "AutoUpgradePriorities", gameUnitId }, nil)
        self.AutoUpgradeLimits[gameUnitId] = nil
    end
end

function GamePlayerClass.DisableUnitAutoUpgrade(self: Class, gameUnitId: any)
    local unit = self.GameUnits[gameUnitId] or self.GamePhantoms[gameUnitId]
    if not unit then
        return
    end

    self.Replica:Set({ "AutoUpgradePriorities", gameUnitId }, nil)
    self.AutoUpgradeLimits[gameUnitId] = nil
end

function GamePlayerClass.DisableAllUnitAutoUpgrade(self: Class)
    self.Replica:Set({ "AutoUpgradePriorities" }, {})
    table.clear(self.AutoUpgradeLimits)
end

function GamePlayerClass.SetUnitAutoUpgradePaused(self: Class, isPaused: boolean)
    self.Replica:Set({ "AutoUpgradePaused" }, isPaused)

    if not isPaused then
        self:TryAutoUpgrade()
    end
end

function GamePlayerClass.SetUnitPhantomPlacementPaused(self: Class, isPaused: boolean)
    self.Replica:Set({ "PhantomPlacementPaused" }, isPaused)

    if not isPaused then
        self:TryAutoPlacement()
    end
end

function GamePlayerClass.IsUnitAutoUpgradePaused(self: Class)
    return self.Replica.Data.AutoUpgradePaused
end

function GamePlayerClass.IsUnitPhantomPlacementPaused(self: Class)
    return self.Replica.Data.PhantomPlacementPaused
end

function GamePlayerClass.TryAutoPlacement(self: Class)
    if self.GameClass.UnitActionsLocked then
        return
    end
    if self:IsUnitPhantomPlacementPaused() then
        return
    end
    if not self.GameClass:IsActive() then
        return
    end

    local phantomIds = {}
    local isStrict = self.PlayerClass:GetSettingValue("StrictPhantomPlacement")
    self.AutoPlacing = true

    for phantomId in self.GamePhantoms do
        table.insert(phantomIds, phantomId)
    end

    table.sort(phantomIds, function(a, b)
        local phantomA = self.GamePhantoms[a]
        local phantomB = self.GamePhantoms[b]
        if not phantomB then
            return
        end

        local phantomAPlacedAt = phantomA:GetTimePlaced()
        local phantomBPlacedAt = phantomB:GetTimePlaced()
        return phantomAPlacedAt < phantomBPlacedAt
    end)

    for _, phantomId in phantomIds do
        local phantom = self.GamePhantoms[phantomId]
        local unitData = phantom:GetUnitData()

        local placementCost = self:GetPlacementCost(unitData)
        local hasSufficientYen = self:HasSufficientYen(placementCost)

        if isStrict and not hasSufficientYen then
            break
        end

        if not hasSufficientYen then
            continue
        end

        local unitId = phantom:GetUnitID()
        local placementCFrame = phantom:GetCFrame()
        local targetPriority = phantom:GetTargetPriority()
        local autoUpgradePriority = self:GetAutoUpgradePriority(phantomId)
        local autoUpgradeMaxUpgrade = self.AutoUpgradeLimits[phantomId]
        self.Replica:Set({ "AutoUpgradePriorities", phantomId }, nil)
        self.AutoUpgradeLimits[phantomId] = nil
        phantom:Destroy()

        local placedUnit: UnitClass.Class? = self:PlaceUnit(unitData, unitId, placementCFrame, true, nil, {
            AutoUpgradeDisabled = autoUpgradePriority == nil,
            AutoUpgradeMaxUpgrade = autoUpgradeMaxUpgrade
        })
        if placedUnit then
            placedUnit:SetTargetPriority(targetPriority)
            Nodes.PHANTOM_UNIT_PLACED:FireClient(self.Player, phantomId, placedUnit.ID)

            if autoUpgradePriority then
                self:ChangeUnitAutoUpgradePriority(placedUnit.ID, autoUpgradePriority)
            end
        end
    end

    self.AutoPlacing = false
end

function GamePlayerClass.GetAutoUpgradeUnits(self: Class)
    local autoUpgradePriorities = self:GetAutoUpgradePriorities()
    local unitsByPriority = {}
    local toRemove = {}

    for priorityIndex = 1, 6 do
        unitsByPriority[priorityIndex] = {}
    end

    for gameUnitId, priority in autoUpgradePriorities do
        table.insert(unitsByPriority[priority], gameUnitId)
    end

    for priority, unitList in unitsByPriority do
        table.sort(unitList, function(a, b)
            local unitA = self.GameUnits[a]
            local unitB = self.GameUnits[b]

            if not unitA or not unitB then
                return false
            end

            local isFarmA = unitA:IsFarm()
            local isFarmB = unitB:IsFarm()

            if isFarmA ~= isFarmB then
                return isFarmA and not isFarmB
            end

            return false
        end)
    end

    return unitsByPriority
end

function GamePlayerClass.GetAutoUpgradeTargetUpgrade(self: Class, gameUnitID: any, unit: UnitClass.Class): number
    local maxUpgrade = unit:GetMaxUpgrade()
    local autoUpgradeLimit = self.AutoUpgradeLimits[gameUnitID]

    if autoUpgradeLimit then
        return math.min(maxUpgrade, autoUpgradeLimit)
    end
    return maxUpgrade
end

function GamePlayerClass.AutoUpgradeToMax(self: Class, gameUnitID: string)
    local unit = self.GameUnits[gameUnitID]
    if not unit then
        return
    end

    local maxUpgrade = self:GetAutoUpgradeTargetUpgrade(gameUnitID, unit)
    self:UpgradeUnit(gameUnitID, maxUpgrade)

    if unit:GetUpgrade() >= maxUpgrade or not unit:HasUpgrade() then
        self:DisableUnitAutoUpgrade(gameUnitID)
    end
end

function GamePlayerClass.ScheduleAutoPass(self: Class)
    if self.AutoPassScheduled then
        return
    end
    self.AutoPassScheduled = true

    task.defer(function()
        if not next(self) then
            return
        end
        self.AutoPassScheduled = false

        if not self.AutoPlacing and next(self.GamePhantoms) then
            self:TryAutoPlacement()
        end
        if not self.AutoPlaying and self:IsAutoPlayEnabled() then
            self:TryAutoPlayPlacement()
        end
        if not self.AutoUpgrading and next(self:GetAutoUpgradePriorities()) then
            self:TryAutoUpgrade()
        end
    end)
end

function GamePlayerClass.TryAutoUpgrade(self: Class)
    if self.GameClass.UnitActionsLocked then
        return
    end
    if self:IsUnitAutoUpgradePaused() then
        return
    end

    if
        self.PlayerClass:GetSettingValue("PrioritizePhantomPlacement")
        and self.GamePhantoms
        and next(self.GamePhantoms)
    then
        return
    end

    local unitsByPriority = self:GetAutoUpgradeUnits()
    local totalUnitCount = {}
    local isStrictAutoUpgrade = self.PlayerClass:GetSettingValue("StrictAutoUpgrade")
        or self:IsAutoPlaySequentialUpgrade()
    self.AutoUpgrading = true

    for priorityIndex, gameUnitIDs in unitsByPriority do
        totalUnitCount[priorityIndex] = #unitsByPriority[priorityIndex]

        for _, gameUnitID in gameUnitIDs do
            if self.GamePhantoms[gameUnitID] then
                continue
            end

            local unit = self.GameUnits[gameUnitID]
            -- About to be swapped out by a passive (Aizen's Everpresent Deception):
            -- upgrades on it would be lost. Left enabled so auto-upgrade resumes if the
            -- swap falls through
            if unit and unit:GetMetaValue("PendingReplacement") then
                continue
            end
            if not unit or not unit:IsUpgradeable() or not unit:HasUpgrade() then
                self:DisableUnitAutoUpgrade(gameUnitID)
                totalUnitCount[priorityIndex] -= 1
                continue
            end

            local maxUpgrade = self:GetAutoUpgradeTargetUpgrade(gameUnitID, unit)
            if unit:GetUpgrade() >= maxUpgrade then
                self:DisableUnitAutoUpgrade(gameUnitID)
                totalUnitCount[priorityIndex] -= 1
                continue
            end

            if self:GetYen() >= unit:GetUpgradeCost() then
                self:AutoUpgradeToMax(gameUnitID)
            end
        end

        if totalUnitCount[priorityIndex] > 0 and isStrictAutoUpgrade then
            break
        end
    end

    self.AutoUpgrading = false
    table.clear(totalUnitCount)
end

function GamePlayerClass.ToggleUnitVFX(self: Class, gameUnitId: any)
    local unit = nil
    for _, gamePlayer in self.GameClass.GamePlayers do
        local playerUnits = { gamePlayer.GameUnits, gamePlayer.GamePhantoms, gamePlayer.GameClones }
        for _, category in playerUnits do
            if category[gameUnitId] then
                unit = category[gameUnitId]
                break
            end
        end
    end

    if not unit then
        return
    end
    local unitName = unit:GetUnitName()
    self.PlayerClass:ToggleUnitVFXVisibility(unitName)
end

-- // Abilities
function GamePlayerClass.GetAutoAbilities(self: Class)
    return self.Replica.Data.AutoAbilities
end

function GamePlayerClass.GetAutoAbilityOverride(self: Class, gameUnitId: string): boolean?
    return self.AutoAbilityOverrides[gameUnitId]
end

function GamePlayerClass.IsAutoAbilityAllowed(self: Class, gameUnitId: string, abilityName: string): boolean
    local unitClass = self.GameUnits[gameUnitId]
    if not unitClass then
        return false
    end

    local abilityInfo = Information.Abilities:GetInfo(abilityName)
    if not abilityInfo or not abilityInfo.AutoUseAllowed then
        return false
    end

    return true
end

function GamePlayerClass.ToggleAutoAbility(self: Class, gameUnitId: string, abilityName: string, forcedState: boolean?)
    if not self:IsAutoAbilityAllowed(gameUnitId, abilityName) then
        return
    end

    local unitAbilities = self:GetAutoAbilities()[gameUnitId]
    local prevState = self:HasAutoAbility(gameUnitId, abilityName)
    local newState = if forcedState ~= nil then forcedState else not prevState
    if newState == prevState then
        return
    end

    if newState then
        if not unitAbilities then
            self.Replica:Set({ "AutoAbilities", gameUnitId }, {})
        end
        self.Replica:Set({ "AutoAbilities", gameUnitId, abilityName }, true)
        self:TryAutoAbilities(gameUnitId, abilityName)
    else
        self.Replica:Set({ "AutoAbilities", gameUnitId, abilityName }, nil)
        if unitAbilities and not next(unitAbilities) then
            self.Replica:Set({ "AutoAbilities", gameUnitId }, nil)
        end
    end
end

function GamePlayerClass.ClearAutoAbilities(self: Class, gameUnitId: string)
    local autoAbilities = self:GetAutoAbilities()
    if not autoAbilities[gameUnitId] then
        return
    end
    self.Replica:Set({ "AutoAbilities", gameUnitId }, nil)
end

function GamePlayerClass.HasAutoAbility(self: Class, gameUnitId: string, abilityName: string): boolean
    local unitAbilities = self:GetAutoAbilities()[gameUnitId]
    return unitAbilities ~= nil and unitAbilities[abilityName] == true
end

function GamePlayerClass.IsAutoAbilityStartWaveReached(self: Class, gameUnitId: string): boolean
    local startWave = self.AutoAbilityStartWaves[gameUnitId]
    if not startWave or startWave <= -1 then
        return true
    end
    return (self.GameClass:GetWave() or 0) >= startWave
end

function GamePlayerClass.TryAutoAbilities(self: Class, gameUnitId: string, abilityName: string)
    if not self.GameUnits[gameUnitId] then
        return
    end
    if not self:HasAutoAbility(gameUnitId, abilityName) then
        return
    end
    if not self:IsAutoAbilityStartWaveReached(gameUnitId) then
        return
    end

    self:ActivateUnitAbility(gameUnitId, abilityName, true)
end

function GamePlayerClass.ActivateUnitAbility(self: Class, gameUnitId: string, abilityName: string, autoUsed: boolean?)
    if self.GameClass.UnitActionsLocked then
        return
    end
    if self.GamePhantoms[gameUnitId] then
        return
    end
    local unit: UnitClass.Class = self.GameUnits[gameUnitId]
    assert(unit, `{self.Name} tried to use ability of unit they don't own`)

    task.spawn(unit.ActivateAbility, unit, abilityName, autoUsed)
    return true
end

-- // Dropped Rewards Dropped rewards are immediately added to player's inventory,
-- regardless of game win or loss.

-- Returns all of the player's reward drops during this game.
function GamePlayerClass.GetDroppedRewards(self: Class): { Types.RewardEntry }
    return self.Replica.Data.DroppedRewards or {}
end

-- Returns and clears all of the player's reward drops during this game.
function GamePlayerClass.ClearDroppedRewards(self: Class): { Types.RewardEntry }
    local droppedRewards = self:GetDroppedRewards()
    self.Replica:Set({ "DroppedRewards" }, {})
    return droppedRewards
end

-- Rewards the passed RewardEntry (ignoring chance), immediately adding it to the player's
-- inventory and DroppedRewards table.
function GamePlayerClass.AddRewardDrop(self: Class, rewardEntry: Types.RewardEntry, source: Types.RewardSource?)
    if rewardEntry.Asset == "Yen" then
        self:AddYen(rewardEntry.Amount)
    end

    local assetIds, dataEntries = self.PlayerClass:AddRewardEntry(rewardEntry, nil, source)
    for _, assetData in dataEntries do
        self.Replica:TableInsert({ "DroppedRewards" }, assetData)
    end
end

-- Rewards the passed RewardEntries (ignoring chance), immediately adding it to the
-- player's inventory and DroppedRewards table.
function GamePlayerClass.AddRewardDrops(self: Class, rewardEntries: { Types.RewardEntry })
    for _, rewardEntry in rewardEntries do
        self:AddRewardDrop(rewardEntry)
    end
end

-- Rolls the passed RewardEntry, immediately adding it to the player's inventory and
-- DroppedRewards table if succeeded.
function GamePlayerClass.TryRewardDrop(self: Class, rewardEntry: Types.RewardEntry, stageInfo: {}?)
    local _, dataEntries = self.PlayerClass:TryRewardEntry(rewardEntry, stageInfo)
    for _, assetData in dataEntries do
        self.Replica:TableInsert({ "DroppedRewards" }, assetData)
    end
end

-- Rolls the passed RewardEntries, immediately adding it to the player's inventory and
-- DroppedRewards table if succeeded.
function GamePlayerClass.TryRewardDrops(self: Class, rewardEntries: { Types.RewardEntry }, stageInfo: {}?)
    for _, rewardEntry in rewardEntries do
        self:TryRewardDrop(rewardEntry, stageInfo)
    end
end

-- // Win Rewards Win rewards are stored and only added to player's inventory when the
-- game is won.

-- Returns all of the player's win reward drops during this game.
function GamePlayerClass.GetWinRewards(self: Class): { Types.RewardEntry }
    return self.Replica.Data.WinRewards or {}
end

-- Returns and clears all of the player's win reward drops during this game.
function GamePlayerClass.ClearWinRewards(self: Class): { Types.RewardEntry }
    local winRewards = self:GetWinRewards()
    self.Replica:Set({ "WinRewards" }, {})
    return winRewards
end

-- Gives all of the player's win reward drops, then clears the WinRewards table.
function GamePlayerClass.GiveWinRewards(self: Class, source: Types.RewardSource): { Types.RewardEntry }
    local winRewards = self:ClearWinRewards()
    local assetIds, dataEntries = self.PlayerClass:AddRewardEntries(winRewards, nil, nil, nil, source)
    return dataEntries
end

-- Rewards the passed RewardEntry (ignoring chance), immediately adding it to the player's
-- WinRewards table.
function GamePlayerClass.AddWinRewardDrop(self: Class, rewardEntry: Types.RewardEntry)
    local rewardAmount = self.PlayerClass:RollRewardAmount(rewardEntry)
    if rewardEntry.Amount ~= rewardAmount then
        rewardEntry = TableUtils.Copy(rewardEntry, true)
        rewardEntry.Amount = rewardAmount
    end
    self.Replica:TableInsert({ "WinRewards" }, rewardEntry)
end

-- Rewards the passed RewardEntries (ignoring chance), immediately adding it to the
-- player's WinRewards table.
function GamePlayerClass.AddWinRewardDrops(self: Class, rewardEntries: { Types.RewardEntry })
    for _, rewardEntry in rewardEntries do
        self:AddWinRewardDrop(rewardEntry)
    end
end

-- Rolls the passed RewardEntry, adding it to the player's WinRewards table if succeeded.
function GamePlayerClass.TryWinRewardDrop(self: Class, rewardEntry: Types.RewardEntry)
    local rolledReward = self.PlayerClass:RollRewardEntry(rewardEntry)
    if rolledReward then
        self.Replica:TableInsert({ "WinRewards" }, rolledReward)
    end
end

-- Rolls the passed RewardEntries, adding it to the player's WinRewards table if
-- succeeded.
function GamePlayerClass.TryWinRewardDrops(self: Class, rewardEntries: { Types.RewardEntry })
    for _, rewardEntry in rewardEntries do
        self:TryWinRewardDrop(rewardEntry)
    end
end

function GamePlayerClass.RestoreAutoRejoinData(self: Class, playerData: {})
    if typeof(playerData) ~= "table" then
        return
    end

    self.SessionRewards:Restore(playerData.SessionRewards)

    if typeof(playerData.AutoPlayEnabled) == "boolean" then
        self.Replica:Set({ "AutoPlayEnabled" }, playerData.AutoPlayEnabled and self:IsAutoPlayAllowed())
    end
    if typeof(playerData.DroppedRewards) == "table" then
        self.Replica:Set({ "DroppedRewards" }, TableUtils.Copy(playerData.DroppedRewards, true))
    end
    if typeof(playerData.WinRewards) == "table" then
        self.Replica:Set({ "WinRewards" }, TableUtils.Copy(playerData.WinRewards, true))
    end
    if typeof(playerData.GamePlayerStats) == "table" then
        for stat, value in playerData.GamePlayerStats do
            self.GamePlayerStats[stat] = if typeof(value) == "table" then TableUtils.Copy(value, true) else value
        end
        self:RefreshStarMissionStats()
    end
    if typeof(playerData.ReplicaStats) == "table" then
        for stat, value in playerData.ReplicaStats do
            if typeof(stat) ~= "string" then
                continue
            end
            if typeof(value) ~= "number" then
                continue
            end

            self.Replica:Set({ stat }, value)
        end
    end
end

function GamePlayerClass.Reset(self: Class, newParameters: Parameters?)
    for gameUnitId, gameUnit in self.GameUnits do
        gameUnit:Destroy()
    end
    for gamePhantonId, gamePhantom in self.GamePhantoms do
        gamePhantom:Destroy()
    end
    for gameCloneId, gameClone in self.GameClones do
        if not gameClone or not next(gameClone) then
            continue
        end
        gameClone:Destroy()
    end

    self.Replica:SetValues({}, {
        Yen = newParameters and newParameters.StartingYen,
        PlacementCounts = {},
        LockedUnits = {},

        TotalYenGained = 0,
        TotalUnitsPlaced = 0,
        TotalFarmsPlaced = 0,

        TotalKills = 0,
        TotalTakedowns = 0,
        TotalDamage = 0
    })
    self:ResetGamePlayerStats()
    self:ClearWinRewards()
    self.HotbarClass.Maid.Selection = nil
    self.AutoPlaying = false
end

-- // Requests
function GamePlayerClass.Request_PlaceGameUnit(self: Class, slotIndex: number, placementCFrame: CFrame?)
    assert(self.HotbarClass.IsSlotIndexValid(slotIndex), `invalid slotIndex {slotIndex}`)

    if self.LockedSlots[slotIndex] then
        return
    end
    self.LockedSlots[slotIndex] = true

    local unitData = self.HotbarClass:GetAssetDataFromSlotIndex(slotIndex)
    local unitId = self.HotbarClass:GetAssetIDFromSlotIndex(slotIndex)

    local success, err = pcall(self.TryPlaceUnit, self, unitData, unitId, placementCFrame)
    self.LockedSlots[slotIndex] = nil
    if not success then
        warn(err)
    end
end

function GamePlayerClass.Request_PlaceGamePhantom(self: Class, slotIndex: number, placementCFrame: CFrame?)
    assert(self.HotbarClass.IsSlotIndexValid(slotIndex), `invalid slotIndex {slotIndex}`)

    local unitData = self.HotbarClass:GetAssetDataFromSlotIndex(slotIndex)
    local unitId = self.HotbarClass:GetAssetIDFromSlotIndex(slotIndex)

    self:TryPlacePhantom(unitData, unitId, placementCFrame)
end

function GamePlayerClass.Request_ActivateUnitAbility(self: Class, gameUnitId: string, abilityName: string)
    assert(typeof(gameUnitId) == "string", `invalid gameUnitId {gameUnitId}`)
    assert(typeof(abilityName) == "string", `invalid abilityName {abilityName}`)
    self:ActivateUnitAbility(gameUnitId, abilityName)
end

function GamePlayerClass.Request_ToggleAutoAbility(self: Class, gameUnitId: string, abilityName: string)
    assert(typeof(gameUnitId) == "string", `invalid gameUnitId {gameUnitId}`)
    assert(typeof(abilityName) == "string", `invalid abilityName {abilityName}`)
    self:ToggleAutoAbility(gameUnitId, abilityName)
end

function GamePlayerClass.Request_UpgradeGameUnit(self: Class, gameUnitId: string, targetUpgrade: number?)
    self:UpgradeUnit(gameUnitId, targetUpgrade)
end

function GamePlayerClass.Request_ToggleUnitLock(self: Class, gameUnitId: string, state: boolean?)
    self:ToggleUnitLock(gameUnitId, state)
end

function GamePlayerClass.Request_SellGameUnit(self: Class, gameUnitId: string)
    self:SellUnit(gameUnitId)
end

function GamePlayerClass.Request_SellAllGameUnits(self: Class)
    self:SellAllUnits()
end

function GamePlayerClass.Request_ChangeGameUnitPriority(self: Class, gameUnitId: string, priority: unknown)
    self:ChangeUnitPriority(gameUnitId, priority)
end

function GamePlayerClass.Request_ChangeGameUnitAutoUpgradePriority(self: Class, gameUnitId: string, priority: any?)
    self:ChangeUnitAutoUpgradePriority(gameUnitId, priority)
end

function GamePlayerClass.Request_DisableGameUnitAutoUpgrade(self: Class, gameUnitId: string)
    self:DisableUnitAutoUpgrade(gameUnitId)
end

function GamePlayerClass.Request_SetUnitMode(self: Class, gameUnitId: string, modeName: unknown, optionName: unknown)
    assert(typeof(gameUnitId) == "string", `invalid gameUnitId {gameUnitId}`)
    assert(typeof(modeName) == "string", `invalid modeName {modeName}`)
    assert(typeof(optionName) == "string", `invalid optionName {optionName}`)
    if self.GameClass.UnitActionsLocked then
        return
    end

    local unit = self.GameUnits[gameUnitId]
    if not unit then
        return
    end

    local _, reason = unit:SetMode(modeName, optionName)
    if reason then
        self.PlayerClass:SendWarning(reason)
    end
end

function GamePlayerClass.Request_RelocateUnit(self: Class, gameUnitId: string, placementCFrame: CFrame)
    self:TryRelocateUnit(gameUnitId, placementCFrame)
end

function GamePlayerClass.Request_SetUnitAutoUpgradePaused(self: Class, isPaused: unknown)
    assert(typeof(isPaused) == "boolean", `invalid isPaused {isPaused}`)
    self:SetUnitAutoUpgradePaused(isPaused)
end

function GamePlayerClass.Request_SetUnitPhantomPlacementPaused(self: Class, isPaused: unknown)
    assert(typeof(isPaused) == "boolean", `invalid isPaused {isPaused}`)
    self:SetUnitPhantomPlacementPaused(isPaused)
end

function GamePlayerClass.Request_SetAutoPlayEnabled(self: Class, isEnabled: unknown)
    assert(typeof(isEnabled) == "boolean", `invalid isEnabled {isEnabled}`)
    self:SetAutoPlayEnabled(isEnabled)
end

function GamePlayerClass.Request_ToggleUnitVFX(self: Class, gameUnitId: string)
    self:ToggleUnitVFX(gameUnitId)
end

function GamePlayerClass.Destroy(self: Class)
    if self.PlayerClass.SessionRewardTracker == self.SessionRewards then
        self.PlayerClass.SessionRewardTracker = nil
    end
    self.Destroying:Fire()
    self.Maid:Destroy()
    self.Replica:Destroy()
    table.clear(self :: any)
    setmetatable(self :: any, nil)
end

Nodes.GET_GAME_PLAYER:IgnoreClient()
Nodes.GET_GAME_PLAYER:Connect(function(player: Player)
    return activePlayers[player] :: any
end)

return GamePlayerClass
