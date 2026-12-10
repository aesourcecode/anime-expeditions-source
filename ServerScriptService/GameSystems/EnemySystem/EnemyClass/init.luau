local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")

local BuffClass = require(ServerScriptService.GameSystems.BuffSystem.BuffClass)
local EnemyUtils = require(ReplicatedStorage.Shared.EnemyUtils)
local Information = require(ReplicatedStorage.Shared.Information)
local Maid = require("@packages/Maid")
local Nodes = require(ReplicatedStorage.Nodes)
local PlayerClasses = require(ServerStorage.Modules.PlayerClasses)
local ReplicaUtils = require(ReplicatedStorage.Shared.ReplicaUtils)
local Signal = require("@packages/Signal")
local TableUtils = require(ReplicatedStorage.Shared.Utils.Table)
local TimeManager = require(ReplicatedStorage.Shared.TimeManager)
local Types = require(ReplicatedStorage.Shared.Types)
local UnitUtils = require(ReplicatedStorage.Shared.UnitUtils)
local Utils = require(ReplicatedStorage.Shared.Utils)
local ZoneClass = require(ServerScriptService.GameSystems.ZoneSystem.ZoneClass)

local DamageIndicatorBatcher = require(script.DamageIndicatorBatcher)
local EnemyCallbacks = require(script.EnemyCallbacks)
local Mechanics = require(script.Mechanics)
local ModifierFunctions = require(script.ModifierFunctions)
const ResistanceMultiplier = require("@self/ResistanceMultiplier")

local EnemyStream = require(ServerScriptService.GameSystems.EnemySystem.EnemyStream)
local ModifierClass = require(ServerScriptService.GameSystems.EnemySystem.ModifierClass)

local ReplicaService = require("@game/ServerStorage/Modules/ReplicaServerBindings")
local replicaToken = ReplicaService.Token("GameSpawnedEnemy")
local activeEnemies: { [string]: Class } = {}

const SERVER_UPDATE_LIMIT = 1 / 30
const CLIENT_UPDATE_LIMIT = 1 / 5
const DAMAGE_INDICATOR_LIMIT = 1 / 60
const ORDINARY_DAMAGE_TYPE = string.char(0)
-- An ordinary hit that gets its own number instead of merging (MountDamageIndicator)
const SEPARATE_HIT_DAMAGE_TYPE = string.char(0, 1)
const MAX_EXACT_INDICATOR_DAMAGE = 9_007_199_254_740_991

-- Keep the first ordinary damage number immediate, then combine follow-up hits over 100
-- ms. Special damage types retain their individual indicators.
local closingDamageEnemies = {}
local damageIndicatorBatcher = DamageIndicatorBatcher.new(function(enemy, player: Player, amount: number)
    if player.Parent ~= Players then
        return
    end
    EnemyStream:SendIndicator(enemy.Replica, player, ORDINARY_DAMAGE_TYPE, amount)
end, 0.1)

RunService.Heartbeat:Connect(function()
    if next(damageIndicatorBatcher.Pending) then
        damageIndicatorBatcher:Step(os.clock())
    end
end)

-- MountDamageIndicator's MERGE_WINDOW: hits closer together than this share one number
const INDICATOR_MERGE_WINDOW = 0.7
-- Per enemy, each source unit's last attack that showed a number on it
local lastIndicatorAttacks: { [any]: { [string]: { AttackId: string, Time: number } } } = setmetatable({}, {
    __mode = "k"
}) :: any

-- A unit's different attacks get their own numbers (e.g. a follow-up landing with the
-- attack that triggered it); hits from other units still merge
local function isNewAttackFromSameUnit(enemy, damageInfo: Types.DamageInfo): boolean
    local source, attackId = damageInfo.Source, damageInfo.AttackId
    if not source or not attackId then
        return false
    end

    local bySource = lastIndicatorAttacks[enemy]
    if not bySource then
        bySource = {}
        lastIndicatorAttacks[enemy] = bySource
    end

    local now = os.clock()
    local last = bySource[source]
    bySource[source] = { AttackId = attackId, Time = now }
    return last ~= nil and last.AttackId ~= attackId and now - last.Time < INDICATOR_MERGE_WINDOW
end

Players.PlayerRemoving:Connect(function(player: Player)
    damageIndicatorBatcher:RemovePlayer(player)
end)

type UnitClass = any
export type HitboxParams = {
    Radius: number
}

export type PossibleDebuffs = "Speed" | "Damage"

export type Debuff = {
    Name: string,
    Value: number,
    Duration: number?
}

export type EnemyInfo = {
    Name: string?,
    ModelName: string?,
    GameID: string?,
    MapID: string?,

    Untargetable: boolean?,

    SpawnEffect: string?,
    DeadEffect: string?,

    DecayedHealth: number?,
    Health: number?,
    MaxHealth: number?,

    MaxOverhealth: number?,
    Overhealth: number?,
    Shield: number?,

    Scale: number?,
    HealthBarOffset: number?,
    HealthBarScale: number?,
    HealthBarDistance: number?,
    TargetBounds: {
        Radius: number,
        Height: number,
        ModelOffset: Vector3
    }?,
    WalkAnimationSpeed: number?,
    WalkAnimationName: string?,
    YenDropDisabled: boolean?,
    YenDropMulti: number?,

    HostEnemyID: string?,
    Class: string?,
    Speed: number?,
    Type: string?,

    Modifiers: { string }?,
    ModifiersData: { [string]: { any } },

    Batch: {}?,
    IsClone: boolean?,

    Wave: number?,
    PathIndex: number?,
    PathProgress: number?,
    WaypointIndex: number?,
    ForcedCFrame: CFrame?,
    TimeManager: TimeManager.Class?,
    Sandbox: boolean?, -- Ignore Takedowns, Quests, Index

    GameClass: any,
    MapClass: any
}

local DeathAttribution = require(script.DeathAttribution)

local Enemy = {}
Enemy.__index = Enemy

export type Class = typeof(setmetatable(
    {} :: {
        ClassName: string,
        Replica: ReplicaService.Replica,
        GameClass: {},
        MapClass: {},
        TimeManager: TimeManager.Class,

        Alive: boolean,
        Wave: number,
        PathProgress: number,
        LastServerUpdate: number,
        LastClientUpdate: number,

        SpawnInfo: EnemyInfo?,
        Debuffs: { Debuff },
        TakenDamage: {},
        PerformanceFinisher: { Source: Types.UnitID? }?,
        Killer: UnitClass?, -- set on death, before Killed and Takedown fire
        StatusEffects: {},
        AppliedBuffs: {},
        Cooldowns: { [any]: true },
        DelayedTasks: {},
        PredictedDamage: {},
        ModifierResistances: { [string]: number },
        Sandbox: boolean?,
        Hooks: { [string]: (...any) -> ...any },
        LastDamageIndicatorTime: number,
        DisabledBaseDamage: boolean?,
        UntargetableByModifier: boolean?, -- only while untargetable; see MakeUntargetable
        ModifierSuppressions: number, -- holders of SuppressModifiers; replicated as ModifiersSuppressed

        -- Signals
        ResistanceAdded: Signal.Signal<>,
        ResistanceRemoved: Signal.Signal<>,

        BuffApplied: Signal.Signal<>,

        ModifierAdded: Signal.Signal<string>,
        ModifierRemoved: Signal.Signal<string>,
        ModifierHooked: Signal.Signal<ModifierClass.Class>,
        ModifiersSuppressedChanged: Signal.Signal<boolean>,
        Modifiers: { [string]: ModifierClass.Class },

        ReversedStateUpdated: Signal.Signal<>,
        StatusEffectAdded: Signal.Signal<string, number, {}>, -- effectName, count before, effect
        StatusEffectRemoved: Signal.Signal<{}, string, number>,

        ShieldChanged: Signal.Signal<number, number>,
        OverhealthChanged: Signal.Signal<number, number>,
        HealthChanged: Signal.Signal<number, number>,

        ShieldBroken: Signal.Signal<>,
        Damaged: Signal.Signal<Types.DamageInfo, {}>,
        Finished: Signal.Signal<number>,
        Died: Signal.Signal<Types.DamageInfo, { [UnitClass]: true }, { [Player]: true }>,
        Destroyed: Signal.Signal<>,
        Maid: Maid.Class
    },
    Enemy
))

local function Visualize(cframe, size)
    local part = Instance.new("Part", game.Workspace.Terrain)
    part.CFrame = cframe + Vector3.new(0, 2, 0)
    part.Anchored = true
    part.Size = size
    part.Color = Color3.new(1, 0, 0.0156863)
    part.Material = Enum.Material.Neon
    part.CanCollide = false
    game.Debris:AddItem(part, 0.05)
end

function Enemy.CreateReplica(token, enemyInfo)
    return ReplicaService.New({
        Token = token,
        WriteLib = ReplicatedStorage.ReplicaWriteLib,
        Data = {
            -- Model
            Name = enemyInfo.DisplayName or enemyInfo.Name,
            ModelName = enemyInfo.ModelName or "Template",

            MapID = enemyInfo.MapID,
            GameID = enemyInfo.GameID,

            -- Info
            SpawnEffect = enemyInfo.SpawnEffect or "Default",
            DeadEffect = enemyInfo.DeadEffect or "Default",

            Type = enemyInfo.Type or "Basic 1",
            SpawnTime = tick(),

            Scale = enemyInfo.Scale,
            HealthBarOffset = enemyInfo.HealthBarOffset,
            HealthBarScale = enemyInfo.HealthBarScale,
            HealthBarDistance = enemyInfo.HealthBarDistance,
            TargetBounds = enemyInfo.TargetBounds,
            WalkAnimationSpeed = enemyInfo.WalkAnimationSpeed,
            WalkAnimationName = enemyInfo.WalkAnimationName,
            Animation = nil,

            BaseHealth = nil,
            Health = nil,
            MaxHealth = nil,

            DecayedHealth = enemyInfo.DecayedHealth or 0,
            Shield = 0,

            MaxOverhealth = 0,
            Overhealth = 0,
            AttackRate = enemyInfo.AttackRate or 1,
            DisabledBaseDamage = enemyInfo.DisabledBaseDamage,

            Untargetable = enemyInfo.Untargetable,
            DeathPredicted = false,
            YenDropDisabled = enemyInfo.YenDropDisabled,
            YenDropMulti = enemyInfo.YenDropMulti or 1,

            DefaultSpeed = 0,
            Speed = 0,

            Modifiers = enemyInfo.Modifiers or {},
            ModifiersData = enemyInfo.ModifiersData or {},
            ModifiersSuppressed = false, -- see SuppressModifiers; never copied into clones

            Tags = enemyInfo.Tags or {},
            Attributes = {},
            IsClone = enemyInfo.IsClone,

            SummonEnemies = enemyInfo.SummonEnemies,
            Resistances = enemyInfo.Resistances or {},

            -- Path
            ForcedCFrame = enemyInfo.ForcedCFrame,
            PathIndex = enemyInfo.PathIndex or 1,
            WaypointIndex = enemyInfo.WaypointIndex or 1,
            PathProgress = enemyInfo.PathProgress or 0, -- REPLICATE ONLY ON SPAWN

            -- States
            Finished = false,
            Reversed = nil,
            Debuffs = {},
            StatusEffects = {},
            -- [effectName] = { Stacks, Factor, Capped }, for effects that stack in place
            -- (see SetStatusEffectStacks)
            StatusEffectStacks = {},
            -- [key] = true while something holds it in place like a Stun, without a
            -- status effect (see Immobilize)
            Immobilized = {}
        }
    })
end

function Enemy.new(enemyInfo: EnemyInfo?): Class
    local enemyInfo: EnemyInfo = enemyInfo or {}
    local self: Class = setmetatable({
        Replica = Enemy.CreateReplica(replicaToken, enemyInfo),

        GameClass = enemyInfo.GameClass,
        MapClass = enemyInfo.MapClass,
        TimeManager = enemyInfo.TimeManager,

        -- Forced Model
        EnemyModel = enemyInfo.EnemyModel,

        -- Data
        ClassName = "Enemy",
        Alive = true,
        Wave = enemyInfo.Wave,
        PathProgress = enemyInfo.PathProgress or 0,
        LastServerUpdate = tick() - SERVER_UPDATE_LIMIT,
        LastClientUpdate = tick() - CLIENT_UPDATE_LIMIT,
        SpawnInfo = enemyInfo,
        PredictedDamage = {},
        ModifierResistances = table.clone(enemyInfo.ModifierResistances or {}),
        Sandbox = enemyInfo.Sandbox,
        HostEnemyID = enemyInfo.HostEnemyID,
        LastDamageIndicatorTime = os.clock() - DAMAGE_INDICATOR_LIMIT,

        Debuffs = {},

        StatusEffects = {},
        TakenDamage = {},
        Cooldowns = {},
        DelayedTasks = {},
        AppliedBuffs = {},
        Modifiers = {},
        ModifierSuppressions = 0,

        -- Hooks
        Hooks = {},

        -- Signals
        ReversedStateUpdated = Signal.new(),

        ShieldBroken = Signal.new(),
        ShieldChanged = Signal.new(),

        ResistanceAdded = Signal.new(),
        ResistanceRemoved = Signal.new(),
        BuffApplied = Signal.new(),

        ModifierAdded = Signal.new(),
        ModifierRemoved = Signal.new(),
        ModifierHooked = Signal.new(),
        ModifiersSuppressedChanged = Signal.new(),

        StatusEffectAdded = Signal.new(),
        StatusEffectRemoved = Signal.new(),

        HealthChanged = Signal.new(),
        OverhealthChanged = Signal.new(),

        Finished = Signal.new(),
        Died = Signal.new(),
        Destroyed = Signal.new(),
        Damaged = Signal.new(),

        -- Cleaner
        Maid = Maid.new()
    }, Enemy)

    -- Calculate Default speed
    local enemyTypeKey = self:GetTypeKey()
    local defaultSpeed = enemyInfo.DefaultSpeed
        or enemyInfo.Speed
        or Information.Enemies:GetDefaultEnemySpeed(enemyTypeKey)
    self.Replica:Set({ "DefaultSpeed" }, defaultSpeed)

    -- Initialize Stats
    local _baseHealth = EnemyUtils:GetHealth(enemyInfo)
    local health = EnemyUtils:GetHealth(enemyInfo)
    local shield = EnemyUtils:GetShield(enemyInfo)
    local overhealth = EnemyUtils:GetOverhealth(enemyInfo)
    local maxOverhealth = math.round((enemyInfo.MaxOverhealth or enemyInfo.Overhealth or 0) + overhealth)
    local speed = self:GetCalculatedSpeed()

    self.Replica:SetValues({}, {
        BaseHealth = math.round(health or enemyInfo.MaxHealth or enemyInfo.Health),
        MaxHealth = math.round(health or enemyInfo.MaxHealth or enemyInfo.Health),
        Health = math.round(health or enemyInfo.Health),
        Shield = math.round((enemyInfo.Shield or 0) + shield),
        MaxOverhealth = maxOverhealth,
        Overhealth = maxOverhealth,
        Speed = speed
    })

    -- Time Scale
    if not self.TimeManager then
        self.TimeManager = TimeManager.new()
        self.Maid:GiveTask(self.TimeManager)
    end

    self.Maid:GiveTask(self.TimeManager.Changed:Connect(function()
        self:UpdateSpeed()
    end))

    -- Update Regen
    self:UpdateRegen()

    -- -- Movement loop self:StartMovement()

    -- Add Signals to maid
    for _, value in self :: any do
        if Signal.Is(value) then
            self.Maid:Add(value)
        end
    end

    -- Hooks
    self:HandleBattlepassEXP()
    self:HookModifiers()
    self:HookCallbacks()
    self:HookMechanics()

    activeEnemies[tostring(self.Replica.Id)] = self
    self.Maid:GiveTask(function()
        activeEnemies[tostring(self.Replica.Id)] = nil
    end)
    return self
end
function Enemy.IsClone(self: Class): boolean
    return self.Replica.Data.IsClone == true
end

function Enemy.GetHostEnemyID(self: Class): string?
    return self.HostEnemyID
end

function Enemy.Clone(self: Class, modifyFunction: (EnemyInfo) -> EnemyInfo?): Class
    local replicaData = table.clone(self.Replica.Data)
    local enemyData = table.clone(self)
    local cloneInfo = TableUtils.Merge(enemyData, replicaData)
    cloneInfo.IsClone = true

    if modifyFunction then
        cloneInfo = modifyFunction(cloneInfo)
    end

    return Enemy.new(cloneInfo)
end

function Enemy.Get(enemyId: string, gameId: string?, mapId: string?): Class?
    local enemy = activeEnemies[enemyId]
    if not enemy then
        return
    end
    if gameId and enemy:GetGameID() ~= gameId then
        return
    end
    if mapId and enemy:GetMapID() ~= mapId then
        return
    end
    return enemy
end

function Enemy.GetAll(gameId: string?, mapId: string?): { [string]: Class }
    if gameId or mapId then
        local output = {}

        for enemyId, enemy in activeEnemies do
            if gameId and gameId ~= enemy:GetGameID() then
                continue
            end
            if mapId and mapId ~= enemy:GetMapID() then
                continue
            end

            output[enemyId] = enemy
        end
        return output
    end
    return activeEnemies
end

function Enemy.GetEnemiesInRange(self: Class, range: number?): { [number]: Class }
    local output = {}
    local gameId = self:GetGameID()
    local mapId = self:GetMapID()
    local range = range or math.huge

    for enemyId, enemy in activeEnemies do
        if gameId and gameId ~= enemy:GetGameID() then
            continue
        end
        if mapId and mapId ~= enemy:GetMapID() then
            continue
        end
        if not enemy or not next(enemy) then
            continue
        end
        if Utils:GetMagnitude(self:GetCFrame(), enemy:GetCFrame()) > range then
            continue
        end
        table.insert(output, enemy)
    end

    return output
end

-- // Core info getter
function Enemy.GetGameID(self: Class)
    return self.Replica.Data.GameID
end

function Enemy.GetSpawnInfo(self: Class): EnemyInfo
    return self.SpawnInfo
end

function Enemy.GetMapID(self: Class)
    return self.Replica.Data.MapID
end

function Enemy.GetType(self: Class): string
    return self.Replica.Data.Type
end

function Enemy.IsDisabledBaseDamage(self: Class): boolean
    return self.Replica.Data.DisabledBaseDamage
end

function Enemy.GetGameClass(self: Class): {}
    return self.GameClass
end

function Enemy.GetMapClass(self: Class): {}
    return self.MapClass
end

function Enemy.GetTypeKey(self: Class): "Basic" | "Elite" | "Boss"
    return Information.Enemies:GetEnemyTypeKey(self.Replica.Data.Type)
end

function Enemy.IsBoss(self: Class): boolean
    local enemyType = self:GetType() or ""
    return string.find(enemyType, "Boss") ~= nil and string.find(string.lower(enemyType), "mini") == nil
end

function Enemy.IsMiniboss(self: Class): boolean
    local enemyType = self:GetType() or ""
    return enemyType == "Miniboss"
end

function Enemy.GetId(self: Class): string
    return tostring(self.Replica.Id)
end

function Enemy.HasBattlepassEXP(self: Class): boolean
    return self.Replica.Data.BattlepassEXP ~= nil
end

-- // Zone

-- TODO Instead of updating and replicating new cframe, just add option to weld zone on
-- client `maid` owns the zone instead of the enemy's maid, for zones made and destroyed
-- repeatedly (ModifierClass.WhileActive), so they don't pile up on enemy.Maid
function Enemy.CreateZone(self: Class, zoneParams: ZoneClass.Params, maid: Maid.Class?)
    local zoneParams = TableUtils.Merge({
        Owner = self,
        CFrame = self:GetCFrame(),
        Size = 5
    }, zoneParams or {})

    local newZone = ZoneClass.New(zoneParams)
    newZone:ConnectTargets(self.GameClass)
    local ownerMaid = maid or self.Maid
    ownerMaid:Add(newZone)

    return newZone
end

-- // Attributes
function Enemy.SetAttribute(self: Class, attribute: string, value: any)
    ReplicaUtils:SetDeferred(self.Replica, { "Attributes", attribute }, value, 0.1)
end

function Enemy.GetAttribute(self: Class, attribute: string): any?
    return self.Replica.Data.Attributes[attribute]
end

function Enemy.GetAttributes(self: Class): { [string]: any? }
    return self.Replica.Data.Attributes
end

function Enemy.GetName(self: Class)
    return self.Replica.Data.Name or self.Replica.Data.ModelName or "Example"
end

function Enemy.GetModelName(self: Class)
    return self.Replica.Data.ModelName
end

function Enemy.SetModelName(self: Class, modelName: string)
    self.Replica:Set({ "ModelName" }, modelName)
end

function Enemy.SetScale(self: Class, scale: number?)
    self.Replica:Set({ "Scale" }, scale)
end

function Enemy.SetWalkAnimationName(self: Class, animationName: string?)
    self.Replica:Set({ "WalkAnimationName" }, animationName)
end

function Enemy.SetWalkAnimationSpeed(self: Class, speed: number)
    self.Replica:Set({ "WalkAnimationSpeed" }, speed)
end

function Enemy.PlayAnimation(self: Class, animationName: string)
    self.Replica:FireAllClients("pa", animationName)
end

function Enemy.HookCallbacks(self: Class)
    local enemyName = self:GetModelName()

    local callbackList = EnemyCallbacks[enemyName]
    if not callbackList then
        return
    end

    for _, callback in callbackList do
        task.spawn(callback, self)
    end
end

function Enemy.HookModifier(self: Class, name: string): ModifierClass.Class?
    if not ModifierFunctions[name] then
        return
    end
    if self.Modifiers[name] then
        return self.Modifiers[name]
    end

    -- One instance per (enemy, modifier). Its Maid is the maid the modifier function
    -- receives, so everything the modifier creates dies with the modifier
    -- (RemoveModifiers) or the enemy.
    local modifier = ModifierClass.new(self, name)

    self.Modifiers[name] = modifier
    modifier.Maid:Add(function()
        if self.Modifiers and self.Modifiers[name] == modifier then
            self.Modifiers[name] = nil
        end
    end)

    -- Instantiate modifier behavior: (enemy, maid, modifier)
    modifier.Maid:Add(task.defer(ModifierFunctions[name], self, modifier.Maid, modifier))

    -- Keyed so ModifierRemoved can destroy exactly this instance; enemy death destroys
    -- all.
    self.Maid[`Modifier_{name}`] = modifier

    self.ModifierHooked:Fire(modifier)
    return modifier
end

function Enemy.HookModifiers(self: Class)
    for _, name in self:GetModifiers() do
        self:HookModifier(name)
    end

    self.Maid:Add(self.ModifierAdded:Connect(function(name: string)
        self:HookModifier(name)
    end))

    self.Maid:Add(self.ModifierRemoved:Connect(function(name: string)
        self.Maid[`Modifier_{name}`] = nil
    end))
end

function Enemy.HookMechanics(self: Class)
    if not self.Mechanics then
        self.Mechanics = Mechanics.new(self)
    end

    for mechanic, properties in self.SpawnInfo.Mechanics or {} do
        self.Mechanics:Add(mechanic, properties)
    end
end

-- Remove enemy from the game temporary
function Enemy.Banish(self: Class, duration: number?)
    self.Maid.BanishThread = nil -- cancels any prior pending banish
    self.BanishedGameID = self:GetGameID()
    self.Replica:Set({ "GameID" }, nil)

    if duration then
        self.Maid.BanishThread = task.spawn(function()
            self.TimeManager:wait(duration)
            self:UnBanish()
        end)
    end
end

function Enemy.UnBanish(self: Class)
    self.Maid.BanishThread = nil
    if self.BanishedGameID == nil then
        return
    end
    self.Replica:Set({ "GameID" }, self.BanishedGameID)
    self.BanishedGameID = nil
end

-- `fromModifier`: an enemy modifier (Veil, Burrowing) caused it, so IgnoreModifiers hits
-- still land. Untargetability from anything else (boss phases, events) wins while both
-- apply
function Enemy.MakeUntargetable(self: Class, duration: number?, fromModifier: boolean?)
    local wasUntargetable = self:IsUntargetable()
    self.UntargetableByModifier = fromModifier == true and (not wasUntargetable or self.UntargetableByModifier == true)

    self.Maid.UntargetableThread = nil
    self.Replica:Set({ "Untargetable" }, true)

    if duration then
        self.Maid.UntargetableThread = task.spawn(function()
            self.TimeManager:wait(duration)
            self.Replica:Set({ "Untargetable" }, nil)
        end)
    end
end

function Enemy.MakeTargetable(self: Class)
    self.Maid.UntargetableThread = nil
    self.UntargetableByModifier = nil
    self.Replica:Set({ "Untargetable" }, nil)
end

function Enemy.IsUntargetable(self: Class): boolean?
    return self.Replica.Data.Untargetable
end

-- Untargetable only because of an enemy modifier (Veil, Burrowing)
function Enemy.IsUntargetableByModifier(self: Class): boolean
    return self:IsUntargetable() == true and self.UntargetableByModifier == true
end

function Enemy.CanRecieveDamage(self: Class): boolean
    if self:IsUntargetable() then
        return false
    end
    if not self.Alive then
        return false
    end
    return true
end

-- No duration: frozen until Unfreeze
function Enemy.Freeze(self: Class, duration: number?)
    self.IsFrozen = true
    self.Replica:Set({ "Frozen" }, true)
    self:UpdateSpeed()

    self.Maid["FreezeThread"] = duration
        and self.TimeManager:Delay(duration, function()
            self.IsFrozen = nil
            self.Replica:Set({ "Frozen" }, nil)
            self:UpdateSpeed()
        end)
end

-- Ends a Freeze early
function Enemy.Unfreeze(self: Class)
    self.Maid["FreezeThread"] = nil
    self.IsFrozen = nil
    self.Replica:Set({ "Frozen" }, nil)
    self:UpdateSpeed()
end

function Enemy.Pause(self: Class, duration: number, fromModifier: boolean?)
    self:MakeUntargetable(duration, fromModifier)
    self:Freeze(duration)
end

function Enemy.GetPathIndex(self: Class): number
    return self.Replica.Data.PathIndex or 1
end

function Enemy.GetYenMultiplier(self: Class): number
    local multiplier = 1

    if self.Replica.Data.YenDropDisabled then
        return 0
    end

    if self.Replica.Data.YenDropMulti then
        multiplier *= self.Replica.Data.YenDropMulti
    end

    for _, tag in self.Replica.Data.Modifiers do
        local modifierInfo = Information.EnemyModifiers.List[tag]
        if not modifierInfo then
            continue
        end
        if modifierInfo.YenDropDisabled then
            return 0
        end

        if modifierInfo.YenDropMulti then
            multiplier += (modifierInfo.YenDropMulti / 100)
        end
    end

    return multiplier
end

-- // Replication
function Enemy.SubscribePlayer(self: Class, player: Player)
    self.Replica:Subscribe(player)
end

function Enemy.SubscribePlayers(self: Class, players: { Player })
    for _, player in players do
        self.Replica:Subscribe(player)
    end
end

function Enemy.UnsubscribePlayer(self: Class, player: Player)
    self.Replica:Unsubscribe(player)
end

function Enemy.UnsubscribePlayers(self: Class, players: { Player })
    for _, player in players do
        self.Replica:Unsubscribe(player)
    end
end

-- // Hooks
function Enemy.FireHook(self: Class, hook: string, ...)
    local hookArray = self.Hooks[hook]
    if hookArray then
        for _, callback in hookArray do
            local success, result = pcall(callback, ...)
            if not success then
                warn(`Hook {hook} failed!\n{result}`)
            end
        end
    end
end

function Enemy.AddHook(self: Class, hook: string, callback: (...any) -> ...any)
    local hookArray = self.Hooks[hook]

    if not hookArray then
        hookArray = {}
        self.Hooks[hook] = hookArray
    end

    table.insert(hookArray, callback)

    return function()
        local index = table.find(hookArray, callback)
        if index then
            table.remove(hookArray, index)
        end
    end
end

function Enemy.OnDeath(self: Class, callback: (damageInfo: Types.DamageInfo) -> nil)
    return self:AddHook("OnDeath", callback)
end

function Enemy.BeforeDamageTaken(self: Class, callback: (damageInfo: Types.DamageInfo) -> nil)
    return self:AddHook("BeforeDamageTaken", callback)
end

-- // Modifiers
function Enemy.HasModifier(self: Class, modifier: string, isDead: boolean?): boolean
    local modifiers = self:GetModifiers(isDead)
    return table.find(modifiers, modifier) ~= nil
end

-- True if any of this enemy's active modifiers, or the game's stage modifiers (e.g.
-- Speedy), sets `flag` in its info (e.g. "MovespeedRelated")
function Enemy.HasModifierFlag(self: Class, flag: string): boolean
    for _, modifier in self:GetActiveModifiers() do
        local modifierInfo = Information.EnemyModifiers.List[modifier]
        if modifierInfo and modifierInfo[flag] then
            return true
        end
    end

    local gameClass = self.GameClass
    if gameClass and gameClass.GetModifiers then
        for modifier, value in gameClass:GetModifiers() do
            local modifierInfo = Information.GameModifiers.List[modifier]
            if value and modifierInfo and modifierInfo[flag] then
                return true
            end
        end
    end
    return false
end

function Enemy.GetModifiers(self: Class, isDead: boolean?): { string }
    local output = {}
    local modifiers = self.Replica.Data.Modifiers or {}
    for _, modifier in modifiers do
        local modifierInfo = Information.EnemyModifiers.List[modifier] or {}
        if isDead and modifierInfo.RemoveOnDeath then
            continue
        end
        table.insert(output, modifier)
    end
    return output
end

-- The modifiers in effect: GetModifiers() minus suppressible ones while suppressed.
-- Effects read this; identity checks (HasModifier, clones, quests, yen) keep reading
-- GetModifiers
function Enemy.GetActiveModifiers(self: Class, isDead: boolean?): { string }
    return EnemyUtils:GetActiveModifiers({
        Modifiers = self:GetModifiers(isDead),
        ModifiersSuppressed = self:AreModifiersSuppressed()
    })
end

function Enemy.AreModifiersSuppressed(self: Class): boolean
    return (self.ModifierSuppressions or 0) > 0
end

local function setModifiersSuppressed(self: Class, isSuppressed: boolean)
    self.Replica:Set({ "ModifiersSuppressed" }, isSuppressed)

    for _, modifier in table.clone(self.Modifiers) do
        modifier:UpdateSuppression()
    end
    -- A modifier's cleanup or setup may have destroyed it
    if not self.Replica or self.Replica.Destroyed then
        return
    end

    self:UpdateSpeed()
    self.ModifiersSuppressedChanged:Fire(isSuppressed)
end

-- Turns off its suppressible modifiers until every holder releases. Nothing is destroyed
-- and the modifier list, health, shield and overhealth are untouched. Returns the
-- release, safe to call twice
function Enemy.SuppressModifiers(self: Class): () -> ()
    if not self.Replica or self.Replica.Destroyed then
        return function() end
    end

    self.ModifierSuppressions += 1
    if self.ModifierSuppressions == 1 then
        setModifiersSuppressed(self, true)
    end

    local released = false
    return function()
        if released then
            return
        end
        released = true

        if not self.Replica or self.Replica.Destroyed then
            return
        end
        self.ModifierSuppressions -= 1
        if self.ModifierSuppressions == 0 then
            setModifiersSuppressed(self, false)
        end
    end
end

function Enemy.UpdateHealth(self: Class)
    local newMaxHealth = EnemyUtils:GetHealth(self.Replica.Data)
    local currentMaxHealth = self:GetMaxHealth()
    local currentHealth = self:GetHealth()
    local missingHealth = math.max(currentMaxHealth - currentHealth, 0)

    self:SetMaxHealth(newMaxHealth)
    if not self.Alive or currentHealth <= 0 then
        return
    end
    self:SetHealthRaw(math.max(1, newMaxHealth - missingHealth))
end

function Enemy.GetModifierData(self: Class, modifier: string)
    local internalData = self.Replica.Data.ModifiersData[modifier] or {}
    local baseData = Information.EnemyModifiers.List[modifier] or {}
    return TableUtils.Merge(baseData, internalData)
end

function Enemy.SetModifierData(self: Class, modifier: string, data: { string: any }?)
    self.Replica:Set({ "ModifiersData", modifier }, data)
end

function Enemy.AddModifiers(self: Class, modifiers: { string })
    local currentModifiers = self:GetModifiers()

    for _, modifier in modifiers do
        if table.find(currentModifiers, modifier) then
            continue
        end
        table.insert(currentModifiers, modifier)
        self.ModifierAdded:Fire(modifier)
    end

    self.Replica:Set({ "Modifiers" }, currentModifiers)
    self:UpdateHealth()
    self:UpdateSpeed()
    self:UpdateRegen()
end

function Enemy.RemoveModifiers(self: Class, modifiers: { string })
    local currentModifiers = self:GetModifiers()

    for _, modifier in modifiers do
        local index = table.find(currentModifiers, modifier)
        if not index then
            continue
        end
        table.remove(currentModifiers, index)
        self.ModifierRemoved:Fire(modifier)
    end

    self.Replica:Set({ "Modifiers" }, currentModifiers)
    self:UpdateHealth()
    self:UpdateSpeed()
    self:UpdateRegen()
end

-- // Regen
function Enemy.UpdateRegen(self: Class)
    local interval = 1

    local now = math.floor(self.TimeManager.Time)
    local lastTick = math.floor(now / interval)

    self.Maid.RegenThread = RunService.Heartbeat:Connect(function()
        local now = math.floor(self.TimeManager.Time)
        local newTick = math.floor(now / interval)

        if newTick <= lastTick then
            return
        end
        lastTick = newTick

        local regenPercent = EnemyUtils:GetRegen(self.Replica.Data)
        if regenPercent <= 0 then
            return
        end

        local currentHealth = self:GetHealth()
        local maxHealth = self:GetMaxHealth()
        if currentHealth >= maxHealth then
            return
        end

        local healPerTick = maxHealth * regenPercent
        local newHealth = math.min(maxHealth, currentHealth + healPerTick)
        local healedAmount = newHealth - currentHealth

        self:SetHealth(newHealth)
        self:DisplayDamageIndicator("Reg", healedAmount)
    end)
end

-- // Tags
function Enemy.HasTag(self: Class, modifier: string): boolean
    local modifiers = self:GetTags()
    return table.find(modifiers, modifier) ~= nil
end

function Enemy.GetTags(self: Class, isAlive: boolean?): { string }
    return self.Replica.Data.Tags
end

function Enemy.AddTags(self: Class, tags: { string })
    local currentTags = self:GetTags()
    for _, tag in tags do
        if not table.find(currentTags, tag) then
            table.insert(currentTags, tag)
        end
    end
    self.Replica:Set({ "Tags" }, currentTags)
end

function Enemy.RemoveTags(self: Class, tags: { string })
    local currentTags = self:GetTags()
    for _, tag in tags do
        local index = table.find(currentTags, tag)
        if not index then
            continue
        end
        table.remove(currentTags, index)
    end
    self.Replica:Set({ "Tags" }, currentTags)
end

-- // Status effects
function Enemy.RemoveStatusEffect(self: Class, statusEffect)
    local toRemove = table.find(self.StatusEffects, statusEffect)
    if not toRemove then
        return
    end

    table.remove(self.StatusEffects, toRemove)
    if not self.Maid or not next(self.Maid) then
        return
    end
    if not self.Replica or self.Replica.Destroyed then
        return
    end

    local effectName = statusEffect.EffectName
    local actionName = self:GetId() .. effectName .. "REMOVE_EFFECT"

    local effectCount = self.Replica.Data.StatusEffects[effectName] or 0
    local valueToSet = effectCount - 1 > 0 and effectCount - 1 or nil
    self.Replica.Data.StatusEffects[effectName] = valueToSet
    self.StatusEffectRemoved:Fire(statusEffect, effectName, effectCount)

    local thread = Utils:Defer(actionName, 0.1, function()
        if not self.Replica then
            return
        end
        local currentValue = self.Replica.Data.StatusEffects[effectName]
        self.Replica:Set({ "StatusEffects", effectName }, currentValue)
    end)
    self.Maid:Add(thread)

    self:UpdateReversedState()
    self:UpdateSpeed()
end

function Enemy.AddStatusEffect(self: Class, statusEffect)
    table.insert(self.StatusEffects, statusEffect)

    -- Add to replica
    local effectName = statusEffect.EffectName
    local actionName = self:GetId() .. effectName .. "ADD_EFFECT"

    local effectCount = self.Replica.Data.StatusEffects[effectName] or 0
    self.Replica.Data.StatusEffects[effectName] = effectCount + 1
    self.StatusEffectAdded:Fire(effectName, effectCount, statusEffect)

    local thread = Utils:Defer(actionName, 0.1, function()
        local currentValue = self.Replica.Data.StatusEffects[effectName]
        self.Replica:Set({ "StatusEffects", effectName }, currentValue)
    end)
    self.Maid:Add(thread)

    self:UpdateReversedState()
    self:UpdateSpeed()
end

-- Shows an effect's stacks on its icon, for effects that grow in place instead of adding
-- instances. nil clears it. Updates and clears share one deferred write, so the latest
-- call always wins
function Enemy.SetStatusEffectStacks(
    self: Class,
    effectName: string,
    info: { Stacks: number, Factor: number, Capped: boolean }?
)
    if not self.Maid or not next(self.Maid) then
        return
    end
    if not self.Replica or self.Replica.Destroyed then
        return
    end

    self.Replica.Data.StatusEffectStacks[effectName] = info

    local actionName = self:GetId() .. effectName .. "SET_EFFECT_STACKS"
    local thread = Utils:Defer(actionName, 0.1, function()
        if not self.Replica or self.Replica.Destroyed then
            return
        end
        local currentValue = self.Replica.Data.StatusEffectStacks[effectName]
        self.Replica:Set({ "StatusEffectStacks", effectName }, currentValue)
    end)
    self.Maid:Add(thread)
end

-- Stops it as a Stun would (EnemyUtils:IsStunned), without a status effect on it, e.g.
-- $Gloom's immobilize. `key` names the hold. Returns a function that releases it; it
-- moves again once every hold is released
function Enemy.Immobilize(self: Class, key: string): () -> ()
    if not self.Replica or self.Replica.Destroyed then
        return function() end
    end

    self.Replica:Set({ "Immobilized", key }, true)
    self:UpdateSpeed()

    local released = false
    return function()
        if released then
            return
        end
        released = true

        if not self.Replica or self.Replica.Destroyed then
            return
        end
        self.Replica:Set({ "Immobilized", key }, nil)
        self:UpdateSpeed()
    end
end

function Enemy.RemoveStatusEffectByName(self: Class, effectName: string): boolean
    local effect = self:GetStatusEffectByName(effectName)
    if not effect then
        return
    end
    effect.ForceRemoved = true
    effect:Destroy()
    return true
end

function Enemy.GetStatusEffectByName(self: Class, effectName: string): {}?
    for _, effectData in self.StatusEffects do
        if effectData.EffectName == effectName then
            return effectData
        end
    end
    return nil
end

function Enemy.HasStatusEffect(self: Class, effectName: string): boolean
    return (self.Replica.Data.StatusEffects[effectName] or 0) > 0
end

-- False while one of its effects (e.g. $Gloom) stops it putting status effects on units:
-- its stuns and debuffs on units don't land (checked in Unit.Stun and Unit.ReceiveBuff)
function Enemy.CanInflictStatusEffects(self: Class): boolean
    for _, statusEffect in self.StatusEffects do
        if statusEffect.BlocksInflicting and statusEffect.IsActive ~= false then
            return false
        end
    end
    return true
end

-- False while one of its effects (e.g. $Possession) claims its death: nothing spawns from
-- it dying, so it doesn't rise, respawn, split or get raised (checked by the Zombie,
-- Sword, Splitter and Zombify modifiers). Still readable on Died and EnemyRemoved, before
-- its effects are cleaned up
function Enemy.CanSpawnOnDeath(self: Class): boolean
    for _, statusEffect in self.StatusEffects do
        if statusEffect.BlocksDeathSpawns and statusEffect.IsActive ~= false then
            return false
        end
    end
    return true
end

function Enemy.HasStatusEffectType(self: Class, effectType: string): boolean
    for effectName in self.Replica.Data.StatusEffects do
        local effectInfo = Information.StatusEffects.Effects[effectName]
        if not effectInfo then
            continue
        end

        if effectInfo.Tags and table.find(effectInfo.Tags, effectType) then
            return true
        end
    end

    return false
end

function Enemy.GetStatusEffectCount(self: Class, effectName: string): number
    return self.Replica.Data.StatusEffects[effectName] or 0
end

function Enemy.HasDamageStatusEffect(self: Class): boolean
    for _, effectData in self.StatusEffects do
        if (effectData.Scaling or 0) > 0 then
            return true
        end
    end
    return false
end

function Enemy.HasCooldown(self: Class, cooldownId: any, source: {})
    return self.Cooldowns[cooldownId] ~= nil
end

function Enemy.ApplyCooldown(self: Class, cooldownId: any, duration: number)
    self.Cooldowns[cooldownId] = true

    self.Maid["Cooldown" .. cooldownId] = self.TimeManager:Delay(duration, function()
        self.Cooldowns[cooldownId] = nil
    end)
end

function Enemy.ResetCooldown(self: Class, cooldownId: any)
    self.Cooldowns[cooldownId] = nil
end

function Enemy.ApplyBuff(self: Class, target, buffParams: BuffClass.Parameters): BuffClass.Class
    local buff = BuffClass.new(TableUtils.Merge({
        Source = self:GetId(),
        TimeManager = self.TimeManager,
        IsDebuff = true
    }, buffParams))

    if buff:Apply(target) then
        table.insert(self.AppliedBuffs, buff)
        self.BuffApplied:Fire(buff)

        -- Remove buff when unit destroyed
        buff.Receiver.Maid:GiveTask(function()
            if buff.Destroy then
                buff:Destroy()
            end
        end)

        -- Clear applied buffs when buff ends
        self.Maid:GiveTask(buff.Destroying:Once(function()
            local index = table.find(self.AppliedBuffs, buff)
            if index then
                table.remove(self.AppliedBuffs, index)
            end
        end))
    elseif buff and next(buff) then
        -- Refused (BeforeBuffReceived veto or no receiver): never wired, just dispose.
        buff:Destroy()
        return nil
    else
        -- Destroyed by a receiver *during* Apply. Callers must get nil, not a cleared
        -- table. TEMPORARY (remove after one live cycle): surfaces remaining
        -- destroy-mid-apply listeners.
        warn(`[Enemy.ApplyBuff]: buff destroyed during Apply on {target and target.ID}\n{debug.traceback()}`)
        return nil
    end

    return buff
end

function Enemy.UpdateDebuffReplica(self: Class)
    local debuffData = {}

    for i, v in self.Debuffs do
        if not debuffData[v.Name] then
            debuffData[v.Name] = 0
        end
        debuffData[v.Name] += v.Value
    end

    self.Replica:Set({ "Debuffs" }, debuffData)
end

function Enemy.AddDebuff(self: Class, debuffName: Types.EnemyDebuffType, value: number, duration: number?): () -> nil
    local thread = nil
    local debuff = {
        Name = debuffName,
        Value = value,
        Duration = duration
    }
    table.insert(self.Debuffs, debuff)

    local function cleanUp()
        if thread then
            pcall(task.cancel, thread)
            thread = nil
        end

        if not self or not next(self) or not self.Alive then
            return
        end

        if self.Debuffs then
            local index = table.find(self.Debuffs, debuff)
            if not index then
                return
            end

            table.remove(self.Debuffs, index)
            self:UpdateDebuffReplica()
            self:UpdateSpeed()
        end
    end

    if duration then
        thread = task.spawn(function()
            self.TimeManager:wait(duration)
            cleanUp()
        end)

        self.Maid:Add(thread)
    end

    self:UpdateDebuffReplica()
    self:UpdateSpeed()
    return cleanUp
end

function Enemy.GetDebuffMultiplier(self: Class, debuffName: Types.EnemyDebuffType)
    local output = 0
    for _, debuffData in self.Debuffs do
        if debuffData.Name ~= debuffName then
            continue
        end
        output += debuffData.Value
    end
    return output
end

-- function Enemy.GetDamageResistanceMultiplier(self: Class, damageInfo:
-- Types.DamageInfo): number local totalResistance = 0

--  if damageInfo and damageInfo.Unit and next(damageInfo.Unit) then local resistances =
--  self:GetResistances() local element = damageInfo.Unit:GetElement() local archetype =
--  damageInfo.Unit:GetArchetype()

--      for _, resistanceType in {element, archetype} do
--          local resistanceAmount = tonumber(resistances[resistanceType]) or 0
--          local penetration = damageInfo.Unit:GetStat(`{resistanceType}Penetration`) or 0
--          totalResistance += resistanceAmount * math.clamp(1 - penetration / 100, 0, 1)
--      end
--  end return math.max(1 - (totalResistance / 100), 0) end

function Enemy.GetBonusRegen(self: Class): number
    return self.Replica.Data.Regen or 0
end

function Enemy.AddRegen(self: Class, value: number)
    local current = self:GetBonusRegen()
    self.Replica:Set({ "Regen" }, current + value)
end

function Enemy.GetDamageReduction(self: Class): number
    return self.Replica.Data.DamageReduction or 0
end

function Enemy.AddDamageReduction(self: Class, value: number)
    local current = self:GetDamageReduction()
    local newValue = math.min(current + value, 100)
    self.Replica:Set({ "DamageReduction" }, newValue)
end

function Enemy.GetDamageResistanceMultiplier(self: Class, damageInfo: Types.DamageInfo): number
    const unitAlive = damageInfo.Unit and next(damageInfo.Unit)
    const element = (unitAlive and damageInfo.Unit:GetElement()) or damageInfo.Element
    const archetype = (unitAlive and damageInfo.Unit:GetArchetype()) or damageInfo.Archetype
    const resistances = self:GetResistances()

    const function getSource(resistanceType: string, ignoresModifier: boolean?): ResistanceMultiplier.Source
        local resistance = tonumber(resistances[resistanceType]) or 0
        if ignoresModifier then
            resistance -= math.max(self.ModifierResistances[resistanceType] or 0, 0)
        end
        return {
            Resistance = resistance,
            Penetration = unitAlive and damageInfo.Unit:GetStat(`{resistanceType}Penetration`) or 0
        }
    end

    const summedSources = {}
    if element then
        table.insert(summedSources, getSource(element, damageInfo.IgnoreResistanceModifier))
    end
    if archetype then
        table.insert(summedSources, getSource(archetype))
    end

    const multipliedSources = {}
    for _, extraElement in damageInfo.ExtraElements or {} do
        table.insert(multipliedSources, getSource(extraElement.Element, extraElement.IgnoresResistanceModifier))
    end

    return ResistanceMultiplier.Get(summedSources, multipliedSources)
end

function Enemy.GetDebuffDuration(self: Class, debuffName: Types.EnemyDebuffType)
    local output = 0
    for _, debuffData in self.Debuffs do
        if debuffData.Name ~= debuffName then
            continue
        end
        output += (debuffData.Duration or 0)
    end
    return output
end

function Enemy.GetReducedDamage(self: Class, damageInfo: Types.DamageInfo, rawDamage: number)
    local damageMulti = 1

    -- IgnoreModifiers hits skip every damage reduction
    if damageInfo.IgnoreModifiers then
        return math.max(0, math.round(rawDamage))
    end

    -- Enemy type resistances
    for _, tag in self:GetActiveModifiers() do
        local modifierInfo = Information.EnemyModifiers.List[tag]
        if not modifierInfo or not modifierInfo.DamageReduction then
            continue
        end

        if typeof(modifierInfo.DamageReduction) == "table" then
            if
                modifierInfo.DamageReduction.HitboxType
                and modifierInfo.DamageReduction.HitboxType ~= damageInfo.HitboxType
            then
                continue
            end

            damageMulti -= modifierInfo.DamageReduction.Value / 100
        else
            damageMulti -= modifierInfo.DamageReduction / 100
        end
    end

    -- Add Damage Reductions
    local damageReduction = self:GetDamageReduction()
    if damageReduction > 0 then
        damageMulti -= damageReduction / 100
    end

    return math.max(0, math.round(rawDamage * damageMulti))
end

-- `isSeparateHit` (a multi-hit attack's ticks) skips the batcher and the client's merge,
-- so each tick shows its own number
function Enemy.DisplayDamageIndicator(self: Class, damageTypeId: string, takenDamage: number, isSeparateHit: boolean?)
    if not takenDamage or takenDamage <= 0 then
        return
    end

    if os.clock() - self.LastDamageIndicatorTime < DAMAGE_INDICATOR_LIMIT and not damageTypeId then
        return
    end

    local gameClass = self.GameClass
    local playerGroup = gameClass and gameClass.PlayerGroup
    local sendList = playerGroup and playerGroup:GetPlayersWithSetting("DamageIndicatorsEnabled") or {}

    -- Normalize each hit before adding it, matching the existing Base62 representation
    -- rather than rounding the combined fractional damage.
    local amount = math.floor(takenDamage)
    if damageTypeId == ORDINARY_DAMAGE_TYPE and isSeparateHit then
        -- Earlier hits still batching go out first, so they don't merge into this new
        -- number
        damageIndicatorBatcher:FlushEnemy(self, os.clock())
        for _, player in sendList do
            EnemyStream:SendIndicator(self.Replica, player, SEPARATE_HIT_DAMAGE_TYPE, amount)
        end
    elseif
        damageTypeId == ORDINARY_DAMAGE_TYPE
        and not closingDamageEnemies[self]
        and amount <= MAX_EXACT_INDICATOR_DAMAGE
    then
        local now = os.clock()
        for _, player in sendList do
            damageIndicatorBatcher:Queue(self, player, amount, now)
        end
    else
        for _, player in sendList do
            EnemyStream:SendIndicator(self.Replica, player, damageTypeId, takenDamage)
        end
    end

    if not damageTypeId then
        self.LastDamageIndicatorTime = os.clock()
    end
end

-- // Death prediction
function Enemy.IsDeathPredicted(self: Class)
    return self.Replica.Data.DeathPredicted
end

function Enemy.UpdateDeathPrediction(self: Class)
    local isDeath = #self.PredictedDamage > 0 or nil
    self.Replica:Set({ "DeathPredicted" }, isDeath)
end

function Enemy.SetDeathPediction(self: Class, value: boolean)
    self.Replica:Set({ "DeathPredicted" }, value)
end

function Enemy.AddDeathPredictionUnit(self: Class, unitId: string)
    if not table.find(self.PredictedDamage, unitId) then
        table.insert(self.PredictedDamage, unitId)
        self:UpdateDeathPrediction()
    end
end

function Enemy.RemoveDeathPredictionUnit(self: Class, unitId: string)
    local index = table.find(self.PredictedDamage, unitId)
    if index then
        table.remove(self.PredictedDamage, index)
        self:UpdateDeathPrediction()
    end
end

-- // Health Calculation

-- Resistance
function Enemy.GetResistances(self: Class)
    return self.Replica.Data.Resistances or {}
end

function Enemy.GetResistance(self: Class, resistanceType: string): number
    local resistances = self:GetResistances()
    return resistances[resistanceType] or 0
end

function Enemy.AddResistance(self: Class, resistanceType: string, value: number, source: string?)
    local currentValue = self:GetResistance(resistanceType)
    local newValue = math.min(currentValue + value, 100)
    local change = newValue - currentValue

    if change ~= 0 then
        self.Replica:Set({ "Resistances", resistanceType }, newValue)
        self.ResistanceAdded:Fire(resistanceType, newValue)

        -- Tracked server-side only so the replicated total stays intact
        if source == "Modifier" then
            self.ModifierResistances[resistanceType] = (self.ModifierResistances[resistanceType] or 0) + change
        end
    end

    return function()
        if change == 0 then
            return
        end
        if not next(self) then
            return
        end

        self:RemoveResistance(resistanceType, change, source)
        change = 0
    end
end

function Enemy.RemoveResistance(self: Class, resistanceType: string, value: number, source: string?)
    local currentValue = self:GetResistance(resistanceType)
    local newValue = currentValue - value

    if newValue == 0 then
        newValue = nil
    end

    if source == "Modifier" then
        local modifierValue = (self.ModifierResistances[resistanceType] or 0) - value
        self.ModifierResistances[resistanceType] = if modifierValue ~= 0 then modifierValue else nil
    end

    self.Replica:Set({ "Resistances", resistanceType }, newValue)
    self.ResistanceRemoved:Fire(resistanceType, newValue)
end

-- Max Health
function Enemy.SetMaxHealth(self: Class, health: number)
    local current = self.Replica.Data.Health
    local newMax = math.round(health)

    if current > newMax then
        self:SetHealth(newMax)
    end

    self.Replica:Set({ "MaxHealth" }, newMax)
end

function Enemy.SetMaxHealthScaled(self: Class, newMax: number)
    local oldMax = self.Replica.Data.MaxHealth
    local current = self.Replica.Data.Health

    local percent = 0
    if oldMax > 0 then
        percent = current / oldMax
    end

    self:SetMaxHealth(newMax)
    self:SetHealth(newMax * percent)
end

function Enemy.GetRemainHealthPercent(self: Class): number
    local health = self:GetHealth()
    local maxHealth = self:GetMaxHealth()
    return health / maxHealth
end

function Enemy.GetMaxHealth(self: Class): number
    return self.Replica.Data.MaxHealth or 0
end

-- Health / Shield / Overhealth
function Enemy.GetHealth(self: Class): number
    return self.Replica.Data.Health or 0
end

function Enemy.GetBaseHealth(self: Class): number
    return self.Replica.Data.BaseHealth or 0
end

function Enemy.SetHealth(self: Class, health: number)
    local oldHealth = self:GetHealth()
    local newHealth = math.round(health)
    local decayedHealth = self:GetDecayedHealth()

    if decayedHealth > newHealth then
        self:SetDecayedHealth(newHealth)
    end

    EnemyStream:Set(self.Replica, "Health", newHealth)
    self.HealthChanged:Fire(newHealth, oldHealth)
end

function Enemy.GetDecayedHealth(self: Class): number
    return self.Replica.Data.DecayedHealth or 0
end

function Enemy.SetDecayedHealth(self: Class, health: number)
    local currentHealth = self:GetHealth()
    local newDecayedHealth = math.round(health)
    newDecayedHealth = math.clamp(newDecayedHealth, 0, currentHealth)
    EnemyStream:Set(self.Replica, "DecayedHealth", newDecayedHealth)
end

function Enemy.SetHealthRaw(self: Class, health: number)
    local newHealth = math.round(health)
    self.Replica:Set({ "Health" }, newHealth)
end

function Enemy.AddHealth(self: Class, amount: number)
    local health = self:GetHealth()
    local maxHealth = self:GetMaxHealth()
    local newHealth = math.round(math.min(health + amount, maxHealth))
    self:SetHealth(newHealth)
end

-- Shield
function Enemy.GetShield(self: Class): number
    return self.Replica.Data.Shield or 0
end

function Enemy.AddShield(self: Class, amount: number)
    local current = self:GetShield()
    self.Replica:Set({ "Shield" }, current + amount)
end

function Enemy.SetShield(self: Class, amount: number)
    local oldAmount = self:GetShield()
    EnemyStream:Set(self.Replica, "Shield", amount)
    self.ShieldChanged:Fire(amount, oldAmount)
end

-- Overhealth
function Enemy.SetOverhealth(self: Class, amount: number)
    local oldAmount = self:GetOverhealth()
    local maxOverhealth = self.Replica.Data.MaxOverhealth or oldAmount
    local newMaxOverhealth = math.max(maxOverhealth, amount)

    EnemyStream:Set(self.Replica, "Overhealth", amount)
    self.OverhealthChanged:Fire(amount, oldAmount)

    if newMaxOverhealth ~= maxOverhealth then
        EnemyStream:Set(self.Replica, "MaxOverhealth", newMaxOverhealth)
    end
end

function Enemy.GetOverhealth(self: Class): number
    return self.Replica.Data.Overhealth or 0
end

function Enemy.GetCalculatedDamage(self: Class, rawDamage: number, damageInfo: Types.DamageInfo): number
    if damageInfo.TrueDamage then
        return rawDamage
    end

    -- Base Damage
    local damageDebuff = self:GetDebuffMultiplier("Damage")
    local rawDamage = rawDamage * (1 + damageDebuff)

    -- Enemy Resistances
    local resistanceMulti = self:GetDamageResistanceMultiplier(damageInfo)
    rawDamage *= resistanceMulti

    -- Final Damage
    local reducedDamage = self:GetReducedDamage(damageInfo, rawDamage)
    return reducedDamage
end

function Enemy.AddDamageSource(self: Class, source: Types.UnitID, dealtDamage: number)
    if not source then
        return
    end
    local damageData = self.TakenDamage
    damageData[source] = (damageData[source] or 0) + dealtDamage
end

function Enemy.IncrementTakenDamageObjective(
    self: Class,
    player: Player,
    dealtDamage: number,
    damageInfo: Types.DamageInfo
)
    if not player or not player:IsA("Player") then
        return
    end
    if not self.GameClass or not next(self.GameClass) then
        warn("Game class not found!")
        return
    end

    local gameParams = self.GameClass:GetParameters()
    local enemyRelicaData = self.Replica.Data

    Nodes.QUEST_INCREMENT_OBJECTIVE:FireSelf(damageInfo.Owner, "DealDamage", dealtDamage, {
        AssetName = damageInfo.Unit and damageInfo.Unit:GetUnitName(),

        MapName = gameParams.MapName,
        ActName = gameParams.ActName,
        Gamemode = gameParams.Gamemode,
        Difficulty = gameParams.Difficulty,

        EnemyModelName = enemyRelicaData.ModelName,
        EnemyName = enemyRelicaData.Name,

        EnemyType = enemyRelicaData.Type,
        EnemyModifiers = enemyRelicaData.Modifiers,
        IsBoss = string.find(enemyRelicaData.Type, "Boss") ~= nil
    }, 0.5)
end

function Enemy.TakeDamage(self: Class, damage: number, damageInfo: Types.DamageInfo?): Types.TakenDamageInfo
    if not self.Alive then
        return
    end

    local currentHealth = self:GetHealth()
    local damageInfo = damageInfo or {} :: Types.DamageInfo
    local takenDamageInfo = {
        TakenDamage = 0,
        TakenShieldDamage = 0,
        TakenOverhealthDamage = 0,
        RemainingHealth = currentHealth
    }

    -- Hook
    damageInfo.Damage = damageInfo.Damage or damage
    local trueDamage = damageInfo.TrueDamage and damageInfo.Damage
    self:FireHook("BeforeDamageTaken", damageInfo)
    damage = if damageInfo.ForcedDamage ~= nil
        then damageInfo.ForcedDamage
        else trueDamage or damageInfo.Damage or damage
    if damageInfo.TrueDamage then
        damageInfo.Damage = damage
    end

    -- Health
    local damageTypeId = if damageInfo.TrueDamage
        then "TrueDamage"
        elseif damageInfo.IsCrit then "Crit"
        else Information.DamageTypes:GetCharFromStatusEffect(damageInfo.DamageType)
    local damageSource = damageInfo.Source
    local maxHealth = self:GetMaxHealth()
    local decayedDamage = damageInfo.DecayedDamage and math.round(damageInfo.DecayedDamage) or 0
    local finalDamage = self:GetCalculatedDamage(damage, damageInfo)
    local attackType = damageInfo.AttackType or "Default"

    -- Shield
    local canDamageShild = UnitUtils:CanDamageShield(damageInfo)
    local shieldDamage = canDamageShild and (damageInfo.ShieldDamage or 1) or 0
    -- IgnoreShield hits go past the shield to health, leaving the shield as it was
    local currentShield = if damageInfo.IgnoreShield then 0 else self:GetShield()

    if currentShield > 0 and shieldDamage <= 0 then
        return takenDamageInfo
    end

    if currentShield > 0 then
        local newShieldHealth = math.clamp(currentShield - shieldDamage, 0, currentShield)
        local dealtShieldDamage = math.round(math.min(currentShield, shieldDamage))

        self:SetShield(newShieldHealth)
        self:AddDamageSource(damageSource, dealtShieldDamage)
        self:DisplayDamageIndicator("Shld", dealtShieldDamage)
        takenDamageInfo.TakenShieldDamage = dealtShieldDamage

        local shieldBypass = damageInfo.ShieldBypass or 0
        if shieldBypass <= 0 then
            return takenDamageInfo
        end
        finalDamage *= shieldBypass
    end

    -- Overhealth IgnoreModifiers hits go past overhealth to health, leaving it as it was
    -- (like IgnoreShield)
    local currentOverhealth = if damageInfo.IgnoreModifiers then 0 else self:GetOverhealth()
    if currentOverhealth > 0 then
        local newOverhealthHealth = math.clamp(currentOverhealth - finalDamage, 0, currentOverhealth)
        local dealtOverhealthDamage = math.round(math.min(currentOverhealth, finalDamage))

        self:SetOverhealth(newOverhealthHealth)
        self:AddDamageSource(damageSource, dealtOverhealthDamage)
        self:DisplayDamageIndicator("Ovrh", dealtOverhealthDamage)
        takenDamageInfo.TakenDamage = dealtOverhealthDamage
        takenDamageInfo.TakenOverhealthDamage = dealtOverhealthDamage
        return takenDamageInfo
    end

    -- Decayed health
    if damageInfo.AttackType == "Default" or damageInfo.AttackType == "FollowUp" then
        local decayedHealth = self:GetDecayedHealth()
        finalDamage = math.round(finalDamage + decayedHealth)
        self:SetDecayedHealth(0)
    end

    -- Decayed Damage
    if decayedDamage then
        local decayedHealth = self:GetDecayedHealth()
        self:SetDecayedHealth(decayedHealth + decayedDamage)
    end

    -- Health
    local newHealth = math.clamp(currentHealth - finalDamage, 0, maxHealth)
    local dealtDamage = math.round(math.min(currentHealth, finalDamage) * 100) / 100

    self:SetHealth(newHealth, damageTypeId)
    local isNewAttack = isNewAttackFromSameUnit(self, damageInfo)
    self:DisplayDamageIndicator(damageTypeId, dealtDamage, (damageInfo.TotalTicks or 1) > 1 or isNewAttack)
    self:AddDamageSource(damageSource, dealtDamage)
    self:IncrementTakenDamageObjective(damageInfo.Owner, dealtDamage, damageInfo)

    takenDamageInfo.RemainingHealth = newHealth
    takenDamageInfo.TakenDamage = dealtDamage
    DeathAttribution.Capture(self, currentHealth, newHealth, damageSource)

    self.Damaged:Fire(damageInfo, takenDamageInfo)

    -- Some enemies regen to max when health reaches 0, so we need to defer :Die
    self.Maid.PendingDeath = task.defer(function()
        if self.Alive and self:GetHealth() < 1 then
            self:Die(damageInfo)
        end
    end)

    return takenDamageInfo
end

-- // Movement
function Enemy.UpdateReversedState(self: Class)
    local isReversed = false

    for effectName in self.Replica.Data.StatusEffects do
        local effectInfo = Information.StatusEffects.Effects[effectName]
        if not effectInfo then
            continue
        end

        if effectInfo.Reverse then
            isReversed = true
            break
        end
    end

    if self.Replica.Data.Reversed and not isReversed then
        self.PathProgress = math.abs(self.PathProgress - 1)
        self.LastServerUpdate = tick()
        self.LastClientUpdate = tick()

        self.Replica:Set({ "Reversed" }, nil)
        self.ReversedStateUpdated:Fire()
        self:UpdatePosition(false, true, true)
    elseif not self.Replica.Data.Reversed and isReversed then
        self.PathProgress = 1 - self.PathProgress
        self.LastServerUpdate = tick()
        self.LastClientUpdate = tick()

        self.Replica:Set({ "Reversed" }, true)
        self.ReversedStateUpdated:Fire(true)
        self:UpdatePosition(true, true, false)
    end
end

function Enemy.GetSlowMulti(self: Class): number
    if self.SlowImmunity then
        return 0
    end

    local maxSlow = 0

    -- Status effect slow
    for _, statusEffectData in self.StatusEffects do
        local speedScaling = statusEffectData.SpeedScaling
        if speedScaling and speedScaling > maxSlow then
            maxSlow = speedScaling
        end
    end

    -- Debuff slow
    local speedDebuff = self:GetDebuffMultiplier("Speed")
    if speedDebuff > maxSlow then
        maxSlow = speedDebuff
    end

    return math.min(maxSlow, 0.99)
end

-- // Speed
function Enemy.GetCalculatedSpeed(self: Class): number
    if self.IsFrozen or self.Replica.Data.SoulFurnaceConcert then
        return 0
    end
    local isForced, baseSpeed = EnemyUtils:GetBaseSpeed(self.Replica.Data)
    if isForced then
        return baseSpeed
    end

    local slowMulti = self:GetSlowMulti()
    local finalSpeed = baseSpeed * (1 - slowMulti)
    local gameSpeed = self.TimeManager.Speed

    return finalSpeed * gameSpeed
end

function Enemy.SetSpeed(self: Class, speed: number)
    self.Replica:Set({ "Speed" }, speed)
end

function Enemy.SetDefaultSpeed(self: Class, speed: number)
    self.Replica:Set({ "DefaultSpeed" }, speed)
    self:UpdateSpeed()
end

function Enemy.UpdateSpeed(self: Class)
    local newSpeed = self:GetCalculatedSpeed()
    local currentSpeed = self.Replica.Data.Speed

    if currentSpeed ~= newSpeed then
        self.Replica:Set({ "Speed" }, newSpeed)
    end
end

function Enemy.SetForcedCFrame(self: Class, cframe: CFrame?)
    self.Replica:Set({ "ForcedCFrame" }, cframe)
end

function Enemy.GetWaypointIndex(self: Class)
    return self.Replica.Data.WaypointIndex
end

-- Snap the enemy to a point on its path and replicate it so clients snap too.
-- PathProgress is otherwise only replicated on spawn and death; the client listens for it
-- to force-update the model.
function Enemy.SetPathPosition(self: Class, waypointIndex: number, pathProgress: number)
    self.PathProgress = math.clamp(pathProgress, 0, 1)
    self.LastServerUpdate = tick()
    self.LastClientUpdate = tick()

    self.Replica:Set({ "WaypointIndex" }, waypointIndex)
    self.Replica:Set({ "PathProgress" }, self.PathProgress)
end

function Enemy.GetCFrame(self: Class)
    local replicaData = self.Replica.Data

    return replicaData.ForcedCFrame
        or EnemyUtils:GetCFrame(
            replicaData.MapID,
            replicaData.PathIndex,
            replicaData.WaypointIndex,
            self.PathProgress,
            EnemyUtils:IsReversed(replicaData)
        )
end

function Enemy.ConnectMovement(): RBXScriptConnection
    local connection = RunService.Heartbeat:Connect(function()
        for _, enemy in activeEnemies do
            if not enemy or not next(enemy) then
                continue
            end
            if not enemy.Replica then
                continue
            end
            if not enemy.Replica:IsActive() then
                continue
            end
            if enemy.Replica.Data.Finished then
                continue
            end
            enemy:UpdatePosition()
        end
    end)

    return connection
end

-- function Enemy.StartMovement(self: Class) local connection =
-- RunService.Heartbeat:Connect(function() if not self.Replica then return end if not
-- self.Replica:IsActive() then return end if self.Replica.Data.Finished then return end
-- self:UpdatePosition() end)

--  self.Maid.Movement = connection end

function Enemy.Visualize(self: Class)
    -- Visualizer
    local goalCFrame = self:GetCFrame()
    self.Maid.Visualizer = nil

    if goalCFrame then
        local part = Instance.new("Part")
        part.Parent = game.Workspace
        part.Anchored = true
        part.CFrame = goalCFrame
        part.CanCollide = false
        part.CanQuery = false
        part.Color = Color3.new(1, 0, 0.0156863)
        part.Size = Vector3.new(1, 5, 1)
        part.Material = Enum.Material.Neon
        part.Transparency = 0
        self.Maid.Visualizer = part
    end
end

function Enemy.UpdatePosition(
    self: Class,
    forceReverse: boolean?,
    forceServerUpdate: boolean?,
    forceClientUpdate: boolean?
)
    local now = tick()
    local shouldUpdateServer = forceServerUpdate or now - self.LastServerUpdate >= SERVER_UPDATE_LIMIT
    if not shouldUpdateServer then
        return
    end

    local elapsed = now - self.LastServerUpdate
    self.LastServerUpdate = now

    local replicaData = self.Replica.Data
    if replicaData.ForcedCFrame then
        return
    end

    local currentWaypoint = self:GetWaypointIndex()
    local nextWaypoint = currentWaypoint + 1
    local isReversed = EnemyUtils:IsReversed(replicaData)

    local mapId = self:GetMapID()
    local mapClass = Nodes.GET_MAP_CLASS:InvokeSelf(mapId)
    local pathIndex = replicaData.PathIndex
    local path = mapClass:GetPath(pathIndex)
    if not path then
        self:Finish()
        return
    end

    if isReversed then
        currentWaypoint, nextWaypoint = nextWaypoint, currentWaypoint
    end

    local currentWaypointPosition = path[currentWaypoint]
    local nextWaypointPosition = path[nextWaypoint]
    if isReversed and (not currentWaypointPosition or not nextWaypointPosition) then
        return
    end

    if not nextWaypointPosition then
        self:Finish()
        return
    end

    currentWaypointPosition *= Vector3.new(1, 0, 1)
    nextWaypointPosition *= Vector3.new(1, 0, 1)

    local distance = (currentWaypointPosition - nextWaypointPosition).Magnitude
    local speed = replicaData.Speed

    local lastPathProgress = self.PathProgress
    local newPathProgress = math.clamp(lastPathProgress + (speed * elapsed / distance), 0, 1)

    self.PathProgress = newPathProgress
    local goalReached = self.PathProgress >= 1 -- it was decrementing waypoint every tick

    -- local goalReached = isReversed and self.PathProgress <= 0 or self.PathProgress >= 1

    if goalReached then
        if isReversed then
            if nextWaypoint <= 1 then
                return
            end
            self.Replica:Set({ "WaypointIndex" }, nextWaypoint - 1)
        else
            self.Replica:Set({ "WaypointIndex" }, nextWaypoint)
        end

        self.PathProgress = 0
        self:FireHook("WaypointReached", self:GetWaypointIndex())
    end

    -- Visualize(self:GetCFrame(), Vector3.new(1,1,1))
end

-- // Attack
function Enemy.StunUnit(self: Class, target: Types.Stunnable, stunInfo: Types.StunInfo)
    local duration = stunInfo.Duration or 1

    target:Stun({
        Duration = duration,
        Source = self:GetId(),
        SourceType = "Enemy"
    })
end

function Enemy.Rewind(self: Class, capacityName: string, capacity: number)
    if self.RewindImmunity then
        return
    end

    local rewindCount = self:GetAttribute(capacityName) or 0
    if rewindCount >= capacity then
        return
    end

    self.PathProgress = 0
    self.Replica:Set({ "WaypointIndex" }, 1)
    self:SetAttribute(capacityName, rewindCount + 1)
end

function Enemy.CastHitbox(self: Class, params: HitboxParams): { [number]: {}? }
    local result = {}
    local allUnits = Nodes.GET_ALL_UNITS:InvokeSelf()
    local enemyCFrame = self:GetCFrame()
    local radius = params.Radius or 5

    for unitId, unitClass in allUnits do
        local unitReplicaData = unitClass.Replica.Data
        local unitCFrame = unitReplicaData.CFrame

        if unitClass:GetGameID() ~= self:GetGameID() then
            continue
        end

        if unitClass:GetMapID() ~= self:GetMapID() then
            continue
        end

        if (enemyCFrame.Position - unitCFrame.Position).Magnitude <= radius then
            table.insert(result, unitClass)
        end
    end

    return result
end

-- // Quest/Takedowns destribution
function Enemy.GetAssistedUnits(self: Class): { [UnitClass]: true }
    local takenDamageInfo = self.TakenDamage
    local output = {}

    for replicaId, dealtDamage in takenDamageInfo do
        local unit: UnitClass? = Nodes.GET_GAME_UNIT_FROM_ID:InvokeSelf(replicaId)
        if not unit then
            continue
        end

        output[unit] = true
    end
    return output
end

function Enemy.GetAssistedPlayers(self: Class, assistedUnits: { [Player]: true }?)
    local assistedUnits = assistedUnits or self:GetAssistedUnits()
    local output = {}

    for unit in assistedUnits do
        local owner = unit:GetOwner()
        if owner then
            output[owner] = true
        end
    end
    return output
end

function Enemy.DistributeTakedowns(self: Class, units: { [UnitClass]: true })
    local takenDamageInfo = self.TakenDamage
    local replicaData = self.Replica.Data

    for unit in units do
        -- Takedowns
        unit.Takedown:Fire(1, self)
        if not self.Sandbox then
            unit:AddTakedowns(1)
        end
    end
end

function Enemy.DistributeKills(self: Class, units: { [UnitClass]: true })
    local takenDamageInfo = self.TakenDamage
    local replicaData = self.Replica.Data
    local owners = {}

    for unit in units do
        local owner = unit:GetOwner()
        local gamePlayer = unit.GamePlayerClass
        if not self.Sandbox and gamePlayer and not table.find(owners, owner) then
            gamePlayer.EnemyKilled:Fire(self)
            table.insert(owners, owner)
        end
    end

    return owners
end

function Enemy.GetTakenDamage(self: Class): number
    local total = 0
    for _, damage in self.TakenDamage do
        total += damage
    end
    return total
end

function Enemy.DistributeDrops(self: Class, players: { [Player]: true })
    if self.Sandbox then
        return
    end

    local gameClass = self.GameClass
    local gameParams = gameClass and gameClass:GetParameters()

    if gameClass and gameParams then
        local modelName = self:GetModelName()
        local rewardList = Information.EnemyDrops:GetSpecificDrops(modelName, {
            MapName = gameParams.MapName,
            ActName = gameParams.ActName,
            Gamemode = gameParams.Gamemode,
            Type = gameParams.Type,
            Difficulty = gameParams.Difficulty
        })

        for player in players do
            local gamePlayer = gameClass.GamePlayers[player]
            if not gamePlayer then
                continue
            end
            if gameClass.CanReceiveRewards and not gameClass:CanReceiveRewards(player) then
                continue
            end

            local playerRewardList = rewardList
            local playerClass = gamePlayer.PlayerClass
            if
                playerClass
                and playerClass:HasMapCompleted(
                    gameParams.Gamemode,
                    gameParams.MapName,
                    gameParams.ActName,
                    gameParams.Difficulty
                )
            then
                playerRewardList = {}
                for _, dropInfo in rewardList do
                    if dropInfo.FirstTimeReward then
                        continue
                    end
                    table.insert(playerRewardList, dropInfo)
                end
            end

            gamePlayer:TryRewardDrops(playerRewardList, gameParams)
        end
    end
end

function Enemy.IncrementObjectives(self: Class, units: { [UnitClass]: true })
    if self.Sandbox then
        return
    end

    local takenDamageInfo = self.TakenDamage
    local replicaData = self.Replica.Data
    local enemyTypeKey = self:GetTypeKey()

    for unit in units do
        local owner = unit:GetOwner()
        -- local gameClass = Nodes.PLAYER_GET_CURRENT_GAME:InvokeSelf(owner)
        local gameClass = unit.GameClass
        if not owner or not gameClass then
            continue
        end

        -- Quest objectives
        local gameParams = gameClass:GetParameters()
        Nodes.QUEST_INCREMENT_OBJECTIVE:FireSelf(owner, "Takedowns", 1, {
            AssetName = unit:GetUnitName(),

            MapName = gameParams.MapName,
            ActName = gameParams.ActName,
            Gamemode = gameParams.Gamemode,
            Difficulty = gameParams.Difficulty,

            EnemyModelName = replicaData.ModelName,
            EnemyName = replicaData.Name,
            EnemyType = replicaData.Type,
            EnemyTypeKey = enemyTypeKey,
            EnemyModifiers = replicaData.Modifiers,
            IsBoss = string.find(replicaData.Type, "Boss") ~= nil
        }, 0.5)

        Nodes.SESSION_QUEST_INCREMENT_OBJECTIVE:FireSelf(owner, "EnemyKilled", 1, {
            EnemyType = string.find(replicaData.Type, "Miniboss") and "Miniboss"
                or string.find(replicaData.Type, "Boss") and "Boss"
                or "Normal"
        })

        -- warn("[QuestDebug]") warn("Type:",replicaData.Type) warn("IsBoss:",
        -- string.find(replicaData.Type, "Boss") ~= nil) warn("MapName:",
        -- gameParams.MapName) warn("Gamemode:", gameParams.Gamemode)
    end
end

function Enemy.AddToIndex(self: Class, players: { [Player]: true })
    if self.Sandbox then
        return
    end

    local modelName = self.SpawnInfo.ModelName
    if not modelName then
        return
    end

    local enemyListInfo = Information.Enemies.List[modelName]
    if enemyListInfo and enemyListInfo.Hidden then
        return
    end

    local replicaData = self.Replica.Data
    local enemyType = replicaData.Type
    local enemyTypeKey = Information.Enemies:GetEnemyTypeKey(enemyType)
    local chance = Information.Enemies:GetIndexChance(enemyTypeKey)

    for player in players do
        local playerClass = PlayerClasses[player]
        if not playerClass or playerClass:HasIndex("Enemy", modelName) then
            continue
        end

        local success = math.random() <= (chance / 100)
        if not success then
            continue
        end

        playerClass:AddToIndex("Enemy", modelName)
    end
end

function Enemy.GetBattlepassEXP(self: Class)
    return self.SpawnInfo.BattlepassEXP or "BattlepassEXP"
end

function Enemy.GetBattlepassEXPAmount(self: Class)
    return self.SpawnInfo.BattlepassEXPAmount or 15
end

function Enemy.GetBattlepassEXPDropRate(self: Class)
    return self.SpawnInfo.BattlepassExpDropRate or 0.05
end

function Enemy.GetBattlepassGuaranteedTypes(self: Class)
    return self.SpawnInfo.BattlepassGuaranteedTypes or { "Elite", "Boss" }
end

function Enemy.DistributeBattlepassEXP(self: Class, players: { [Player]: true })
    if self.Sandbox then
        return
    end

    local enemyType = self:GetTypeKey()
    local expName = self:GetBattlepassEXP()
    local expAmount = self:GetBattlepassEXPAmount()
    for player in players do
        Nodes.ADD_BATTLEPASS_EXP:FireSelf(player, expName, expAmount)
    end
end

function Enemy.HandleBattlepassEXP(self: Class)
    if self.Sandbox or self.SpawnInfo.IgnoreBattlepassEXP then
        return
    end

    local enemyType = self:GetTypeKey()
    local guaranteedTypes = self:GetBattlepassGuaranteedTypes()
    if table.find(guaranteedTypes, enemyType) or math.random() < self:GetBattlepassEXPDropRate() then
        local expName = self:GetBattlepassEXP()
        self.Replica:Set({ "BattlepassEXP" }, expName)
    end
end

-- // Destroying
function Enemy.HandleDeath(self: Class, assistedUnits: { [UnitClass]: true }, assistedPlayers: { [Player]: true })
    self:DistributeTakedowns(assistedUnits)
    self:DistributeKills(assistedUnits)
    self:IncrementObjectives(assistedUnits)
    self:AddToIndex(assistedPlayers)

    if self:HasBattlepassEXP() then
        self:DistributeBattlepassEXP(assistedPlayers)
    end

    self:DistributeDrops(assistedPlayers)
end

function Enemy.Finish(self: Class)
    -- A gamemode can consume a leak without destroying or counting this enemy.
    local gameClass = self.GameClass
    if gameClass and gameClass.TryHandleEnemyFinish and gameClass:TryHandleEnemyFinish(self) then
        return
    end

    local health = self:GetHealth()
    self.Replica:Set({ "Finished" }, true)
    self.Finished:Fire(health)

    if self.Destroy then
        self:Destroy()
    end
end

function Enemy.Die(self: Class, damageInfo: Types.DamageInfo?)
    if not self.Alive then
        return
    end

    local damageInfo = damageInfo or {} :: Types.DamageInfo
    local assistedUnits = self:GetAssistedUnits()
    local assistedPlayers = self:GetAssistedPlayers()

    self.Alive = false

    local finisher = self.PerformanceFinisher
    local source = if finisher and self:GetHealth() < 1 then finisher.Source else damageInfo.Source
    local statsSuccess, statsError = pcall(DeathAttribution.Record, assistedUnits, source, self.TakenDamage)
    if not statsSuccess then
        warn(statsError)
    end

    -- The unit that landed the killing hit. Summons and DoTs deal damage under their
    -- unit's ID, so they count for it. Fired before takedowns, so Takedown listeners can
    -- tell a kill from an assist
    for unit in assistedUnits do
        if source ~= nil and tostring(unit.ID) == tostring(source) then
            self.Killer = unit
            break
        end
    end
    if self.Killer then
        self.Killer.Killed:Fire(self, damageInfo)
    end

    local success, result = pcall(function()
        return self:HandleDeath(assistedUnits, assistedPlayers)
    end)
    if not success then
        warn(result)
    end

    self.Died:Fire(damageInfo, assistedUnits, assistedPlayers)
    self.Replica:Set({ "PathProgress" }, self.PathProgress)
    self:FireHook("OnDeath", damageInfo, assistedUnits, assistedPlayers)
    self:Destroy()
end

function Enemy.Destroy(self: Class)
    closingDamageEnemies[self] = true
    damageIndicatorBatcher:FlushEnemy(self, os.clock())
    self.Destroyed:Fire()
    self.Maid:Destroy()
    EnemyStream:FlushReplica(self.Replica)
    self.Replica:Destroy()
    closingDamageEnemies[self] = nil
    table.clear(self :: any)
    setmetatable(self :: any, nil)

    -- IDK
    self = { Alive = false }
end

return Enemy
