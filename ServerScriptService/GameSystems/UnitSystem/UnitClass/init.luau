local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")

const HookDispatch = require("@self/HookDispatch") :: {
    add: <Args..., Results...>({}, string, (Args...) -> Results...) -> () -> (),
    beforeBuffReceived: <Args..., Results...>({}, (Args...) -> Results...) -> ...unknown,
    beforeDamageDealt: <Args..., Results...>({}, (Args...) -> Results...) -> ...unknown,
    fire: ({}, string, ...unknown) -> ()
}
local Information = require(ReplicatedStorage.Shared.Information)
local Maid = require("@packages/Maid")
local Nodes = require(ReplicatedStorage.Nodes)
local ReplicaUtils = require(ReplicatedStorage.Shared.ReplicaUtils)
local Signal = require("@packages/Signal")
local TableUtils = require(ReplicatedStorage.Shared.Utils.Table)
local TimeManager = require(ReplicatedStorage.Shared.TimeManager)
local Types = require(ReplicatedStorage.Shared.Types)
local UnitUtils = require(ReplicatedStorage.Shared.UnitUtils)
local Utils = require(ReplicatedStorage.Shared.Utils)
local PassiveDirectory = ServerScriptService.GameSystems.UnitSystem.UnitClass.Passives
local AbilityDirectory = ServerScriptService.GameSystems.UnitSystem.UnitClass.Abilities

-- Classes
local AbilityUses = require(script.AbilityUses)
local BuffClass = require(ServerScriptService.GameSystems.BuffSystem.BuffClass)
local CooldownClass = require(ServerScriptService.GameSystems.CooldownSystem.CooldownClass)
local CounterClass = require(ServerScriptService.GameSystems.CounterSystem.CounterClass)
local EnemyClass = require(ServerScriptService.GameSystems.EnemySystem.EnemyClass)
local GrantedPassives = require(script.GrantedPassives)
local MeterClass = require(ServerScriptService.GameSystems.MeterSystem.MeterClass)
local PlayerClasses = require(ServerStorage.Modules.PlayerClasses)
local SharedBuffClass = require(ServerScriptService.GameSystems.BuffSystem.SharedBuffClass)
local ShownStatusEffects = require(script.ShownStatusEffects)
local StatusEffectClass = require(ServerScriptService.GameSystems.StatusEffectSystem.StatusEffectClass)
local TimerClass = require(ServerScriptService.GameSystems.TimerSystem.TimerClass)
local UnitModes = require(script.UnitModes)
local UnitModifiers = require(script.UnitModifiers)

local ReplicaService = require("@game/ServerStorage/Modules/ReplicaServerBindings")
local replicaToken = ReplicaService.Token("GameUnit")
local activeUnits = {}

local SELL_MULTIPLIER = 1 / 4
local TRY_INTERVAL = 1 / 10
local MIN_ATTACK_DELAY = 0.1

-- Keep deferred damage tasks cancellable while pending and release them when done.
local function deferOwned<Args..., Results...>(maid: Maid.Class, callback: (Args...) -> Results..., ...: Args...): thread
    local taskId
    local thread
    thread = coroutine.create(function(...: Args...)
        local success, message =
            xpcall(callback :: (Args...) -> ...unknown, debug.traceback :: (string?) -> string, ...)
        -- Detach without invoking Maid cleanup on this running coroutine.
        if maid._tasks[taskId] == thread then
            maid._tasks[taskId] = nil
        end
        if not success then
            error(message, 0)
        end
    end)

    -- Ownership exists before the first scheduled resume.
    taskId = maid:GiveTask(thread)
    task.defer(thread, ...)
    return thread
end

local Unit = {}
Unit.__index = Unit

-- Fires for every unit made, clones and sub-units included (GameClass.UnitAdded only has
-- placed units). Its subclass hasn't finished setting it up yet
Unit.Created = Signal.new() :: Signal.Signal<Class>

-- "Infinite range" for TargetRange and hitbox ranges. Finite, since Line/Full hitboxes
-- are sized from it
Unit.INFINITE_RANGE = 99_999

-- Enemy Types
export type Enemy = EnemyClass.Class
export type EnemyInfo = EnemyClass.EnemyInfo

-- StatusEffect Types
export type StatusEffect = StatusEffectClass.Class
export type StatusEffectParams = StatusEffectClass.Parameters

-- Buff Types
export type Buff = BuffClass.Class
export type BuffParams = BuffClass.Parameters
export type Signal<Args...> = Signal.Signal<Args...>
-- Payload for the BeforeBuffReceived veto hook. Listeners set Canceled to refuse the buff
-- before it is wired.
export type BuffReceiveData = {
    Buff: BuffClass.Class,
    Source: string?,
    IsDebuff: boolean,
    Canceled: boolean,
    CancelReason: string?,
    RedirectTo: Class?
}
export type SharedBuff = SharedBuffClass.Class
export type SharedBuffParameters = SharedBuffClass.Parameters

-- Transformation Types
export type TransformationData = {
    TransformationName: string,
    Yield: boolean?,
    VFXName: string?,
    SkillName: string?,
    CancelAttack: boolean?,
    WaitForAttack: boolean?,
    Maid: Maid.Class?
}

-- Types
export type Parameters = {
    Owner: Player,
    CFrame: CFrame,
    Scale: number?,
    UnitData: Types.UnitData,
    UnitID: Types.UnitID,

    SkinName: string?,
    AccessoryName: string?,

    EquipmentData: {
        [number]: {}
    }?,

    GameID: string?,
    MapID: string?,
    GamePlayerID: string,
    TimeManager: TimeManager.Class?,
    MaxUpgrade: number?,
    SelectedOnPlacement: boolean?,
    TargetPriority: string?,
    Tags: { string }?,
    CanRelocate: boolean?,
    CanNeverRelocate: boolean?,

    IsClone: boolean?,
    IsSubUnit: boolean?,
    IsPhantom: boolean?,
    Hidden: boolean?,
    HiddenUnitManager: boolean?,

    Upgrade: number?,

    DisabledAbilities: {}?,
    DisabledPassives: {}?,

    AbilitiesDisabled: boolean?,
    PassivesDisabled: boolean?,

    AccessoryDisabled: boolean?,
    SkinDisabled: boolean?,

    DisablePlacementSound: boolean?,
    Unsellable: boolean?,
    Unupgradeable: boolean?,

    GamePlayerClass: any,
    GameClass: any,
    MapClass: any
}

export type CloneParameters = Parameters & {
    BaseStatDerivations: { [Types.StatName]: number }?
}

export type AbilityInfo = {
    Cooldown: number,
    CooldownType: string
}

export type RelocateGrant = {
    Cooldown: number?, -- seconds after each relocation before the grant is ready again
    Instant: boolean?, -- teleports instead of walking
    OnRelocate: ((fromCFrame: CFrame, toCFrame: CFrame) -> ())?
}

export type AttackParams = {
    SkillName: string?,
    TargetId: string?,
    StrictTarget: boolean?, -- cancels the attack instead of retargeting if TargetId is no longer valid
    HitboxType: string?,
    HitboxSize: number?,
    Range: number?,
    ExtraHitboxes: { UnitUtils.HitboxOverride }?, -- cast on top of the main hitbox; each enemy is hit once
    TargetingType: string?,
    TargetRange: number?, -- searches for the target this far (e.g. INFINITE_RANGE), and is the hitbox Range unless Range is set

    KeepTarget: boolean?,
    IgnoreTarget: boolean?,
    TargetCFrame: CFrame?,
    OriginCFrame: CFrame?,
    TargetUnit: Class?,
    HitsUnits: boolean?,

    VFXName: string?,
    StatusEffects: { [string]: Types.StatusEffectInfo }?,
    IgnoreCachedHitbox: boolean?,
    IgnoreAnimationLock: boolean?,
    -- Once started, lets go of the unit so its next attack can start (after SPA) while
    -- this one keeps firing. Always gives the target back, so KeepTarget doesn't apply
    AllowOverlap: boolean?,
    TrackTarget: boolean?, -- ticks hit where the target is now (or was last seen), not where it was at the start
    AttackCycles: { [string]: number }?, -- this attack's position in each PassiveUtils:AttackCycle

    Ticks: number?,
    AttackSpeed: number?,
    Damage: number?,
    DamageMultiplier: number?, -- multiplies this attack's damage after every stat source (buffs, trait, level, element...)
    -- Buffs for this attack only: added into the unit's buffs (same maths) when it works
    -- out its damage and hitbox size as it starts. Damage / HitboxSize set here take
    -- priority over them
    Buffs: { { Stat: string, Value: number, Type: string? } }?,
    IsCrit: boolean?,
    AttackType: Types.UnitAttackType?
}

export type AttackEventData = {
    AttackId: string, -- pairs an attack's AttackStarted with its AttackEnded when attacks overlap
    TargetId: string,
    AttackDelays: {},
    HitboxResult: {},
    IsCrit: boolean,
    AttackParams: AttackParams
}

export type AttackListener = (string, string, AttackEventData) -> ()
export type AttackSignalParams = Signal.Signal<string, string, AttackEventData>

export type QueuedAttack = {
    SkillName: string?,
    AttackParams: AttackParams?,

    Started: Signal.Signal<>,
    Stopped: Signal.Signal<>,
    Maid: Maid.Class,
    HasStarted: boolean? -- set once it has a target and starts playing (just before Started fires)
}

type Unit = typeof(setmetatable(
    {} :: {
        ClassName: string,
        Parameters: Parameters,
        Replica: ReplicaService.Replica,
        PlayerClass: PlayerClasses.Class?,
        TimeManager: TimeManager.Class, -- this unit's own clock: match time x the unit's time scales (see AddTimeScale)
        MatchTimeManager: TimeManager.Class, -- the match's clock, for anything that outlives or sits outside the unit

        AttackLoopPaused: number?,
        QueuedAttacks: { [number]: {} },
        ReleasedAttacks: { [Maid.Class]: true }, -- AllowOverlap attacks still firing after letting go of the unit
        SearchingTarget: boolean?,
        Signals: { [string]: Signal.Signal<> },
        Meters: { [string]: MeterClass.Class },
        Timers: { [string]: TimerClass.Class },
        Counters: { [string]: CounterClass.Class },
        Modes: { [string]: UnitModes.Class },
        AppliedBuffs: { BuffClass.Class },
        ReceivedBuffs: { BuffClass.Class },
        AppliedStatusEffects: { StatusEffectClass.Class },
        Hooks: { [string]: { (...any) -> ...any } },
        Clones: { [number]: Class },
        MetaData: { [string]: any? },
        LinkedUnits: { [number]: Class? },
        PerformanceOwner: Class?,

        BaseStats: Types.UpgradeStats,
        OverridedStats: { [string]: number },
        OverridedBaseStats: { [string]: number },

        ID: string?,
        PlacedAt: number?,
        GamePlayerClass: any,
        GameClass: any,
        MapClass: any,
        PlacementParams: Parameters,
        LastAttackTime: number,
        -- When MakeStunImmune's timed immunity ends; nil while not immune or immune with
        -- no timer
        StunImmuneEndTime: number?,
        SellableOverride: boolean?,
        MoveToken: {}?,
        -- Set only while MoveToCFrame is applying its CFrame, so followers can walk with
        -- this unit
        PendingWalkSpeed: number?,
        -- Where this unit's path summons start when not placed explicitly (see
        -- PassiveUtils:SpawnSummon)
        SummonSpawnRule: "EndOfRange"?,
        -- Relocation: allowed by the game mode, granted by the unit's kit, and the
        -- grant's cooldown
        RelocateEnabled: boolean?,
        RelocateGrant: RelocateGrant?,
        RelocateOnCooldown: boolean?,

        MeterAdded: Signal.Signal<string, MeterClass.Class>,
        CounterAdded: Signal.Signal<string, CounterClass.Class>,
        TimerAdded: Signal.Signal<string, TimerClass.Class>,

        AttributeChanged: Signal.Signal<string, any?>,
        AttackCritted: Signal.Signal<>,
        AttackStarting: Signal.Signal<string, any, any>,
        AttackStarted: AttackSignalParams,
        AttackStopped: Signal.Signal<>,
        AttackTicked: Signal.Signal<string, any, any>,
        AttackEnded: AttackSignalParams,
        DealtDamage: Signal.Signal<number, EnemyClass.Class, Types.TakenDamageInfo>,
        TotalDamageAdded: Signal.Signal<number>,
        StatusEffectApplied: Signal.Signal<EnemyClass.Class, StatusEffectClass.Class, Types.UnitStatusEffectInfo>,
        StatusEffectReceived: Signal.Signal<StatusEffectClass.Parameters>,
        TargetPriorityChanged: Signal.Signal<string, string>,
        Stunned: Signal.Signal<Types.StunInfo>,
        Transformed: Signal.Signal<string>,

        BuffApplied: Signal.Signal<BuffClass.Class>,
        BuffReceived: Signal.Signal<BuffClass.Class, Class>,
        BuffRemoved: Signal.Signal<BuffClass.Class>,

        TagAdded: Signal.Signal<string>,
        TagRemoved: Signal.Signal<string>,

        -- current, next upgrade stats
        CFrameChanged: Signal.Signal<CFrame>,
        StatsChanged: Signal.Signal<Types.UnitStats, Types.UnitStats?>,
        AbilityRemoved: Signal.Signal<string>,

        AbilityUsed: Signal.Signal<string, AbilityInfo>,
        Upgraded: Signal.Signal<number>,
        Upgrading: Signal.Signal<number>,
        Killed: Signal.Signal<EnemyClass.Class, Types.DamageInfo>, -- landed the killing hit (see Enemy.Killer)
        Assisted: Signal.Signal<>,
        Takedown: Signal.Signal<number>,
        Destroyed: Signal.Signal<>,
        Destroying: Signal.Signal<>,
        IsDestroying: boolean?,

        Maid: Maid.Class
    },
    Unit
))
export type Class = Unit
export type Maid = Maid.Class
-- Constructor
function Unit.new(params: Parameters): Class
    const tags: { [string]: boolean } = {}
    for _, tagName in params.Tags or {} do
        tags[tagName] = true
    end
    local timeManager = params.TimeManager
    local speed = timeManager and timeManager.Speed or 1
    local self: Unit = setmetatable({
        Replica = ReplicaService.New({
            Token = params.ReplicaToken or replicaToken,
            WriteLib = ReplicatedStorage.ReplicaWriteLib,
            Data = {
                Scale = params.Scale or 1,
                CFrame = params.CFrame,
                Speed = speed,

                UnitID = params.UnitID,
                UnitData = params.UnitData,

                SkinName = not params.SkinDisabled and params.SkinName,
                AccessoryName = not params.AccessoryDisabled and params.AccessoryName,

                EquipmentData = nil,

                Archetype = nil,
                Element = nil,

                Owner = params.Owner,
                GamePlayerID = params.GamePlayerID,
                MaxUpgrade = params.MaxUpgrade,

                Upgrade = params.Upgrade or 0,
                SellValue = 0,
                ModelEffects = {},
                Attributes = {},
                Modes = {},

                CurrentStats = params.CurrentStats or {},
                NextStats = {},

                Abilities = {},
                Passives = {},
                StatusEffects = {},
                Tags = tags,

                Hidden = params.Hidden,
                HiddenUnitManager = params.HiddenUnitManager,
                DisablePlacementSound = params.DisablePlacementSound,

                IsFarm = false,
                IsAttacking = false,
                TargetID = nil,
                TargetPosition = nil,
                TargetPriority = params.TargetPriority or "First",

                IsClone = params.IsClone or params.Clone,
                IsSubUnit = params.IsSubUnit,
                IsPhantom = params.IsPhantom,
                MoveSpeedMultiplier = params.MoveSpeedMultiplier,

                Locked = params.Locked,
                Stunned = nil,
                Moving = nil,
                PlacedAt = nil,
                CanRelocate = params.CanRelocate,

                DisabledAbilities = params.DisabledAbilities or {},
                AbilitiesDisabled = params.AbilitiesDisabled and 1 or 0,

                DisabledPassives = params.DisabledPassives or {},
                PassivesDisabled = params.PassivesDisabled and 1 or 0,

                Unsellable = params.Unsellable,
                Unupgradeable = params.Unupgradeable,

                Kills = 0,
                Assists = 0,
                Takedowns = 0,
                TotalDamage = 0,
                TotalFarmYen = 0,
                SelectedOnPlacement = params.SelectedOnPlacement,

                GameID = params.GameID,
                MapID = params.MapID,
                ID = nil
            }
        }),

        GamePlayerClass = params.GamePlayerClass,
        GameClass = params.GameClass,
        MapClass = params.MapClass,
        --

        ClassName = "Unit",
        ID = nil,
        BaseStats = nil,
        Parameters = params,

        LastAttackTime = 0,
        AttackLoopPaused = 0,
        RelocateEnabled = params.CanRelocate,
        QueuedAttacks = {},
        ReleasedAttacks = {},

        Meters = {},
        Timers = {},
        Counters = {},
        Modes = {},
        Signals = {},

        ReceivedBuffs = {},
        AppliedBuffs = {},
        AppliedStatusEffects = {},
        Hooks = {},
        StatLocks = {}, -- [statName] = lock count, see LockStat
        StatFloors = {}, -- [statName] = { [key]: number }, see SetStatFloor
        Clones = {},
        MetaData = {},
        LinkedUnits = {},

        OverridedStats = {},
        OverridedBaseStats = {},

        PlacementParams = params,
        PlayerClass = PlayerClasses[params.Owner],
        MatchTimeManager = params.TimeManager,

        CounterAdded = Signal.new(),
        MeterAdded = Signal.new(),
        TimerAdded = Signal.new(),

        AttributeChanged = Signal.new(),
        AttackCritted = Signal.new(),
        CFrameChanged = Signal.new(),
        AttackStarting = Signal.new(), -- run every SPA but doesn't mean unit start attacking right after this event
        AttackStarted = Signal.new(), -- actual start of attack
        AttackTicked = Signal.new(),
        AttackEnded = Signal.new(), -- attack naturally ended
        AttackStopped = Signal.new(), -- attack naturally ended, unit got stunned, or anything else caused attack to stop

        TagAdded = Signal.new(),
        TagRemoved = Signal.new(),

        DealtDamage = Signal.new(),
        TotalDamageAdded = Signal.new(),
        StatusEffectApplied = Signal.new(),
        StatusEffectReceived = Signal.new(),
        TargetPriorityChanged = Signal.new(),

        BuffApplied = Signal.new(),
        BuffReceived = Signal.new(),
        BuffRemoved = Signal.new(),

        StatsChanged = Signal.new(),
        AbilityRemoved = Signal.new(),

        AbilityUsed = Signal.new(),
        Stunned = Signal.new(),
        Killed = Signal.new(),
        Assisted = Signal.new(),
        Takedown = Signal.new(),
        Destroyed = Signal.new(),
        Destroying = Signal.new(),
        Upgraded = Signal.new(),
        Upgrading = Signal.new(),
        Transformed = Signal.new(),
        ArchetypeChanged = Signal.new(), -- (newArchetype, oldArchetype), see SetArchetype

        Maid = Maid.new()
    }, Unit)

    local id = tostring(self.Replica.Id)
    self.ID = id
    self.Replica:Set({ "ID" }, id)

    -- Add Signals to maid
    for _, value in self :: any do
        if Signal.Is(value) then
            self.Maid:Add(value)
        end
    end

    if not self.MatchTimeManager then
        self.MatchTimeManager = TimeManager.new()
        self.Maid:GiveTask(self.MatchTimeManager)
    end

    -- The unit's own timing (attacks, local cooldowns, stuns, timers, passives, buffs)
    -- runs on its own clock, so the unit can be slowed or stopped on its own. Destroyed
    -- last, in Destroy
    self.TimeManager = self.MatchTimeManager:Derive()

    -- Released attacks are out of the AttackMaid slot, so they're stopped here instead
    self.Maid:GiveTask(function()
        for releasedMaid in table.clone(self.ReleasedAttacks) do
            releasedMaid:Destroy()
        end
    end)

    -- Clients count the unit's cooldowns, timers, stun and buffs down from match time
    -- (SessionTime), so once the unit's clock leaves match time they're told how to get
    -- from one to the other: unit time = match time x Scale + Offset. Nothing is sent for
    -- a unit that's never been scaled
    local publishedTimeScale = 1
    self.Maid:GiveTask(self.TimeManager.Changed:Connect(function(newSpeed: number)
        self.Replica:Set({ "Speed" }, newSpeed)

        local timeScale = self:GetTimeScale()
        if timeScale == publishedTimeScale then
            return
        end
        publishedTimeScale = timeScale

        self.MatchTimeManager:Advance()
        self.Replica:Set({ "Clock" }, {
            Scale = timeScale,
            Offset = self.TimeManager.Time - self.MatchTimeManager.Time * timeScale
        })
    end))

    self.Replica:Set({ "PlacedAt" }, self.MatchTimeManager.Time)

    if not self.Replica.Data.IsPhantom then
        activeUnits[id] = self
        self.Maid:GiveTask(function()
            activeUnits[id] = nil
        end)
        Unit.Created:Fire(self)
    end

    return self
end

-- // Time Scales this unit's own clock until the returned function is called: 0.5 runs
-- everything on the unit (attacks, local cooldowns, stuns, timers, passives, the buffs it
-- holds) at half speed, 0 stops it. Scales stack by multiplying. Time on enemies and in
-- the world (status effects, zones) isn't affected
function Unit.AddTimeScale(self: Unit, multiplier: number): () -> ()
    return self.TimeManager:AddSpeedMultiplier(multiplier)
end

-- This unit's speed against match time: 1 unless it has time scales
function Unit.GetTimeScale(self: Unit): number
    local timeScale = 1
    for _, multiplier in self.TimeManager.SpeedMultipliers do
        timeScale *= multiplier
    end
    return timeScale
end

-- // Clones
function Unit.IsClone(self: Unit): boolean
    return self.Replica.Data.IsClone == true
end

function Unit.IsSubUnit(self: Unit): boolean
    return self.Replica.Data.IsSubUnit == true
end

function Unit.ConnectStatDerivations(self: Unit, clone: Unit, params: CloneParameters?)
    local params = params or {}
    if not params.BaseStatDerivations or not next(params.BaseStatDerivations) then
        return
    end

    local function updateStats()
        local newStats = {}
        for stat, multiplier in params.BaseStatDerivations do
            newStats[stat] = self:GetBaseStat(stat) * multiplier
        end
        clone:SetOverridedBaseStats(newStats)
    end

    updateStats()
    if not params.IgnoreUpgradeDerivations then
        clone.Maid:Add(self.Upgraded:Connect(updateStats))
    end
end

function Unit.GetSkinName(self: Class): string?
    return self.Replica.Data.SkinName
end

-- Dealt damage of linked units added to original unit total damage Can also make
-- takedowns share BUT it may cause issues with some passives that are based on takedowns
function Unit.AddLinkedUnit(self: Class, otherUnit: Class)
    if not table.find(self.LinkedUnits, otherUnit) then
        local maidIndex = `{otherUnit.ID}Link`
        self.Maid[maidIndex] = otherUnit.TotalDamageAdded:Connect(function(damage)
            self:AddTotalDamage(damage)
        end)

        self.Maid:Add(otherUnit.Destroying:Once(function()
            self:RemoveLinkedUnit(otherUnit)
        end))

        -- Server-only attribution follows the same ownership as linked damage.
        otherUnit.PerformanceOwner = otherUnit.PerformanceOwner or self
        table.insert(self.LinkedUnits, otherUnit)
    end
end

function Unit.RemoveLinkedUnit(self: Class, otherUnit: Class)
    local index = table.find(self.LinkedUnits, otherUnit)
    if not index then
        return
    end

    local maidIndex = `{otherUnit.ID}Link`
    self.Maid[maidIndex] = nil

    if otherUnit.PerformanceOwner == self then
        otherUnit.PerformanceOwner = nil
    end
    table.remove(self.LinkedUnits, index)
end

function Unit.Clone(self: Class, params: CloneParameters?): Class
    local params = params or {}
    local originalParams = self.Parameters or {}

    local cloneParams: Parameters = TableUtils.Merge(params, {
        CFrame = params.CFrame or self:GetCFrame(),
        TargetPriority = params.TargetPriority or self:GetTargetPriority(),
        HiddenUnitManager = params.HiddenUnitManager,
        IsClone = true
    })
    local newParams = TableUtils.Merge(originalParams, cloneParams)

    -- local newClone = Unit.new(newParams)
    local newClone = (getmetatable(self) :: { new: (Parameters) -> Class }).new(newParams)
    self:ConnectStatDerivations(newClone, params)
    self:AddLinkedUnit(newClone)

    Utils:CleanUp(newClone.Meters)
    Utils:CleanUp(newClone.Hooks)

    table.insert(self.Clones, newClone)
    self.Maid:Add(newClone)

    newClone.Maid:Add(function()
        if not self.Clones then
            return
        end
        local index = table.find(self.Clones, newClone)
        if index then
            table.remove(self.Clones, index)
        end
    end)

    return newClone
end

function Unit.IsShiny(self: Unit): boolean?
    local unitData = self:GetUnitData() or {}
    return unitData.Shiny
end

function Unit.HideModel(self: Unit)
    self.Replica:Set({ "Hidden" }, true)
end

function Unit.ShowModel(self: Unit)
    self.Replica:Set({ "Hidden" }, nil)
end

function Unit.HideTraitAura(self: Unit)
    self.Replica:Set({ "TraitAuraHidden" }, true)
end

function Unit.ShowTraitAura(self: Unit)
    self.Replica:Set({ "TraitAuraHidden" }, nil)
end

function Unit.IsModelHidden(self: Unit)
    return self.Replica.Data.Hidden ~= nil
end

function Unit.AddModelEffect(self: Unit, effectName: string)
    local currentEffects = self:GetModelEffects()

    if not table.find(currentEffects, effectName) then
        table.insert(currentEffects, effectName)
        self.Replica:Set({ "ModelEffects" }, currentEffects)
    end
end

function Unit.GetTimePlaced(self: Unit): number
    return self.Replica.Data.PlacedAt
end

function Unit.GetModelEffects(self: Unit)
    return self.Replica.Data.ModelEffects
end

function Unit.GetClone(self: Unit): Class
    return self.Clones[1]
end

function Unit.GetMeters(self: Unit)
    return self.Meters
end
function Unit.GetCounters(self: Unit)
    return self.Counters
end
function Unit.GetTimers(self: Unit)
    return self.Timers
end

function Unit.DestroyClones(self: Unit)
    for _, clone in self.Clones do
        clone:Destroy()
    end
end

function Unit.Initialize(self: Unit)
    if self:IsSupport() then
        self.Replica:Set({ "TargetPriority" }, "None")
    end

    self:UpdateEquipmentData()
    self:SetTypes()

    local startUpgrade = self:GetUpgrade() or 0
    self:SetUpgrade(startUpgrade)
    self:StartAttackLoop()
end

function Unit.SubscribePlayer(self: Unit, player: Player)
    self.Replica:Subscribe(player)
end

function Unit.SubscribePlayers(self: Unit, players: { Player })
    for _, player in players do
        self.Replica:Subscribe(player)
    end
end

function Unit.GetSignal(self: Unit, signalName: string): Signal.Signal<...any>
    local signal = self.Signals[signalName]
    if not signal then
        signal = Signal.new()
        self.Signals[signalName] = signal
        self.Maid:Add(signal)
    end
    return signal
end

function Unit.SetCFrame(self: Unit, cframe: CFrame, forcePlace: boolean?, ...): boolean
    local unitName = self:GetUnitName()
    local gameClass = self.GameClass

    if not gameClass or not next(gameClass) then
        warn(`Gameclass not found!`)
        return false
    end

    local isCFrameValid = forcePlace
        or UnitUtils:IsPlacementAllowed(unitName, cframe, {
            Player = self:GetOwner(),
            GameID = self:GetGameID(),
            MapID = self:GetMapID()
        })

    local isPlacementAllowed = forcePlace
        or gameClass.GameModifiers:CanPlaceUnit({
            Player = self:GetOwner(),
            UnitName = unitName,
            UnitID = self:GetUnitID(),
            PlacementCFrame = cframe,
            GameID = self:GetGameID(),
            MapID = self:GetMapID()
        })

    if isCFrameValid and isPlacementAllowed then
        self.Replica.Data.CFrame = cframe
        self.CFrameChanged:Fire(cframe, forcePlace, ...)

        local thread = task.defer(function()
            self.Replica:Set({ "CFrame" }, cframe)
        end)

        self.Maid.ReplicateCFrameChange = thread
        return true
    end

    return false
end

function Unit.IsMoving(self: Unit): boolean
    return self.Replica.Data.IsMoving ~= nil
end

function Unit.IsLocked(self: Class): boolean
    return self.Replica.Data.Locked
end

function Unit.SetLock(self: Class, state: boolean)
    self.Replica:Set({ "Locked" }, state)
    self:RefreshSellable()
end

function Unit.GetMoveSpeedMultiplier(self: Class): number
    return self.Replica.Data.MoveSpeedMultiplier or 1
end

local MAX_MOVE_DURATION = 10

function Unit.MoveToCFrame(self: Unit, cframe: CFrame, speed: number?, forcePlace: boolean?, ...): boolean
    local previousCFrame = self:GetCFrame()
    self.PendingWalkSpeed = speed or 15
    local isPlaced = self:SetCFrame(cframe, forcePlace, speed, ...)
    self.PendingWalkSpeed = nil
    if not isPlaced then
        return
    end

    -- Set moving state. The token stops an earlier move's clean up from ending a later
    -- move early
    local moveToken = {}
    self.MoveToken = moveToken
    self.Replica:Set({ "IsMoving" }, true)

    -- Calculate duration
    local speed = speed or 15
    local speedMulti = self:GetMoveSpeedMultiplier()
    local finalSpeed = speed * speedMulti

    local distance = Utils:GetMagnitude(previousCFrame, cframe)
    local duration = math.min(self.TimeManager:GetScaledTime(distance / finalSpeed), MAX_MOVE_DURATION)

    -- Fire event
    self.Replica:FireAllClients("MoveTo", previousCFrame, cframe, duration)

    -- Clean up
    self.Maid:Add(task.spawn(function()
        task.wait(duration)
        if self.MoveToken ~= moveToken then
            return
        end
        self.MoveToken = nil
        self.Replica:Set({ "IsMoving" }, nil)
        -- Start any attack queued while moving (CanAttack blocks them until now)
        self:NextAttack()
    end))

    return isPlaced
end

function Unit.UnsubscribePlayer(self: Unit, player: Player)
    self.Replica:Unsubscribe(player)
end

function Unit.UnsubscribePlayers(self: Unit, players: { Player })
    for _, player in players do
        self.Replica:Unsubscribe(player)
    end
end

-- // Scale
function Unit.GetScale(self: Class): number
    return self.Replica.Data.Scale
end

function Unit.ScaleTo(self: Class, newScale: number)
    if self:GetScale() == newScale then
        return
    end
    self.Replica:Set({ "Scale" }, newScale)
end

-- // Tags
function Unit.AddTags(self: Class, tags: { string })
    for _, tagName in tags do
        self:AddTag(tagName)
    end
end

function Unit.AddTag(self: Class, tagName: string)
    if self:HasTag(tagName) then
        return
    end
    self.Replica:Set({ "Tags", tagName }, true)
    self.TagAdded:Fire(tagName)
end

function Unit.RemoveTag(self: Class, tagName: string)
    if not self:HasTag(tagName) then
        return
    end
    self.Replica:Set({ "Tags", tagName }, nil)
    self.TagRemoved:Fire(tagName)
end

function Unit.HasTag(self: Class, tagName: string): boolean
    return self.Replica.Data.Tags[tagName]
end

function Unit.GetTags(self: Class): { [string]: boolean }
    return self.Replica.Data.Tags
end

function Unit.UpdateTags(self: Class)
    local baseStats = self.BaseStats or {}
    local tags = baseStats.Tags or {}
    self:AddTags(tags)
end

-- // Get Info
function Unit.GetFromReplicaID(replicaId: string): Unit?
    return activeUnits[replicaId]
end
function Unit.GetAll(gameId: string?, mapId: string?): { [string]: Unit }
    if gameId or mapId then
        const output: { [string]: Unit } = {}

        for replicaId: string, unit: Unit in activeUnits do
            if gameId and unit:GetGameID() ~= gameId then
                continue
            end
            if mapId and unit:GetMapID() ~= mapId then
                continue
            end
            output[replicaId] = unit
        end
        return output
    end
    return activeUnits
end

function Unit.GetElement(self: Unit): string
    return self.Replica.Data.Element
end
function Unit.GetArchetype(self: Unit): string
    return self.Replica.Data.Archetype
end
-- Use this instead of writing Replica.Data.Archetype, so archetype-conditional buffs
-- re-check
function Unit.SetArchetype(self: Unit, archetype: string?)
    local oldArchetype = self:GetArchetype()
    if archetype == oldArchetype then
        return
    end

    self.Replica:Set({ "Archetype" }, archetype)
    self.ArchetypeChanged:Fire(archetype, oldArchetype)
end
-- return info if stunned, return nil if not stunned
function Unit.IsStunned(self: Unit): { Source: string, Duration: number, StartTime: number?, Uncleansable: boolean? }?
    return self.Replica.Data.Stunned
end
function Unit.GetGameID(self: Unit): string?
    return self.Replica.Data.GameID
end
function Unit.GetMapID(self: Unit): string?
    return self.Replica.Data.MapID
end
function Unit.GetUpgrade(self: Unit): number
    return self.Replica.Data.Upgrade
end
function Unit.GetUnitName(self: Unit): string
    return self.Replica.Data.UnitData.Asset
end
function Unit.GetNextStats(self: Unit): Types.UpgradeStats
    return self.Replica.Data.NextStats
end
function Unit.GetCFrame(self: Unit): CFrame
    return self.Replica.Data.CFrame
end
function Unit.GetPosition(self: Unit): Vector3
    return self.Replica.Data.CFrame.Position
end
function Unit.GetSpeed(self: Unit): number
    return self.Replica.Data.Speed
end
function Unit.GetTargetID(self: Unit): string
    return self.Replica.Data.TargetID
end
function Unit.GetTargetPosition(self: Unit): Vector3
    return self.Replica.Data.TargetPosition
end
function Unit.GetTargetPriority(self: Unit): string
    return self.Replica.Data.TargetPriority
end
function Unit.GetOwner(self: Unit): Player
    return self.Replica.Data.Owner
end
function Unit.GetOwnerGamePlayerClass(self: Unit): {}
    return self.GamePlayerClass
end
function Unit.IsOwner(self: Unit, player: Player): boolean
    return self:GetOwner() == player
end
function Unit.GetKills(self: Unit): number
    return self.Replica.Data.Kills or 0
end
function Unit.GetTakedowns(self: Unit): number
    return self.Replica.Data.Takedowns or 0
end
function Unit.GetAssists(self: Unit): number
    return self.Replica.Data.Assists or 0
end
function Unit.GetTotalDamage(self: Unit): number
    return self.Replica.Data.TotalDamage
end
function Unit.GetSellValue(self: Unit): number
    return self.Replica.Data.SellValue or 0
end
function Unit.GetEquipmentData(self: Unit)
    return self.Replica.Data.EquipmentData
end
function Unit.GetUnitID(self: Unit): string
    return self.Replica.Data.UnitID
end
function Unit.GetReplicaID(self: Unit): string
    return tostring(self.Replica.Id)
end
function Unit.GetUnitData(self: Unit): Types.UnitData?
    local unitId = self:GetUnitID()
    local unitData = self.Replica.Data.UnitData

    if self.PlayerClass then
        local playerUnitData = self.PlayerClass:GetUnitData(unitId)
        unitData = playerUnitData or unitData
    end

    local cloneUnitData = table.clone(unitData)
    if not table.isfrozen(cloneUnitData) then
        table.freeze(cloneUnitData)
    end

    return cloneUnitData
end
function Unit.GetTrait(self: Unit): Types.TraitID?
    local gameClass = self.GameClass
    if gameClass and gameClass.GameModifiers:Get("Traitless") then
        return
    end
    local replicaTrait = self.Replica.Data.UnitData and self.Replica.Data.UnitData.Trait
    if replicaTrait then
        return replicaTrait
    end
    local unitData = self:GetUnitData()
    return unitData and unitData.Trait
end
function Unit.GetAscension(self: Unit): number
    local unitData = self:GetUnitData()
    return unitData and unitData.Ascension
end
function Unit.GetUnitInfo(self: Unit): Types.UnitInfo
    local unitName = self:GetUnitName()
    return UnitUtils:GetUnitInfo(unitName)
end

-- Player-facing name from the unit asset; nil when the asset has none
function Unit.GetDisplayName(self: Unit): string?
    local unitInfo = self:GetUnitInfo()
    return unitInfo and unitInfo.DisplayName
end

function Unit.GetWaveIncome(self: Unit): number
    return self:GetStat("Farm") or 0
end

function Unit.GetMaxUpgrade(self: Unit): number
    local maxUpgrade = self.Replica.Data.MaxUpgrade
    if not maxUpgrade then
        local unitInfo = self:GetUnitInfo() or {}
        local upgradeInfo = unitInfo.UpgradeInfo or {}
        maxUpgrade = #upgradeInfo
    end
    return maxUpgrade
end

function Unit.GetCurrentSkill(self: Unit)
    return self:GetStat("SkillName")
end

-- // Set Info
function Unit.AddTakedowns(self: Unit, amount: number)
    local takedowns = self:GetTakedowns()
    local unitId = self:GetUnitID()

    ReplicaUtils:SetBatched(self.Replica, { "Takedowns" }, takedowns + amount, 1)

    -- Add to unit's total takedowns
    if self.PlayerClass and unitId then
        self.PlayerClass:AddTakedownsToUnit(unitId, amount)
    end
end
function Unit.SetTakedowns(self: Unit, amount: number)
    local takedowns = self:GetTakedowns()
    ReplicaUtils:SetBatched(self.Replica, { "Takedowns" }, amount, 1)

    local unitId = self:GetUnitID()

    -- Add to unit's total takedowns
    if self.PlayerClass and unitId then
        self.PlayerClass:AddTakedownsToUnit(unitId, amount - takedowns)
    end
end

function Unit.SetKills(self: Unit, amount: number)
    local kills = self.Replica.Data.Kills
    ReplicaUtils:SetBatched(self.Replica, { "Kills" }, amount, 1)
end

function Unit.SetAssists(self: Unit, amount: number)
    local assists = self.Replica.Data.Assists
    ReplicaUtils:SetBatched(self.Replica, { "Assists" }, amount, 1)
end

function Unit.AddTotalDamage(self: Unit, damage: number)
    local totalDamage = self.Replica.Data.TotalDamage
    ReplicaUtils:SetBatched(self.Replica, { "TotalDamage" }, totalDamage + damage, 1)
    self.TotalDamageAdded:Fire(damage)
end

function Unit.AddTotalFarmYen(self: Unit, toIncrement: number)
    local totalFarmYen = self.Replica.Data.TotalFarmYen
    ReplicaUtils:SetBatched(self.Replica, { "TotalFarmYen" }, totalFarmYen + toIncrement, 1)
end

-- // Override Current stats
function Unit.GetOverridedStats(self: Unit)
    return self.OverridedStats or {}
end

function Unit.SetOverridedStats(self: Unit, newStats: { [string]: number }): () -> nil
    for stat, value in newStats do
        self.OverridedStats[stat] = value
    end
    self:UpdateStats()

    return function()
        self:ResetOverridedStats(newStats)
    end
end

function Unit.ResetOverridedStats(self: Unit, stats: {}?)
    if stats then
        for stat in stats do
            self.OverridedStats[stat] = nil
        end
    else
        table.clear(self.OverridedStats)
    end
    self:UpdateStats()
end

-- // Override Base stats
function Unit.GetOverridedBaseStats(self: Unit)
    return self.OverridedBaseStats or {}
end

function Unit.SetOverridedBaseStats(self: Unit, newStats: { [string]: number }, ignoreUpdate: boolean?): () -> nil
    for stat, value in newStats do
        self.OverridedBaseStats[stat] = value
    end

    if not ignoreUpdate then
        self:UpdateBaseStats()
        self:UpdateStats()
    end

    return function()
        self:ResetOverridedBaseStats(newStats)
    end
end

function Unit.ResetOverridedBaseStats(self: Unit, stats: {}?)
    if stats then
        for stat in stats do
            self.OverridedBaseStats[stat] = nil
        end
    else
        table.clear(self.OverridedBaseStats)
    end
    self:UpdateBaseStats()
    self:UpdateStats()
end

-- // Status Effects
function Unit.GetStatusEffects(self: Unit): { [string]: Types.UnitStatusEffectInfo }
    return self:GetStat("StatusEffects") or {}
end

function Unit.RemoveStatusEffect(self: Unit, effectName: string)
    local statusEffects = self:GetStatusEffects()
end

function Unit.StoreStatusEffect(self: Unit, statusEffect: StatusEffectClass.Class)
    local appliedEffects = self.AppliedStatusEffects
    table.insert(appliedEffects, statusEffect)

    statusEffect.Maid:GiveTask(function()
        local toRemove = table.find(appliedEffects, statusEffect)
        if toRemove then
            table.remove(appliedEffects, toRemove)
        end
    end)
end

function Unit.GetStatusEffectInfo(self: Unit, effectName: string): {}
    local statusEffects = self:GetStatusEffects()
    return statusEffects[effectName] or {}
end

function Unit.ApplyStatusEffect(
    self: Unit,
    enemy: EnemyClass.Class,
    effectName: string,
    effectParams: StatusEffectClass.Parameters
): StatusEffectClass.Class?
    local unitEffectInfo = self:GetStatusEffectInfo(effectName)
    local effectParams = TableUtils.Merge(unitEffectInfo, effectParams or {})

    local currentDamage = self:GetDamage() or 0
    local dotDamage = self:GetStat("DoTDamage") or 0

    -- Replaced Reconcile with Merge because of recursive loop.
    local parameters = TableUtils.Merge({
        EffectName = effectName,
        Source = self.ID,
        Unit = self :: {},
        Damage = currentDamage * (1 + (dotDamage / 100))
    }, effectParams)

    self:FireHook("BeforeStatusEffectApplied", parameters, enemy)
    local EffectClass = StatusEffectClass.GetClass(effectName) :: StatusEffectClass.Class
    local statusEffect = EffectClass.new(enemy, parameters) :: StatusEffect

    if statusEffect:CanApply() then
        statusEffect:Apply()
        if not next(statusEffect) then
            return false
        end
        self:StoreStatusEffect(statusEffect)
        self.StatusEffectApplied:Fire(enemy, statusEffect, parameters)
        return statusEffect
    else
        statusEffect:Destroy()
        return false
    end
end

function Unit.ApplyStatusEffectToUnit(
    self: Unit,
    targetUnit: Class,
    effectName: string,
    effectParams: StatusEffectClass.Parameters?
)
    if not next(targetUnit) or targetUnit.IsDestroying then
        return
    end

    local currentDamage = self:GetDamage() or 0
    local dotDamage = self:GetStat("DoTDamage") or 0

    local parameters = TableUtils.Merge({
        EffectName = effectName,
        Source = self.ID,
        Unit = self :: {},
        Damage = currentDamage * (1 + (dotDamage / 100))
    }, TableUtils.Merge(self:GetStatusEffectInfo(effectName), effectParams or {}))

    self:FireHook("BeforeStatusEffectApplied", parameters, targetUnit)
    if effectName == "Stun" then
        targetUnit:Stun({
            Duration = parameters.Duration,
            Source = self.ID,
            Uncleansable = parameters.Uncleansable
        })
    end
    targetUnit.StatusEffectReceived:Fire(parameters)
end

function Unit.CanApplyStatusEffect(
    self: Unit,
    enemy: EnemyClass.Class,
    effectName: string,
    effectParams: StatusEffectClass.Parameters
): boolean
    local currentDamage = self:GetDamage() or 0
    local dotDamage = self:GetStat("DoTDamage") or 0

    local parameters = TableUtils.Reconcile({
        EffectName = effectName,
        Source = self.ID,
        Unit = self :: {},
        Damage = currentDamage * (1 + (dotDamage / 100))
    }, effectParams or {})

    self:FireHook("BeforeStatusEffectApplied", parameters, enemy)
    local EffectClass = StatusEffectClass.GetClass(effectName) :: StatusEffectClass.Class
    local statusEffect = EffectClass.new(enemy, parameters) :: StatusEffect

    local canApply = statusEffect:CanApply()
    statusEffect:Destroy()

    return canApply
end

-- For an effect that does another effect's work itself, so that effect's rules still
-- apply: checks `effectName` as ApplyStatusEffect would and, if it could land, records it
-- as landed (apply count and cooldown) without putting it on the enemy. Only for effects
-- without their own class (e.g. Stun, for $Gloom's immobilize). Returns how long it would
-- last, or nil if it can't land
function Unit.ClaimStatusEffect(
    self: Unit,
    enemy: EnemyClass.Class,
    effectName: string,
    effectParams: StatusEffectClass.Parameters?
): number?
    local unitEffectInfo = self:GetStatusEffectInfo(effectName)
    local parameters = TableUtils.Merge({
        EffectName = effectName,
        Source = self.ID,
        Unit = self :: {}
    }, TableUtils.Merge(unitEffectInfo, effectParams or {}))

    self:FireHook("BeforeStatusEffectApplied", parameters, enemy)
    local statusEffect = StatusEffectClass.new(enemy, parameters)

    local duration = nil
    if statusEffect:CanApply() then
        duration = if statusEffect.IgnoreDuration then 0 else statusEffect.Duration
        if statusEffect.CountTowardCap ~= false then
            statusEffect:IncreaseApplyCount()
        end
        if statusEffect.Cooldown then
            statusEffect:ApplyCooldown()
        end
    end
    statusEffect:Destroy()

    return duration
end

function Unit.ApplyStatusEffects(
    self: Unit,
    enemy: EnemyClass.Class,
    statusEffects: { [string]: Types.UnitStatusEffectInfo }?
)
    local statusEffects = statusEffects or self:GetStatusEffects()

    for effectName, unitEffectInfo in statusEffects do
        self:ApplyStatusEffect(enemy, effectName, unitEffectInfo)
    end
end

function Unit.CanRelocate(self: Unit): boolean
    return self.Replica.Data.CanRelocate
end

-- Whether the game mode lets this unit relocate. A relocation grant (see GrantRelocate)
-- is separate, so modes turning relocation on and off never take it away
function Unit.SetCanRelocate(self: Unit, isEnabled: boolean)
    if self.Parameters.CanNeverRelocate then
        return
    end
    self.RelocateEnabled = isEnabled
    self:UpdateCanRelocate()
end

function Unit.UpdateCanRelocate(self: Unit)
    local isGrantReady = self.RelocateGrant ~= nil and not self.RelocateOnCooldown
    local canRelocate = not self.Parameters.CanNeverRelocate and (self.RelocateEnabled or isGrantReady)
    self.Replica:Set({ "CanRelocate" }, canRelocate == true)
end

-- Built-in relocation (e.g. from a passive), kept when the game mode turns relocation
-- off. Units with CanNeverRelocate (clones, turrets, Tournament, Tower of God) still
-- can't relocate
function Unit.GrantRelocate(self: Unit, grant: RelocateGrant): () -> ()
    self.RelocateGrant = grant
    self:UpdateCanRelocate()

    return function()
        if not next(self) or self.IsDestroying then
            return
        end
        if self.RelocateGrant ~= grant then
            return
        end

        self.RelocateGrant = nil
        self.RelocateOnCooldown = nil
        self.Maid.RelocateCooldownThread = nil
        self:UpdateCanRelocate()
    end
end

-- Puts the relocation grant on cooldown, replacing any cooldown already running
function Unit.StartRelocateCooldown(self: Unit, duration: number)
    self.RelocateOnCooldown = true
    self.Maid.RelocateCooldownThread = self.TimeManager:Delay(duration, function()
        if not next(self) or self.IsDestroying then
            return
        end
        self.RelocateOnCooldown = nil
        self:UpdateCanRelocate()
    end)
    self:UpdateCanRelocate()
end

-- Moves the unit for a relocation request (placement already verified). A ready grant is
-- used first; otherwise the unit walks there if the game mode allows relocating
function Unit.Relocate(self: Unit, cframe: CFrame): boolean
    local grant = self.RelocateGrant
    if not grant or self.RelocateOnCooldown then
        if not self.RelocateEnabled then
            return false
        end
        return self:MoveToCFrame(cframe) == true
    end

    local previousCFrame = self:GetCFrame()
    if grant.Instant then
        self:StopAttack()
        if not self:SetCFrame(cframe) then
            return false
        end
    elseif not self:MoveToCFrame(cframe) then
        return false
    end

    if grant.Cooldown and grant.Cooldown > 0 then
        self:StartRelocateCooldown(grant.Cooldown)
    end
    self:UpdateCanRelocate()

    if grant.OnRelocate then
        task.spawn(grant.OnRelocate, previousCFrame, cframe)
    end
    return true
end

-- // Stats
function Unit.GetCurrentStats(self: Unit): Types.UpgradeStats
    return self.Replica.Data.CurrentStats
end

function Unit.GetBaseStats(self: Unit): Types.UpgradeStats
    local base = self.BaseStats or {}
    local overridenBase = self:GetOverridedBaseStats()
    return TableUtils.Merge(base, overridenBase)
end

function Unit.GetUpgradeStats(self: Unit, upgrade: number?): Types.UpgradeStats
    local unitName = self:GetUnitName()
    local upgrade = upgrade or self:GetUpgrade()

    local overridenBase = self:GetOverridedBaseStats()
    local base = UnitUtils:GetUpgradeStats(unitName, upgrade)
    return TableUtils.Merge(base, overridenBase)
end

function Unit.GetUpgradeAttackName(self: Unit, upgrade: number?): string
    local unitName = self:GetUnitName()
    local upgrade = upgrade or self:GetUpgrade()
    local upgradeStats = UnitUtils:GetUpgradeStats(unitName, upgrade)
    return upgradeStats.SkillName
end

function Unit.GetUpgradeAttackIndex(self: Unit, upgrade: number?): number
    local skillName = self:GetUpgradeAttackName(upgrade)
    return tonumber(string.match(skillName, "%d+"))
end

-- Keep custom stat getters and metatable-backed tables on the original path.
local function getStatWithBaseCopy(self: Unit, statName: string): any
    local currentStats = self:GetCurrentStats()
    local baseStats = self:GetBaseStats()
    return UnitUtils:GetStat(statName, currentStats, baseStats)
end

local stockCurrent = Unit.GetCurrentStats
local stockBase = Unit.GetBaseStats
local stockOverrides = Unit.GetOverridedBaseStats
local stockSelect = UnitUtils.GetStat

function Unit.GetStat(self: Unit, statName: string): any
    -- Custom/inherited dispatch and custom getters retain the original path.
    if
        getmetatable(self) ~= Unit
        or getmetatable(Unit) ~= nil
        or Unit.__index ~= Unit
        or self.GetCurrentStats ~= stockCurrent
        or self.GetBaseStats ~= stockBase
        or self.GetOverridedBaseStats ~= stockOverrides
        or UnitUtils.GetStat ~= stockSelect
    then
        return getStatWithBaseCopy(self, statName)
    end

    -- Inspect without invoking metamethods before choosing the fast path.
    local replica = rawget(self, "Replica")
    local data = if type(replica) == "table" then rawget(replica, "Data") else nil
    if type(data) ~= "table" or getmetatable(data) ~= nil then
        return getStatWithBaseCopy(self, statName)
    end
    local currentStats = rawget(data, "CurrentStats")
    local baseStats = self.BaseStats
    local overrides = self.OverridedBaseStats
    if
        (currentStats and (type(currentStats) ~= "table" or getmetatable(currentStats) ~= nil))
        or (baseStats and (type(baseStats) ~= "table" or getmetatable(baseStats) ~= nil))
        or (overrides and (type(overrides) ~= "table" or getmetatable(overrides) ~= nil))
    then
        return getStatWithBaseCopy(self, statName)
    end

    -- Stock StatUtils.GetStat selects a truthy current value, then the overridden base. A
    -- false override replaces the base rather than falling through; missing/false stat
    -- containers normalize to empty tables.
    local current = currentStats and currentStats[statName]
    if current then
        return current
    end
    if overrides then
        local overridden = overrides[statName]
        if overridden ~= nil then
            return overridden
        end
    end
    if baseStats then
        return baseStats[statName]
    end
    return nil
end

function Unit.GetBaseStat(self: Unit, statName: string): any
    local baseStats = self:GetBaseStats()
    return baseStats[statName]
end

-- Game modifiers minus the ones that change a stat locked by LockStat
local function getUnlockedGameModifiers(self: Unit): { [string]: any }
    local gameModifiers = self.GameClass.GameModifiers:GetAll()
    if not next(self.StatLocks) then
        return gameModifiers
    end

    local output = {}
    for modifierName, value in gameModifiers do
        local modifierInfo = Information.GameModifiers.List[modifierName]
        local modifiedStat = modifierInfo and modifierInfo.Stat
        if modifiedStat and self.StatLocks[modifiedStat] then
            continue
        end
        output[modifierName] = value
    end
    return output
end

function Unit.GetStatParameters(self: Unit)
    local unitData = self:GetUnitData()
    return {
        Level = unitData.Level,
        Trait = self:GetTrait(),
        Ascension = self:GetAscension(),
        StatPotential = unitData.StatPotential,
        Equipment = self:GetEquipmentData(),
        Buffs = self:GetReceivedBuffData(),
        GameModifiers = getUnlockedGameModifiers(self)
    }
end

-- // Stat locks Keeps `statName` from being changed by outside sources until the returned
-- cleanup runs: buffs `isAllowed` refuses are vetoed, and game modifiers on that stat are
-- ignored. Refused buffs the unit already has (e.g. received while its passives were
-- disabled) are destroyed. The unit's own stat sources (trait, ascension, stat potential,
-- equipment) still apply
function Unit.LockStat(self: Unit, statName: string, isAllowed: (buff: BuffClass.Class) -> boolean): () -> ()
    local function isRefused(buff: BuffClass.Class): boolean
        return buff:GetStat() == statName and not isAllowed(buff)
    end

    local removeHook = self:BeforeBuffReceived(function(data: BuffReceiveData)
        if data.Canceled or not isRefused(data.Buff) then
            return
        end
        data.Canceled = true
        data.CancelReason = `{statName}Locked`
    end)

    for _, buff in table.clone(self.ReceivedBuffs) do
        if buff and next(buff) and isRefused(buff) then
            buff:Destroy()
        end
    end

    self.StatLocks[statName] = (self.StatLocks[statName] or 0) + 1
    self:UpdateStats()

    local released = false
    return function()
        if released then
            return
        end
        released = true
        removeHook()

        local count = (self.StatLocks[statName] or 1) - 1
        self.StatLocks[statName] = if count > 0 then count else nil

        if not next(self) or self.IsDestroying then
            return
        end
        self:UpdateStats()
    end
end

-- `baseStats` with every stat source applied: calculated, then overrides, then floors.
-- Tournament units override this to adjust crits
function Unit.CalculateStats(self: Unit, baseStats: Types.UpgradeStats, parameters: {}): Types.UpgradeStats
    local stats = UnitUtils:GetCalculatedStats(baseStats, parameters)
    return self:ApplyStatFloors(TableUtils.Merge(stats, self:GetOverridedStats()))
end

local function hasDisplayOnlyBuff(self: Unit): boolean
    for _, buff in self.ReceivedBuffs do
        if buff and next(buff) and buff.Replica.Data.DisplayOnly then
            return true
        end
    end
    return false
end

local function getMixedBuffStats(buffs: {}): { [string]: boolean }
    local signs = {}
    local mixedStats = {}

    for _, buff in buffs do
        local stat = buff.Stat
        local value = buff.Value
        if typeof(stat) ~= "string" or typeof(value) ~= "number" or value == 0 then
            continue
        end

        local sign = if value > 0 then 1 else -1
        if signs[stat] and signs[stat] ~= sign then
            mixedStats[stat] = true
        end
        signs[stat] = sign
    end

    return mixedStats
end

function Unit.UpdateStats(self: Unit)
    local upgrade = self:GetUpgrade()
    local parameters = self:GetStatParameters()

    local newBaseStats = self:GetUpgradeStats(upgrade)
    local nextBaseStats = self:GetUpgradeStats(upgrade + 1) or {}

    local valuesToSet = {
        CurrentStats = self:CalculateStats(newBaseStats, parameters),
        NextStats = self:CalculateStats(nextBaseStats, parameters)
    }

    -- What the stats panel shows while the unit has display-only buffs: its stats as if
    -- those applied, so each value matches the buff multiplier shown next to it. Never
    -- used for gameplay
    local shownStats, shownNextStats = nil, nil
    if hasDisplayOnlyBuff(self) then
        local shownParameters = TableUtils.Merge(parameters, { IncludeDisplayOnly = true })
        shownStats = self:CalculateStats(newBaseStats, shownParameters)
        shownNextStats = self:CalculateStats(nextBaseStats, shownParameters)
    end

    -- Only mixed-sign buffs need a baseline to determine their net display color.
    -- Calculate through the same overrides/floors as the displayed stats; never use this
    -- for combat.
    local mixedBuffStats = getMixedBuffStats(parameters.Buffs or {})
    local buffStatDeltas = nil
    if next(mixedBuffStats) then
        local unbuffedParameters = TableUtils.Merge(parameters, { Buffs = {} })
        local unbuffedStats = self:CalculateStats(newBaseStats, unbuffedParameters)
        local displayedStats = shownStats or valuesToSet.CurrentStats
        buffStatDeltas = {}

        for stat in mixedBuffStats do
            local displayedValue = displayedStats[stat]
            local unbuffedValue = unbuffedStats[stat]
            if typeof(displayedValue) == "number" and typeof(unbuffedValue) == "number" then
                buffStatDeltas[stat] = displayedValue - unbuffedValue
            end
        end
    end

    self.Replica:SetValues({}, valuesToSet)
    if shownStats or self.Replica.Data.ShownStats then
        self.Replica:Set({ "ShownStats" }, shownStats)
        self.Replica:Set({ "ShownNextStats" }, shownNextStats)
    end
    if buffStatDeltas or self.Replica.Data.BuffStatDeltas then
        self.Replica:Set({ "BuffStatDeltas" }, buffStatDeltas)
    end
    self.StatsChanged:Fire(valuesToSet.CurrentStats, valuesToSet.NextStats)
end

-- // Stat floors `statName` can't go below `minValue`, after every other stat source
-- (buffs and overrides included). Each source sets its own key, nil removes it; with
-- several floors the highest wins
function Unit.SetStatFloor(self: Unit, statName: string, key: string, minValue: number?)
    local floors = self.StatFloors[statName]
    if (floors and floors[key]) == minValue then
        return
    end

    if not floors then
        floors = {}
        self.StatFloors[statName] = floors
    end
    floors[key] = minValue
    if not next(floors) then
        self.StatFloors[statName] = nil
    end

    if self.IsDestroying then
        return
    end
    self:UpdateStats()
end

-- Applies the stat floors to calculated stats in place, and returns them
function Unit.ApplyStatFloors(self: Unit, stats: Types.UpgradeStats): Types.UpgradeStats
    for statName, floors in self.StatFloors do
        local value = stats[statName]
        if type(value) ~= "number" then
            continue
        end
        for _, minValue in floors do
            value = math.max(value, minValue)
        end
        stats[statName] = value
    end

    return stats
end

-- The unit's current stats as if it also had `extraBuffs` (same maths as received buffs),
-- without applying them: for a bonus only one attack gets (AttackParams.Buffs)
function Unit.GetStatsWithBuffs(
    self: Unit,
    extraBuffs: { { Stat: string, Value: number, Type: string? } }
): Types.UpgradeStats
    local parameters = self:GetStatParameters()
    local buffs = table.clone(parameters.Buffs or {})
    for _, buffData in extraBuffs do
        table.insert(buffs, TableUtils.Merge({ Type = "Multiply" }, buffData))
    end
    parameters.Buffs = buffs

    return self:CalculateStats(self:GetUpgradeStats(), parameters)
end

function Unit.UpdateBaseStats(self: Unit, upgrade: number?)
    local upgrade = upgrade or self:GetUpgrade()
    local newBaseStats = self:GetUpgradeStats(upgrade)
    if not newBaseStats then
        return
    end

    self.BaseStats = newBaseStats
    -- Unsellable can differ per upgrade and per base stat override
    self:RefreshSellable()
end

function Unit.SetTypes(self: Unit)
    local unitName = self:GetUnitName()
    local unitInfo = Information:GetAsset(unitName)

    local element = unitInfo.Element
    local archeType = unitInfo.Archetype

    self.Replica:SetValues({}, {
        Element = element,
        Archetype = archeType
    })
end

function Unit.SetTags(self: Class)
    local _getUpgradeInfo = self:GetUpgrade()
    local tags = UnitUtils
end

-- // Equipment
function Unit.SetEquipmentData(self: Unit, equipmentData: {}?)
    local normalizedData = equipmentData and {}
    if equipmentData then
        for slotIndex, slotEquipment in equipmentData do
            normalizedData[tostring(slotIndex)] = slotEquipment
        end
    end
    self.Replica:Set({ "EquipmentData" }, normalizedData)
end

function Unit.GetFreeEquipmentSlotIndex(self: Unit, equipmentType: string): number?
    local unitData = self:GetUnitData()
    return UnitUtils:GetFreeEquipmentSlotIndex(unitData.Asset, self:GetEquipmentData(), equipmentType)
end

function Unit.UpdateEquipmentData(self: Unit)
    local spawnEquipment = self.Parameters.EquipmentData or {}
    local unitData = self:GetUnitData()
    local unitEquipment = unitData.Equipment or {}
    local output = {}

    local playerClass = self.PlayerClass
    if playerClass then
        for index, equipmentId in unitEquipment do
            output[index] = playerClass:GetEquipmentData(equipmentId)
        end
    end

    self:SetEquipmentData(TableUtils.Merge(output, spawnEquipment))
end

-- // Passives
function Unit.SetPassivesDisabled(self: Unit, value: boolean)
    local increment = value and 1 or -1
    local oldValue = self.Replica.Data.PassivesDisabled or 0

    self.Replica:Set({ "PassivesDisabled" }, math.max(0, oldValue + increment))
    self:UpdatePassives()
end

function Unit.SetAbilitiesDisabled(self: Unit, value: boolean)
    local increment = value and 1 or -1
    local oldValue = self.Replica.Data.AbilitiesDisabled or 0

    self.Replica:Set({ "AbilitiesDisabled" }, math.max(0, oldValue + increment))
    self:UpdateAbilities()
end

function Unit.IsPassivesDisabled(self: Unit): boolean
    return self.Replica.Data.PassivesDisabled > 0
end

function Unit.IsAbilitiesDisabled(self: Unit): boolean
    return self.Replica.Data.AbilitiesDisabled > 0
end

function Unit.GetCurrentPassives(self: Unit, passiveName: string)
    return self.Replica.Data.Passives
end

function Unit.HasPassive(self: Unit, passiveName: string): boolean
    return self.Replica.Data.Passives[passiveName] ~= nil
end

function Unit.GetPassiveParameters(self: Unit, passiveName: string)
    local equippedEquipment = self:GetEquipmentData()

    for index, equipmentData in equippedEquipment do
        local passives = Information.Equipment:GetPassives(equipmentData)

        for index, passive in passives do
            if passive == passiveName then
                local equipmentPassiveData = equipmentData.Passives or {}
                local passiveData = equipmentPassiveData[index] or {}
                local parameterRolls = passiveData.Values
                return Information.Passives:GetParameterValues(passiveName, parameterRolls)
            end
        end
    end

    return Information.Passives:GetParameterValues(passiveName)
end

function Unit.AddPassive(self: Unit, passiveName: string, forceAdd: boolean?)
    local parameters = self:GetPassiveParameters(passiveName)
    self.Replica:Set({ "Passives", passiveName }, parameters)
    if not forceAdd and self:IsPassivesDisabled() then
        return
    end

    local passiveModule = PassiveDirectory:FindFirstChild(passiveName, true)
    if not passiveModule then
        return
    end

    local maidKey = `{passiveName}Maid`
    local passiveMaid = Maid.new()
    self.Maid[maidKey] = passiveMaid

    local function runPassive()
        if not next(self) then
            return
        end
        if not forceAdd and self:IsPassivesDisabled() then
            return
        end

        local success, result = pcall(require, passiveModule)
        if not success then
            warn(result)
            return
        end
        local passiveFunction = result

        local passiveParameters = TableUtils.Merge(parameters, { Passive = passiveName })
        success, result = pcall(
            passiveFunction :: (Class, typeof(passiveParameters), Maid.Class) -> unknown,
            self,
            passiveParameters,
            passiveMaid
        )
        if not success then
            warn(result)
        end
    end

    local passiveInfo = Information.Passives:GetInfo(passiveName)
    if passiveInfo and passiveInfo.OnGameStart and not forceAdd and not self.GameClass:IsActive() then
        passiveMaid:Add(self.GameClass.GameStarted:Once(runPassive))
        return
    end

    runPassive()
end

function Unit.RemovePassive(self: Unit, passiveName: string)
    local maidKey = `{passiveName}Maid`
    self.Maid[maidKey] = nil
    self.Replica:Set({ "Passives", passiveName }, nil)
end

function Unit.Transform(self: Unit, transformationData: TransformationData, callback: () -> ()?)
    local transformationData = transformationData or {}
    local vfxName = transformationData.VFXName or self:GetUnitName()
    local skillName = transformationData.SkillName
    local transformationName = transformationData.TransformationName
    local maid = transformationData.Maid or self.Maid
    if not transformationName then
        return
    end

    local attackPaused = false
    local transformationThread = task.spawn(function()
        attackPaused = true
        self:PauseAttackLoop()

        if transformationData.CancelAttack then
            self:StopAttack()
        end

        if transformationData.WaitForAttack then
            self:WaitForAttackFinished()
        end

        if callback then
            local success, result = pcall(callback)
            if not success then
                warn(result)
            end
        end

        if vfxName and skillName then
            local attackDelays = self:GetSkillDelays(vfxName, skillName)
            self:CastVFX({ VFXName = vfxName, SkillName = skillName })
            self.Replica.Data.Transformation = transformationName
            self.Transformed:Fire(transformationName)

            self.TimeManager:Wait(attackDelays.DelayBeforeAttack)

            self.Replica:Set({ "Transformation" }, transformationName)

            self.TimeManager:Wait(attackDelays.TotalTime - attackDelays.DelayBeforeAttack)
        else
            self.Replica:Set({ "Transformation" }, transformationName)
            self.Transformed:Fire(transformationName)
        end

        attackPaused = false
        self:ResumeAttackLoop()
    end)

    maid.TransformationCleanup = function()
        if coroutine.status(transformationThread) == "suspended" then
            task.cancel(transformationThread)
        end

        if attackPaused then
            attackPaused = false
            self:ResumeAttackLoop()
        end
    end
end

function Unit.ResetTransformation(self: Unit)
    self.Replica:Set({ "Transformation" }, nil)
    self.Transformed:Fire(nil)
end

function Unit.GetCurrentTransformation(self: Unit): string?
    return self.Replica.Data.Transformation
end

function Unit.IsTransformed(self: Unit): boolean
    return self.Replica.Data.Transformation ~= nil
end

function Unit.GetDisabledPassives(self: Unit): { string }
    return self.Replica.Data.DisabledPassives or {}
end

function Unit.DisablePassive(self: Unit, passiveName: string)
    self.Replica:TableInsert({ "DisabledPassives" }, passiveName)
    self:UpdatePassives()
end

function Unit.EnablePassive(self: Unit, passiveName: string)
    local disabledPassives = self:GetDisabledPassives()
    local index = table.find(disabledPassives, passiveName)
    if not index then
        return
    end

    self.Replica:TableRemove({ "DisabledPassives" }, index)
    self:UpdatePassives()
end

function Unit.UpdatePassives(self: Unit)
    local disabledPassives = self:GetDisabledPassives()
    local isPassivesDisabled = self:IsPassivesDisabled()
    local passives = self:GetPassives()

    -- Disable
    for passiveName in self:GetCurrentPassives() do
        if isPassivesDisabled or not table.find(passives, passiveName) then
            self:RemovePassive(passiveName)
        end
    end

    -- Enable
    if not isPassivesDisabled then
        for _, passiveName in passives do
            if table.find(disabledPassives, passiveName) then
                continue
            end
            if self:HasPassive(passiveName) then
                continue
            end
            self:AddPassive(passiveName)
        end
    end
end

function Unit.GetPassives(self: Unit)
    local equippedEquipment = self:GetEquipmentData()
    local disabledPassives = self:GetDisabledPassives()
    local baseStats = self:GetBaseStats()
    local unitPassives = baseStats.Passives or {}
    local grantedPassives = GrantedPassives.Get(self, "Passives")
    local unitTrait = self:GetTrait()
    local output, overridden = {}, {}

    for index, passiveName in unitPassives do
        if table.find(output, passiveName) then
            continue
        end
        if table.find(disabledPassives, passiveName) then
            continue
        end
        table.insert(output, passiveName)
    end

    for _, passiveName in grantedPassives do
        if table.find(output, passiveName) then
            continue
        end
        if table.find(disabledPassives, passiveName) then
            continue
        end
        table.insert(output, passiveName)
    end

    if unitTrait then
        local traitPassiveName = unitTrait .. "Passive"
        local passiveInfo = Information.Passives:GetInfo(traitPassiveName)
        if passiveInfo then
            table.insert(output, traitPassiveName)
        end
    end

    for index, equipmentData in equippedEquipment do
        local equipmentPassives = Information.Equipment:GetPassives(equipmentData)

        for _, passiveName in equipmentPassives do
            if table.find(output, passiveName) then
                continue
            end

            local passiveInfo = Information.Passives:GetInfo(passiveName)
            if not passiveInfo then
                warn(`PASSIVE INFO NOT FOUND FOR: {passiveName}`)
                continue
            end

            local overrides = passiveInfo.Overrides or {}
            local isAllowed = true

            for _, overriddenPassive in overrides do
                overridden[overriddenPassive] = true

                if
                    isAllowed
                    and not table.find(unitPassives, overriddenPassive)
                    and not table.find(grantedPassives, overriddenPassive)
                then
                    isAllowed = false
                end
            end
            if isAllowed then
                table.insert(output, passiveName)
            end
        end
    end

    for overriddenPassive in overridden do
        local index = table.find(output, overriddenPassive)
        if index then
            table.remove(output, index)
        end
    end
    return output
end

-- Grants a passive on top of the base stat ones until the returned cleanup runs; it
-- survives every UpdatePassives refresh (unlike AddPassive with forceAdd)
function Unit.GrantPassive(self: Unit, passiveName: string): () -> ()
    local revoke = GrantedPassives.Grant(self, "Passives", passiveName)
    self:UpdatePassives()

    return function()
        revoke()
        if not next(self) or self.IsDestroying then
            return
        end
        self:UpdatePassives()
    end
end

-- Disables a passive until the returned cleanup runs. Each call adds its own
-- DisabledPassives entry, so releasing it never re-enables a passive another source still
-- has disabled. The re-enable is deferred, so it's safe from a passive's own cleanup
-- while UpdatePassives is looping
function Unit.SuppressPassive(self: Unit, passiveName: string): () -> ()
    self:DisablePassive(passiveName)

    local released = false
    return function()
        if released then
            return
        end
        released = true

        task.defer(function()
            if not next(self) or self.IsDestroying then
                return
            end
            self:EnablePassive(passiveName)
        end)
    end
end

-- Shows a status effect in the unit view until the returned cleanup runs, for effects
-- gained at runtime that the unit's upgrade stats don't list; see ShownStatusEffects
function Unit.ShowStatusEffect(self: Unit, effectName: string, data: { [string]: any }?): () -> ()
    return ShownStatusEffects.Show(self, effectName, data)
end

-- // Modifiers Named values passives and abilities use to tune each other; see
-- UnitModifiers
function Unit.AddModifier(self: Unit, key: string, value: number): () -> ()
    return UnitModifiers.Add(self, key, value)
end

function Unit.GetModifier(self: Unit, key: string, mode: UnitModifiers.Mode): number?
    return UnitModifiers.Get(self, key, mode)
end

-- // Abilities
function Unit.GetAbilityCooldown(self: Unit, abilityName: string): CooldownClass.Class?
    return CooldownClass.Get(self, abilityName)
end

function Unit.GetAbilityUses(self: Unit, abilityName: string): number?
    return AbilityUses.Get(self, abilityName)
end

function Unit.RestoreAbilityUses(self: Unit, abilityName: string, amount: number?): number
    return AbilityUses.Restore(self, abilityName, amount)
end

function Unit.ActivateAbility(self: Unit, abilityName: string, autoUsed: boolean?)
    if not self:HasAbility(abilityName) then
        return
    end

    if self:IsStunned() then
        if not autoUsed then
            self.PlayerClass:SendWarning("Unit stunned!")
        end
        return
    end

    if self:GetTimeScale() == 0 then
        if not autoUsed then
            self.PlayerClass:SendWarning("Unit is stopped in time!")
        end
        return
    end

    if self:IsAbilitiesDisabled() then
        return
    end

    if self.GameClass and not self.GameClass:IsActive() then
        return
    end

    if self.GameClass and self.GameClass:IsPaused() then
        if not autoUsed then
            self.PlayerClass:SendWarning("Game is paused!")
        end
        return
    end

    if CooldownClass.Get(self, abilityName) then
        return
    end

    local remainingUses = self:GetAbilityUses(abilityName)
    if remainingUses ~= nil and remainingUses <= 0 then
        return
    end

    local abilityModule = AbilityDirectory:FindFirstChild(abilityName, true)
    local success, ability = pcall(require, abilityModule)
    if not success then
        warn(ability)
        return
    end

    local abilityParams = self:GetAbilityParameters(abilityName)
    abilityParams.AutoUsed = autoUsed
    abilityParams.Ability = abilityName

    -- Auto retries skip abilities that can't do anything, so the cooldown is never
    -- touched
    if autoUsed and ability.CanAutoUse and not ability.CanAutoUse(self, abilityParams) then
        return
    end

    local abilityInfo = Information.Abilities:GetInfo(abilityName)
    local abilityMaid = self:GetAbilityMaid(abilityName)

    -- An ability with uses and a blank CD Type still gets its (0s) cooldown on the unit
    local cooldownParams = {
        Name = abilityName,
        Duration = abilityInfo.Cooldown,
        Type = abilityInfo.CooldownType or "Local"
    }
    self:FireHook("BeforeAbilityCooldownApplied", cooldownParams)

    if not AbilityUses.Consume(self, abilityName) then
        return
    end

    -- Cooldown
    local newCooldown = CooldownClass.new(cooldownParams)
    if not newCooldown:Apply(self) then
        self:RestoreAbilityUses(abilityName, 1)
        return
    end

    local gamePlayerClass = self.GamePlayerClass
    local gameUnitId = self.ID

    newCooldown.Ended:Once(function()
        if not gamePlayerClass or not next(gamePlayerClass) then
            return
        end
        gamePlayerClass.AbilityCooldownEnded:Fire(gameUnitId, abilityName)
    end)

    local status = nil
    task.spawn(function()
        local success, result = xpcall(
            ability.Start :: (Class, typeof(abilityParams), Maid.Class, CooldownClass.Class) -> unknown,
            debug.traceback,
            self,
            abilityParams,
            abilityMaid,
            newCooldown
        )
        status = result
        if success and (result == true or result == nil) then
            return
        end

        if self.Replica and next(self.Replica) then
            self:RestoreAbilityUses(abilityName, 1)
        end
        if not success then
            warn(result)
        end

        if success and typeof(result) == "string" and not autoUsed then
            self.PlayerClass:SendWarning(result)
        end

        if not newCooldown or not next(newCooldown) then
            return
        end
        newCooldown:Destroy()
    end)

    self.AbilityUsed:Fire(abilityName, newCooldown, status)

    if gamePlayerClass and next(gamePlayerClass) then
        gamePlayerClass.AbilityUsed:Fire(gameUnitId, abilityName, newCooldown)
    end
end

function Unit.GetAbilityMaid(self: Unit, abilityName: string): Maid.Class
    local maid = Maid.new()
    self.Maid[`Ability_{abilityName}`] = maid
    return maid
end

function Unit.GetAbilityParameters(self: Unit, abilityName: string)
    local equippedEquipment = self:GetEquipmentData()

    for index, equipmentData in equippedEquipment do
        local abilities = Information.Equipment:GetAbilities(equipmentData)

        for index, ability in abilities do
            if ability == abilityName then
                local equipmentAbilityData = equipmentData.Abilities or {}
                local abilityData = equipmentAbilityData[index] or {}
                local parameterRolls = abilityData.Values
                return Information.Abilities:GetParameterValues(abilityName, parameterRolls)
            end
        end
    end

    return Information.Abilities:GetParameterValues(abilityName)
end

function Unit.GetCurrentAbilites(self: Unit): {}
    return self.Replica.Data.Abilities
end

function Unit.HasAbility(self: Unit, abilityName: string): boolean
    return self.Replica.Data.Abilities[abilityName] ~= nil
end

function Unit.TryToggleAutoAbility(self: Unit, abilityName: string)
    local gamePlayer = self.GamePlayerClass
    local playerClass = gamePlayer and gamePlayer.PlayerClass
    local gameUnitId = self:GetReplicaID()
    local autoAbilitiesEnabled = playerClass and playerClass:GetSettingValue("AutoAbilitiesOnPlacement")

    if gamePlayer and gamePlayer.GetAutoAbilityOverride then
        local autoAbilityOverride = gamePlayer:GetAutoAbilityOverride(gameUnitId)
        if autoAbilityOverride ~= nil then
            autoAbilitiesEnabled = autoAbilityOverride
        end
    end

    if playerClass and autoAbilitiesEnabled then
        self.Maid:Add(task.defer(function()
            gamePlayer:ToggleAutoAbility(gameUnitId, abilityName, true)
        end))
    end
end

function Unit.AddAbility(self: Unit, abilityName: string, forceAdd: boolean)
    local abilityModule = AbilityDirectory:FindFirstChild(abilityName, true)
    if not abilityModule then
        warn("Ability Module not found for", abilityName)
    end

    if Information.Abilities:GetRequiredUpgrade(abilityName) > self:GetUpgrade() then
        return
    end

    local parameters = self:GetAbilityParameters(abilityName)
    AbilityUses.Initialize(self, abilityName)
    self.Replica:Set({ "Abilities", abilityName }, parameters)
    self:TryToggleAutoAbility(abilityName)
end

function Unit.RemoveAbility(self: Unit, abilityName: string)
    self.Replica:Set({ "Abilities", abilityName }, nil)
    self.Maid[`Ability_{abilityName}`] = nil
    self.AbilityRemoved:Fire(abilityName)
end

-- Grants an ability on top of the base stat ones until the returned cleanup runs
function Unit.GrantAbility(self: Unit, abilityName: string): () -> ()
    local revoke = GrantedPassives.Grant(self, "Abilities", abilityName)
    self:UpdateAbilities()

    return function()
        revoke()
        if not next(self) or self.IsDestroying then
            return
        end
        self:UpdateAbilities()
    end
end

function Unit.UpdateAbilities(self: Unit)
    local abilities = self:GetAbilities()

    -- Disable
    if self:IsAbilitiesDisabled() then
        for _, abilityName in abilities do
            if not self:HasAbility(abilityName) then
                continue
            end
            self:RemoveAbility(abilityName)
        end
        return
    end

    -- Enable
    for _, abilityName in abilities do
        if not self:HasAbility(abilityName) then
            self:AddAbility(abilityName)
        end
    end

    for abilityName in self:GetCurrentAbilites() do
        if not table.find(abilities, abilityName) then
            self:RemoveAbility(abilityName)
        end
    end
end

function Unit.GetAbilities(self: Unit)
    local equippedEquipment = self:GetEquipmentData()
    local baseStats = self:GetBaseStats()
    local unitAbilities = baseStats.Abilities or {}
    local grantedAbilities = GrantedPassives.Get(self, "Abilities")
    local output, overridden = {}, {}

    for index, abilityName in unitAbilities do
        if table.find(output, abilityName) then
            continue
        end

        table.insert(output, abilityName)
    end

    for _, abilityName in grantedAbilities do
        if table.find(output, abilityName) then
            continue
        end

        table.insert(output, abilityName)
    end

    for index, equipmentData in equippedEquipment do
        local equipmentAbilities = Information.Equipment:GetAbilities(equipmentData)

        for _, abilityName in equipmentAbilities do
            if table.find(output, abilityName) then
                continue
            end

            local abilityInfo = Information.Abilities:GetInfo(abilityName)
            if not abilityInfo then
                warn(`ABILITY INFO NOT FOUND FOR: {abilityName}`)
                continue
            end

            local overrides = abilityInfo.Overrides or {}
            local isAllowed = true

            for _, overriddenAbility in overrides do
                overridden[overriddenAbility] = true

                if
                    isAllowed
                    and not table.find(unitAbilities, overriddenAbility)
                    and not table.find(grantedAbilities, overriddenAbility)
                then
                    isAllowed = false
                end
            end
            if isAllowed then
                table.insert(output, abilityName)
            end
        end
    end

    for overriddenAbility in overridden do
        local index = table.find(output, overriddenAbility)
        if index then
            table.remove(output, index)
        end
    end
    return output
end

-- // Buffs
function Unit.ApplyBuff(self: Unit, target, buffParams: BuffClass.Parameters): BuffClass.Class
    local buff = BuffClass.new(TableUtils.Merge({
        Source = self.ID
    }, buffParams))

    if buff:Apply(target) then
        table.insert(self.AppliedBuffs, buff)
        self.BuffApplied:Fire(buff)

        -- Remove buff when unit destroyed
        buff:BindToMaid(buff.Receiver.Maid, function()
            if buff.Destroy then
                buff:Destroy()
            end
        end)

        -- Clear applied buffs when buff ends (unless this unit is already gone)
        buff.Maid:GiveTask(function()
            local index = self.AppliedBuffs and table.find(self.AppliedBuffs, buff)
            if index then
                table.remove(self.AppliedBuffs, index)
            end
        end)
    elseif buff and next(buff) then
        -- Refused (BeforeBuffReceived veto or no receiver): never wired, just dispose.
        buff:Destroy()
        return nil
    else
        -- Destroyed by a receiver *during* Apply. Callers must get nil, not a cleared
        -- table. TEMPORARY (remove after one live cycle): surfaces remaining
        -- destroy-mid-apply listeners.
        warn(`[Unit.ApplyBuff]: buff destroyed during Apply on {target and target.ID}\n{debug.traceback()}`)
        return nil
    end

    return buff
end

function Unit.ApplySharedBuff(self: Unit, target, buffParams: SharedBuffClass.Parameters): SharedBuffClass.Class?
    if target == self then
        return
    end
    if not self or not next(self) then
        return
    end
    if not target or not next(target) then
        return
    end

    local sharedKey = SharedBuffClass.GetKey(buffParams)
    local activeBuff = SharedBuffClass.GetActive(sharedKey, target)

    if activeBuff then
        if activeBuff:IsWeakerThan(buffParams.Value) then
            activeBuff:SetValue(buffParams.Value)
            activeBuff:BindHost(self)
        end
        return activeBuff
    end

    local buff = SharedBuffClass.new(TableUtils.Merge({
        Source = self.ID,
        SharedKey = sharedKey
    }, buffParams))

    if not buff:Apply(target) then
        buff:Destroy()
        return
    end

    buff:Activate(self, target)
    table.insert(self.AppliedBuffs, buff)
    self.BuffApplied:Fire(buff)

    buff.Maid:GiveTask(function()
        local index = self.AppliedBuffs and table.find(self.AppliedBuffs, buff)
        if index then
            table.remove(self.AppliedBuffs, index)
        end
    end)

    return buff
end

-- Returns false when a BeforeBuffReceived hook vetoed the buff (Buff.Apply then fails
-- cleanly). True when `source` is an enemy that currently can't put status effects on
-- units (e.g. it has $Gloom)
local function isBlockedEnemySource(source: any): boolean
    if typeof(source) ~= "string" then
        return false
    end

    local enemy = EnemyClass.Get(source)
    return enemy ~= nil and next(enemy) ~= nil and not enemy:CanInflictStatusEffects()
end

function Unit.ReceiveBuff(self: Unit, buff: BuffClass.Class): boolean
    local receiveData: BuffReceiveData = {
        Buff = buff,
        Source = buff.Source,
        IsDebuff = buff:IsDebuff() == true,
        Canceled = false,
        CancelReason = nil
    }
    if receiveData.IsDebuff and isBlockedEnemySource(receiveData.Source) then
        return false
    end
    self:FireHook("BeforeBuffReceived", receiveData)
    if receiveData.Canceled then
        return false
    end
    if receiveData.RedirectTo then
        return buff:Apply(receiveData.RedirectTo)
    end

    table.insert(self.ReceivedBuffs, buff)
    self:UpdateStats()

    self.Maid[buff] = buff.Updated:Connect(function()
        self:UpdateStats()
    end)

    buff.Maid:Add(function()
        self:RemoveBuff(buff)
    end)

    self.BuffReceived:Fire(buff, self)

    if self:GetOwner() then
        Nodes.SESSION_QUEST_REFRESH_STATE_OBJECTIVE:FireSelf(self:GetOwner(), "AllUnitsHaveBuff")
    end
    return true
end

function Unit.RemoveBuff(self: Unit, buff: BuffClass.Class)
    local index = table.find(self.ReceivedBuffs, buff)
    if index then
        table.remove(self.ReceivedBuffs, index)
        self.BuffRemoved:Fire(buff)
        self.Maid[buff] = nil
        -- A unit being destroyed loses all its buffs at once, and its stats are never
        -- read again
        if not self.IsDestroying then
            pcall(self.UpdateStats, self)
        end

        if self:GetOwner() then
            Nodes.SESSION_QUEST_REFRESH_STATE_OBJECTIVE:FireSelf(self:GetOwner(), "AllUnitsHaveBuff")
        end
    end
end

function Unit.GetReceivedBuffData(self: Unit)
    local buffGroups = {}
    local output = {}

    for _, buff in self.ReceivedBuffs do
        local data = buff:GetData()
        local stackId = buff:GetStackId()
        if not stackId then
            table.insert(output, data)
            continue
        end

        local group = buffGroups[stackId]
        if not group then
            group = { Strongest = buff, Total = 0, Limit = math.huge, CanStack = true }
            buffGroups[stackId] = group
        end

        local strongestData = group.Strongest:GetData()
        local limit = data.StackLimit
        -- Capped addition is opt-in for every compatible buff in the group.
        if
            type(limit) ~= "number"
            or limit <= 0
            or limit >= math.huge
            or limit ~= limit
            or data.Stat ~= strongestData.Stat
            or data.Type ~= strongestData.Type
            or data.Value < 0
            or data.Value >= math.huge
            or data.Value ~= data.Value
        then
            group.CanStack = false
        else
            group.Total += data.Value
            group.Limit = math.min(group.Limit, limit)
        end

        if not group.Strongest:IsGreaterThan(buff) then
            group.Strongest = buff
        end
    end

    for _, group in buffGroups do
        local data = group.Strongest:GetData()
        if group.CanStack then
            data = table.clone(data)
            data.Value = math.min(group.Total, group.Limit)
        end
        table.insert(output, data)
    end
    return output
end

function Unit.IsSellable(self: Unit): boolean
    local upgradeInfo = self:GetUpgradeStats()

    if
        self.SellableOverride == false
        or self.ClearingGate
        or self.PlacementParams.Unsellable
        or upgradeInfo.Unsellable
    then
        return false
    end

    if self:IsLocked() then
        return false
    end

    return true
end

-- The client only sees the replicated flag, so every input to IsSellable must refresh it
function Unit.RefreshSellable(self: Unit)
    self.Replica:Set({ "Unsellable" }, not self:IsSellable())
end

function Unit.IsUpgradeable(self: Unit): boolean
    return not self.Replica.Data.Unupgradeable
end

-- // Upgrade
function Unit.SetUpgrade(self: Unit, upgrade: number)
    if not self:HasUpgrade(upgrade) then
        return
    end

    local _upgradeCost = self:GetUpgradeCost(upgrade)
    local maxUpgrade = self:GetMaxUpgrade()

    -- Unsellable is refreshed by UpdateBaseStats, once the new upgrade is written
    self.Replica:SetValues({}, {
        IsFarm = self:IsFarm(upgrade),
        Upgrade = upgrade,
        MaxUpgrade = maxUpgrade,
        SellValue = math.floor(self:GetTotalUpgradeCost(upgrade) * self:GetSellMultiplier())
    })

    self:UpdateBaseStats(upgrade)
    self:UpdateStats()
    self:UpdatePassives()
    self:UpdateAbilities()
    self:UpdateTags()
end

function Unit.GetSellMultiplier(self: Unit, upgrade: number?)
    local upgradeStats = self:GetUpgradeStats(upgrade)
    return upgradeStats.SellMultiplier or SELL_MULTIPLIER
end

function Unit.HasUpgrade(self: Unit, upgrade: number?): boolean
    local unitInfo = self:GetUnitInfo()
    local upgradeInfo = unitInfo.UpgradeInfo
    local upgrade = upgrade or (self:GetUpgrade() + 1)
    return upgradeInfo[upgrade] ~= nil
end

function Unit.IsMaxUpgrade(self: Unit): boolean
    return not self:HasUpgrade(self:GetUpgrade() + 1)
end

function Unit.GetPassiveValue(self: Unit, params: {}, index: number, divide: boolean?, fallbackValue: number?): number
    local value = params[index]
    if divide and value then
        value /= 100
    end
    return value or (fallbackValue or 1)
end

function Unit.Upgrade(self: Unit)
    self:UpgradeTo(self:GetUpgrade() + 1)
end

function Unit.UpgradeTo(self: Unit, targetUpgrade: number)
    -- print(`upgrading unit  to {self:GetUnitName()} to {targetUpgrade}`)
    local currentUpgrade = self:GetUpgrade()
    if targetUpgrade <= currentUpgrade then
        warn(`[{script.Name}] unit {self:GetUnitName()} is already at upgrade {targetUpgrade}`)
        return
    end
    if not self:HasUpgrade(targetUpgrade) then
        warn(`[{script.Name}] unit {self:GetUnitName()} does not have upgrade {targetUpgrade}`)
        return
    end

    self.Upgrading:Fire(targetUpgrade)
    self:SetUpgrade(targetUpgrade)
    self.Upgraded:Fire(targetUpgrade)

    if not self:GetOwner() then
        warn(`[{script.Name}] unit {self:GetUnitName()} has no owner`)
        return
    end
    Nodes.QUEST_INCREMENT_OBJECTIVE:FireSelf(self:GetOwner(), "UpgradeUnit", targetUpgrade - currentUpgrade, {
        AssetName = self:GetUnitName(),
        Upgrade = targetUpgrade - 1,
        IsMaxUpgrade = not self:HasUpgrade(targetUpgrade + 1)
    })
end

function Unit.GetUpgradeCost(self: Unit, upgrade: number?): number
    local upgrade = upgrade or self:GetUpgrade() + 1
    local upgradeStats = self:GetUpgradeStats(upgrade)

    if upgradeStats then
        local baseCost = upgradeStats.Cost
        local statParameters = self:GetStatParameters()
        return UnitUtils:GetCalculatedStat("Cost", baseCost, statParameters)
    end
    return 0
end

function Unit.GetTotalUpgradeCost(self: Unit, upgrade: number?): number
    local upgrade = upgrade or self:GetUpgrade()
    local totalCost = 0

    for i = 0, upgrade do
        totalCost += self:GetUpgradeCost(i)
    end
    return totalCost
end

-- // Targeting
function Unit.SetTargetID(self: Unit, targetId: string?)
    self.Replica:Set({ "TargetID" }, targetId)
end

-- The hitbox the AOE indicator shows instead of CurrentStats', e.g. for a kit whose next
-- attack uses another skill's hitbox. No type or size goes back to CurrentStats
function Unit.SetHitboxIndicatorOverride(self: Unit, hitboxType: string?, hitboxSize: number?)
    local current = self.Replica.Data.HitboxIndicatorOverride
    if hitboxType == nil and hitboxSize == nil then
        if current ~= nil then
            self.Replica:Set({ "HitboxIndicatorOverride" }, nil)
        end
        return
    end

    if current and current.HitboxType == hitboxType and current.HitboxSize == hitboxSize then
        return
    end
    self.Replica:Set({ "HitboxIndicatorOverride" }, {
        HitboxType = hitboxType,
        HitboxSize = hitboxSize
    })
end

-- The skill the stats panel and AOE indicator show instead of CurrentStats', for a kit
-- whose attacks use another skill than its stats' (display only: the attack loop still
-- follows CurrentStats). No skill goes back to CurrentStats
function Unit.SetShownSkill(self: Unit, skillName: string?, hitboxType: string?, hitboxSize: number?)
    local current = self.Replica.Data.ShownSkill
    if skillName == nil then
        if current ~= nil then
            self.Replica:Set({ "ShownSkill" }, nil)
        end
        return
    end

    if
        current
        and current.SkillName == skillName
        and current.HitboxType == hitboxType
        and current.HitboxSize == hitboxSize
    then
        return
    end
    self.Replica:Set({ "ShownSkill" }, {
        SkillName = skillName,
        HitboxType = hitboxType,
        HitboxSize = hitboxSize
    })
end

function Unit.SetTargetPosition(self: Unit, targetPosition: Vector3?)
    self.Replica:Set({ "TargetPosition" }, targetPosition)
end

function Unit.SetTargetPriority(self: Unit, targetPriority: string)
    local previousPriority = self:GetTargetPriority()
    self.Replica:Set({ "TargetPriority" }, targetPriority)
    if previousPriority ~= targetPriority then
        self.TargetPriorityChanged:Fire(targetPriority, previousPriority)
    end
end

function Unit.IsTargetPriorityLocked(self: Unit)
    return self.Replica.Data.TargetPriorityLocked ~= nil
end

function Unit.LockTargetPriority(self: Unit)
    self.Replica:Set({ "TargetPriorityLocked" }, true)
end

function Unit.UnlockTargetPriority(self: Unit)
    self.Replica:Set({ "TargetPriorityLocked" }, nil)
end

function Unit.GetAllowedTargetPriorities(self: Unit): { string }
    local upgradeStats = self:GetUpgradeStats()
    local gameData = self.GameClass and self.GameClass.Replica.Data
    return UnitUtils:GetAllowedTargeting(upgradeStats, gameData and gameData.ExtraTargetPriorities)
end

function Unit.ChangeTargetPriority(self: Unit, targetPriority: string?)
    if self:IsTargetPriorityLocked() then
        return
    end

    local targetPriorities = self:GetAllowedTargetPriorities()
    if targetPriority then
        assert(table.find(targetPriorities, targetPriority), `invalid targetPriority {targetPriority}`)
    else
        local currentPriority = self:GetTargetPriority()
        local currentIndex = table.find(targetPriorities, currentPriority)
        local nextIndex = currentIndex % #targetPriorities + 1
        targetPriority = targetPriorities[nextIndex]
    end

    self:SetTargetPriority(targetPriority)
end

function Unit.GetEnemiesInRange(self: Unit, range: number?, origin: CFrame?)
    local output = {}
    local enemyCFrames = self:CastHitbox({
        OriginCFrame = origin or self:GetCFrame(),
        Range = range,
        TargetType = "Enemy",
        HitboxType = "Full",
        HitboxSize = range or self:GetStat("Range")
    })

    for enemyReplicaId in enemyCFrames do
        local enemy: EnemyClass.Class = Nodes.GET_ENEMY_BY_ID:InvokeSelf(enemyReplicaId)
        if not enemy then
            continue
        end
        if not self:IsEnemyAlive(enemy) then
            continue
        end
        table.insert(output, enemy)
    end

    return output
end

function Unit.GetStrongestEnemyInRange(self: Unit, range: number?, origin: CFrame?): EnemyClass.Class?
    local allEnemies = self:GetEnemiesInRange(range, origin)

    local strongest = nil
    local bestScore = 0

    for _, enemy in allEnemies do
        if not enemy or not next(enemy) then
            continue
        end

        local shield = enemy:GetShield() or 0
        local health = enemy:GetHealth() or 0
        local overhealth = enemy:GetOverhealth() or 0
        local totalScore = shield + health + overhealth

        if totalScore > bestScore then
            strongest = enemy
            bestScore = totalScore
        end
    end

    return strongest
end

function Unit.GetUnitsInRange(self: Unit, range: number?): { Class }
    const output: { Class } = {}
    local unitCFrames = self:CastHitbox({
        TargetType = "Unit",
        HitboxType = "Full",
        Range = range
    })

    for unitReplicaId in unitCFrames do
        local unit = Unit.GetFromReplicaID(unitReplicaId)
        if unit and unitReplicaId ~= tostring(self.Replica.Id) then
            table.insert(output, unit)
        end
    end
    return output
end

function Unit.GetClosestUnitInRange(self: Unit, range: number?, blacklist: {}?): Class?
    local allUnits = self:GetUnitsInRange(range)
    local unitCFrame = self:GetCFrame()

    local closestUnit = nil
    local closestMagnitude = math.huge

    for _, otherUnit in allUnits do
        if blacklist and table.find(blacklist, otherUnit) then
            continue
        end

        local otherUnitCFrame = otherUnit:GetCFrame()
        local magnitude = (unitCFrame.Position - otherUnitCFrame.Position).Magnitude

        if magnitude < closestMagnitude then
            closestUnit = otherUnit
            closestMagnitude = magnitude
        end
    end

    return closestUnit
end

function Unit.IsUnitInRange(self: Unit, otherUnit: Class, range: number?): boolean
    if self:GetGameID() ~= otherUnit:GetGameID() then
        return false
    end
    local range = range or self:GetStat("Range")
    return (self:GetCFrame().Position - otherUnit:GetCFrame().Position).Magnitude <= range
end

function Unit.IsEnemyInRange(self: Unit, enemy: {}, range: number?): boolean
    if not enemy or not next(enemy) or not enemy.Alive then
        return
    end

    local range = range or self:GetStat("Range")
    return (self:GetCFrame().Position - enemy:GetCFrame().Position).Magnitude <= range
end

function Unit.IsPositionInRange(self: Unit, position: Vector3, range: number?): boolean
    local range = range or self:GetStat("Range")
    return (self:GetCFrame().Position - position).Magnitude <= range
end

function Unit.GetRandomUnitsInRange(self: Unit, amount: number?, range: number?): { Class }
    local unitsInRange = self:GetUnitsInRange(range)
    local random = Random.new()
    random:Shuffle(unitsInRange :: { unknown })

    local output = {}
    for i = 1, (amount or 1) do
        if not unitsInRange[i] then
            break
        end
        table.insert(output, unitsInRange[i])
    end

    return output
end

-- // Damage
function Unit.CalculateCrit(self: Unit, damageParams: Types.DamageInfo): Types.DamageInfo
    if damageParams.IsCrit == nil and damageParams.Damage then
        local critChance = self:GetStat("CritChance")
        damageParams.IsCrit = UnitUtils:IsCrit(critChance, damageParams)
        damageParams.Damage = damageParams.IsCrit and self:GetCritDamage(damageParams.Damage) or damageParams.Damage
        return damageParams
    end
    return damageParams
end

function Unit.DamageEnemiesFromID(self: Unit, hitboxResult: {}, damageParams: Types.DamageInfo)
    local replicaData = self.Replica.Data
    local upgradeStats = self:GetUpgradeStats()
    local totalDealtDamage = 0

    for enemyId in hitboxResult do
        local enemy: EnemyClass.Class = Nodes.GET_ENEMY_BY_ID:InvokeSelf(enemyId)
        if not enemy then
            continue
        end
        if not self:IsEnemyAlive(enemy) then
            continue
        end
        if not enemy:CanRecieveDamage() then
            continue
        end

        local damageInfo: Types.DamageInfo = TableUtils.Merge({
            Tick = 1,
            TotalTicks = 1,
            HitboxType = upgradeStats.HitboxType,

            Enemy = enemy,
            Unit = self :: {},

            Source = self.ID,
            Owner = self:GetOwner(),
            AttackId = damageParams.AttackId,
            StatusEffects = damageParams.StatusEffects
        }, damageParams)

        -- With ExtraHitboxes, each enemy counts as hit by the hitbox that caught it (e.g.
        -- for hitbox-type damage reduction)
        local caughtBy = damageParams.HitboxTypes and damageParams.HitboxTypes[enemyId]
        if caughtBy then
            damageInfo.HitboxType = caughtBy
        end
        damageInfo.HitboxTypes = nil

        self:CalculateCrit(damageInfo)
        self:FireHook("BeforeDamageDealt", damageInfo)
        -- A hook can deal damage of its own (e.g. consuming a DoT) and kill the enemy
        -- before this hit lands
        if not self:IsEnemyAlive(enemy) then
            continue
        end

        -- Apply Status Effect
        local success, msg = pcall(self.ApplyStatusEffects, self, enemy, damageInfo.StatusEffects)
        if not success then
            warn(msg)
        end

        -- Deal Damage
        local success, takenDamageInfo = pcall(enemy.TakeDamage, enemy, damageInfo.Damage, damageInfo)
        if not success then
            warn(takenDamageInfo)
            continue
        end

        local dealtDamage = takenDamageInfo.TakenDamage
        totalDealtDamage += dealtDamage

        self.DealtDamage:Fire(dealtDamage, enemy, takenDamageInfo)
        self:FireHook("AfterDamageDealt", damageInfo, takenDamageInfo)
    end

    self:AddTotalDamage(totalDealtDamage)
end

function Unit.DamageEnemy(self: Unit, enemy: EnemyClass.Class, damageParams: Types.DamageInfo)
    local replicaData = self.Replica.Data
    local position = enemy:GetCFrame().Position
    local upgradeStats = self:GetUpgradeStats()

    if not self:IsEnemyAlive(enemy) then
        return
    end
    if not enemy:CanRecieveDamage() and not (damageParams.IgnoreModifiers and enemy:IsUntargetableByModifier()) then
        return
    end

    local damageInfo: Types.DamageInfo = TableUtils.Merge({
        Tick = 1,
        TotalTicks = 1,
        HitboxType = upgradeStats.HitboxType,

        Enemy = enemy,
        Unit = self :: {},

        Source = self.ID,
        Owner = self:GetOwner()
    }, damageParams)

    self:CalculateCrit(damageInfo)
    self:FireHook("BeforeDamageDealt", damageInfo)
    -- A hook can deal damage of its own and kill the enemy before this hit lands
    if not self:IsEnemyAlive(enemy) then
        return
    end

    local success, takenDamageInfo = pcall(enemy.TakeDamage, enemy, damageInfo.Damage, damageInfo)
    if not success then
        warn(takenDamageInfo)
        return
    end

    self.DealtDamage:Fire(takenDamageInfo.TakenDamage, enemy, takenDamageInfo)
    self:AddTotalDamage(takenDamageInfo.TakenDamage)
    self:FireHook("AfterDamageDealt", damageInfo, takenDamageInfo)
end

function Unit.GetDamage(self: Unit, forcedDamage: number?): number
    local currentStats = self:GetCurrentStats()
    local element = self:GetElement()
    local archetype = self:GetArchetype()
    local damage = forcedDamage or currentStats.Damage or 0
    local elementDamage = currentStats[element] and currentStats[element] / 100 or 0
    local archetypeDamage = currentStats[archetype] and currentStats[archetype] / 100 or 0

    local archetypeAdjustments = self.GameClass.ArchetypeDamageAdjustments
    local archetypeAdjustment = 0

    if archetypeAdjustments then
        archetypeAdjustment = (archetypeAdjustments[archetype] or 0) / 100
    end

    return damage * (1 + elementDamage + archetypeDamage + archetypeAdjustment)
end

function Unit.GetCritDamage(self: Unit, baseDamage: number?)
    local currentStats = self:GetCurrentStats()
    local damage = baseDamage or currentStats.Damage or 0
    local critDamage = currentStats.CritDamage or 0

    return damage * (1 + (critDamage / 100))
end

-- // Damage Prediction
function Unit.PredictDamageFromHitbox(self: Unit, hitboxResult: {}, damage: number)
    local unitId = self.ID
    local gameId = self:GetGameID()
    local mapId = self:GetMapID()

    for enemyId in hitboxResult do
        local enemy: EnemyClass.Class = EnemyClass.Get(enemyId, gameId, mapId)
        if not enemy or not next(enemy) then
            continue
        end
        if enemy:GetShield() > 0 or enemy:GetOverhealth() > 0 then
            continue
        end
        if not enemy:CanRecieveDamage() then
            continue
        end
        self:PredictDamage(enemyId, damage)
    end
end

function Unit.PredictDamage(self: Unit, enemyId: string, damage: number)
    local unitId = self.ID
    local enemy: EnemyClass.Class = Nodes.GET_ENEMY_BY_ID:InvokeSelf(enemyId)

    if not enemy then
        return
    end
    if not self:IsEnemyAlive(enemy) then
        return
    end

    local enemyHealth = enemy:GetHealth()
    local enemyShield = enemy:GetShield()
    local enemyOverhealth = enemy:GetOverhealth()
    local totalHealth = enemyHealth + enemyOverhealth

    local damageInfo = {
        Unit = self :: {},
        Source = self.ID,
        Owner = self:GetOwner()
    }

    local finalDamage = enemy:GetCalculatedDamage(damage, damageInfo)
    if finalDamage < totalHealth then
        return
    end
    if enemyShield > 0 then
        return
    end

    enemy:AddDeathPredictionUnit(unitId)

    enemy.Maid:Add(self.Destroying:Once(function()
        enemy:RemoveDeathPredictionUnit(unitId)
    end))

    enemy.Maid:Add(self.Stunned:Connect(function()
        enemy:RemoveDeathPredictionUnit(unitId)
    end))

    -- Sanity check. On match time: it lives on the enemy, and a slowed unit mustn't hold
    -- the prediction (and keep other units off the enemy) for longer
    local matchTimeManager = self.MatchTimeManager
    enemy.Maid:Add(task.spawn(function()
        matchTimeManager:wait(2)
        enemy:RemoveDeathPredictionUnit(unitId)
    end))
end

function Unit.CastVFX(self: Unit, info: Types.UnitVFXInfo)
    local sender = self:GetOwner()
    local upgradeInfo = self:GetUpgradeStats()

    local skillName = info.SkillName or upgradeInfo.SkillName
    local unitAttackCFrame = info.UnitAttackCFrame or self:GetCFrame()
    local targetCFrame = info.TargetCFrame or self:GetCFrame()
    local VFXName = info.VFXName or self:GetUnitName()
    local playSeparate = info.PlaySeparate
    local alwaysPlay = info.AlwaysPlay

    local playerList = {}
    if alwaysPlay then
        playerList = self.GameClass:GetPlayers()
    else
        playerList = UnitUtils:GetVFXSendList(self:GetUnitName(), self:GetGameID(), sender)
    end

    for _, player in playerList do
        if playSeparate then
            Nodes.PLAY_SKILL_VFX:FireClient(player, {
                SkillName = skillName,
                VFXName = VFXName,
                UnitCFrame = unitAttackCFrame,
                TargetCFrame = targetCFrame,
                ExtraTargetCFrames = info.ExtraTargetCFrames,
                TargetId = info.TargetId,
                UnitID = self.ID,
                HitboxScale = info.HitboxScale
            })
        else
            self.Replica:FireClient(player, skillName, {
                VFXName = VFXName,
                UnitCFrame = unitAttackCFrame,
                TargetCFrame = targetCFrame,
                ExtraTargetCFrames = info.ExtraTargetCFrames,
                TargetId = info.TargetId,
                Persistent = info.Persistent,
                Duration = info.Duration,
                Overlap = info.Overlap,
                HitboxScale = info.HitboxScale
            })
        end
    end
end

-- No skillName stops the attack VFX; a skillName stops that Persistent VFX only
function Unit.StopVFX(self: Unit, skillName: string?)
    for _, player in self.GameClass:GetPlayers() do
        self.Replica:FireClient(player, "StopVFX", skillName)
    end
end

-- // Targeting
function Unit.SetTarget(self: Unit, targetId: string)
    local targetCFrame = Nodes.GET_ENEMY_CFRAME:InvokeSelf(targetId) or self:GetCFrame()
    self:SetTargetPosition(targetCFrame.Position)
    self:SetTargetID(targetId)
end

function Unit.ResetTarget(self: Unit)
    self:SetTargetPosition(nil)
    self:SetTargetID(nil)
end

function Unit.GetEnemyFromId(self: Unit, targetId: string)
    return EnemyClass.Get(targetId, self:GetGameID(), self:GetMapID())
end

function Unit.FindTargetID(self: Unit, targetPriority: string?, range: number?): string?
    -- TargetRange widens who can be targeted without changing the Range stat
    local range = range or self:GetStat("TargetRange") or self:GetStat("Range") or 0
    local currentPriority = self:GetTargetPriority()
    local targetPriority = targetPriority or self:GetTargetPriority()

    if targetPriority == "None" and currentPriority ~= targetPriority then
        targetPriority = currentPriority
    end

    return UnitUtils:FindTargetID(targetPriority, self:GetCFrame(), range, self:GetGameID())
end

function Unit.FindTarget(self: Unit, targetPriority: string?, range: number?): EnemyClass.Class?
    local enemyId = self:FindTargetID(targetPriority, range)
    return enemyId and self:GetEnemyFromId(enemyId)
end

function Unit.YieldUntilTargetID(self: Unit, targetPriority: string?, range: number?): string?
    local target = nil
    self.SearchingTarget = true

    while not target do
        if not self or not next(self) then
            return
        end

        if self.Replica.Data.TargetID then
            self.TimeManager:Wait(TRY_INTERVAL)
            continue
        end

        if self:IsAttackLoopPaused() then
            self.TimeManager:Wait(TRY_INTERVAL)
            continue
        end

        if self:IsStunned() then
            self.TimeManager:Wait(TRY_INTERVAL)
            continue
        end

        target = self:FindTargetID(targetPriority, range)
        if target then
            self.SearchingTarget = nil
            return target
        end

        self.TimeManager:Wait(TRY_INTERVAL)
    end

    return target
end

function Unit.IsSearchingTarget(self: Class): boolean?
    return self.SearchingTarget
end

-- // Attack Second result: the hitbox type that caught each target, only when params has
-- ExtraHitboxes
function Unit.CastHitbox(self: Unit, params: UnitUtils.HitboxParameters?): ({ [string]: Model }, { [string]: string }?)
    local params = params or {} :: UnitUtils.HitboxParameters
    local targetPosition = self.Replica.Data.TargetPosition
    local targetId = params.TargetID or self.Replica.Data.TargetID
    local targetCFrame = targetPosition and CFrame.new(targetPosition) or self:GetCFrame()
    local upgradeInfo = self:GetUpgradeStats()

    -- Recent edit: allow range param to sink through
    if not params.Range then
        params.Range = self:GetStat("Range") or 0
    end

    local mergedParams = TableUtils.Merge({
        HitboxType = upgradeInfo.HitboxType,
        HitboxSize = self:GetStat("HitboxSize"),
        TargetID = targetId,
        OriginCFrame = self:GetCFrame(),
        TargetCFrame = targetCFrame,
        Range = params.Range,
        GameID = self:GetGameID(),
        -- Players can share a game (showcase), so only enemies on this unit's map are hit
        MapID = self:GetMapID()
    }, params)

    return UnitUtils:CastHitbox(mergedParams)
end

function Unit.GetSkillDelays(
    self: Unit,
    unitName: string?,
    skillName: string?
): {
    AttackSpeed: number,
    DelayBeforeAttack: number,
    DelayAferAttack: number,
    DelayBetweenTicks: number,

    Ticks: number,
    TotalTickDelay: number,

    TotalTime: number
}
    local unitName = unitName or self:GetUnitName()
    local skillname = skillName or self:GetCurrentSkill()
    local attackInfo = Information:GetUnitSkillInfo(unitName, skillName)

    local attackSpeed = (attackInfo.AttackSpeed or 1) * (self:GetStat("AttackSpeed") or 1)
    attackSpeed = math.max(attackSpeed, 0.01)
    local delayBeforeAttack = attackInfo.DelayBeforeAttack / attackSpeed
    local delayAferAttack = attackInfo.DelayAfterAttack / attackSpeed

    local ticks = attackInfo.Ticks
    local delayBetweenTicks = attackInfo.DelayBetweenTicks
    local totalTickDelay = 0

    if typeof(delayBetweenTicks) == "table" then
        for _, v in delayBetweenTicks do
            totalTickDelay += v
        end
    else
        totalTickDelay = delayBetweenTicks * ticks
    end

    return {
        AttackSpeed = attackSpeed,
        DelayBeforeAttack = delayBeforeAttack,
        DelayAferAttack = delayAferAttack,
        DelayBetweenTicks = delayBetweenTicks,

        Ticks = ticks,
        TotalTickDelay = totalTickDelay / attackSpeed,
        TotalTime = delayBeforeAttack + delayAferAttack + totalTickDelay
    }
end

function Unit.GetAttackTargetId(self: Unit, attackParams: AttackParams?): string?
    local attackParams = attackParams or {}
    if attackParams.IgnoreTarget then
        return "NONE"
    end

    if attackParams.TargetId then
        local enemy = self:GetEnemyFromId(attackParams.TargetId)
        if enemy and next(enemy) and enemy.Alive and not enemy:IsDeathPredicted() then
            return attackParams.TargetId
        end

        -- Searching could wait forever on a unit whose attack loop is stopped or paused
        if attackParams.StrictTarget then
            return nil
        end
    end

    return self:YieldUntilTargetID(attackParams.TargetingType, attackParams.TargetRange)
end

function Unit.GetAttackCFrame(self: Unit, targetId: string?, attackParams: AttackParams?): CFrame
    if attackParams.TargetCFrame then
        return attackParams.TargetCFrame
    end

    if attackParams.IgnoreTarget then
        return self:GetCFrame()
    end

    return Nodes.GET_ENEMY_CFRAME:InvokeSelf(targetId) or self:GetCFrame()
end

function Unit.Attack(self: Unit, skillName: string?, queuedAttack: QueuedAttack?): Maid.Class
    -- Overrides
    local attackParams = queuedAttack.AttackParams or {}
    self:FireHook("BeforeAttackStarted", attackParams)
    skillName = attackParams.SkillName or skillName

    -- Maid
    local attackMaid = Maid.new()
    self.Maid.AttackMaid = attackMaid
    local released = false

    -- Set Attacking state
    self.Replica:Set({ "IsAttacking" }, true)

    -- AllowOverlap: the attack leaves the AttackMaid slot without being cleaned up, and
    -- the unit gets its attacking state and target back so its next attack can start
    local function releaseUnit()
        released = true
        if self.Maid._tasks.AttackMaid == attackMaid then
            self.Maid._tasks.AttackMaid = nil
        end
        self.ReleasedAttacks[attackMaid] = true
        self:FinishAttack(TableUtils.Merge(attackParams, { KeepTarget = false }))
        pcall(task.defer, self.NextAttack, self)
    end

    local mainThread = task.defer(function()
        -- slight delay so targeting is correct
        task.wait(MIN_ATTACK_DELAY)

        -- A unit moved (relocated) before its attack started holds it until it arrives,
        -- so the attack and its VFX start from the new spot. The cooldown begins at
        -- Started, so holding only delays the attack and can't shorten the attack cycle
        while self:IsMoving() do
            task.wait(MIN_ATTACK_DELAY)
        end

        -- Stopped in time: attacks queued by match-time triggers hold until it's released
        while self:GetTimeScale() == 0 do
            task.wait(MIN_ATTACK_DELAY)
        end

        -- Find target
        local targetId = self:GetAttackTargetId(attackParams)
        if not targetId then
            attackMaid:Destroy()
            return
        end

        -- Set Target
        if not attackParams.IgnoreTarget then
            self:SetTarget(targetId)
        end

        -- Its range, hitbox, damage and crit are all read after this, so a hook can still
        -- change them based on the target (e.g. buffs by enemy type)
        self:FireHook("BeforeAttackDamage", attackParams, targetId)

        local targetUnit = attackParams.TargetUnit
        if targetUnit and next(targetUnit) and not targetUnit.IsDestroying then
            attackParams.TargetCFrame = targetUnit:GetCFrame()
        else
            targetUnit = nil
        end

        -- On attack started
        queuedAttack.HasStarted = true
        if queuedAttack.Started then
            queuedAttack.Started:Fire()
        end

        -- Force target position
        if attackParams.TargetCFrame then
            local targetPosition = attackParams.TargetCFrame.Position
            self:SetTargetPosition(targetPosition)
        end

        -- This attack's own aim. Its hitboxes use it rather than the unit's target, which
        -- the next attack takes over once this one is released
        local aimTargetId = self.Replica.Data.TargetID
        local aimPosition = self.Replica.Data.TargetPosition

        -- Set once, so every tick casts with the same range
        if not attackParams.Range then
            attackParams.Range = attackParams.TargetRange or self:GetStat("Range") or 0
        end

        -- This attack's own buffs; its hitbox size is pinned from them for every tick
        local buffedStats = attackParams.Buffs and self:GetStatsWithBuffs(attackParams.Buffs)
        -- How much bigger those buffs make this attack's hitbox than the unit's own, for
        -- its VFX
        local hitboxScale = nil
        if buffedStats and not attackParams.HitboxSize then
            attackParams.HitboxSize = buffedStats.HitboxSize

            local baseHitboxSize = self:GetStat("HitboxSize")
            if buffedStats.HitboxSize and baseHitboxSize and baseHitboxSize > 0 then
                hitboxScale = buffedStats.HitboxSize / baseHitboxSize
            end
        end

        local function getHitboxParams()
            local hitboxParams = TableUtils.Merge(attackParams, {
                TargetID = attackParams.TargetID or aimTargetId
            })
            if not attackParams.TargetCFrame then
                hitboxParams.TargetCFrame = if aimPosition then CFrame.new(aimPosition) else self:GetCFrame()
            end
            return hitboxParams
        end

        local function castHitbox()
            if targetUnit then
                return {}
            end
            return self:CastHitbox(getHitboxParams())
        end

        local function getHitUnits(): { Class }
            if targetUnit then
                return { targetUnit }
            end
            if not attackParams.HitsUnits then
                return {}
            end

            local hitUnits = {}
            local unitCFrames = self:CastHitbox(TableUtils.Merge(getHitboxParams(), { TargetType = "Unit" }))
            for unitReplicaId in unitCFrames do
                local hitUnit = Unit.GetFromReplicaID(unitReplicaId)
                if hitUnit and hitUnit ~= self then
                    table.insert(hitUnits, hitUnit)
                end
            end
            return hitUnits
        end

        -- Basic Info
        local upgradeInfo = self:GetUpgradeStats()
        local unitName = self:GetUnitName()
        local currentCFrame = attackParams.OriginCFrame or self:GetCFrame()
        local attackId = HttpService:GenerateGUID(false)

        -- Cast VFX
        local skillName = skillName or self:GetCurrentSkill()
        local vfxName = attackParams.VFXName or self:GetUnitName()
        local targetCFrame = self:GetAttackCFrame(targetId, attackParams)
        local unitAttackCFrame = UnitUtils:GetFacingTargetCFrame(currentCFrame.Position, targetCFrame.Position)

        local extraTargetCFrames = {}
        for _, extraHitbox in attackParams.ExtraHitboxes or {} do
            if extraHitbox.TargetCFrame then
                table.insert(extraTargetCFrames, extraHitbox.TargetCFrame)
            end
        end

        self:CastVFX({
            VFXName = vfxName,
            SkillName = skillName,
            UnitAttackCFrame = unitAttackCFrame,
            TargetCFrame = targetCFrame,
            ExtraTargetCFrames = if #extraTargetCFrames > 0 then extraTargetCFrames else nil,
            TargetId = targetId,
            Overlap = attackParams.AllowOverlap,
            HitboxScale = hitboxScale
        })

        -- The caught-by maps are only set when the attack has ExtraHitboxes
        local cachedHitboxResult, cachedCaughtBy = castHitbox()
        local hitEnemies = {}

        -- Attack info
        local attackDelays = self:GetSkillDelays(vfxName, skillName)
        if attackParams.IgnoreAnimationLock then
            attackDelays.DelayAferAttack = 0
        end
        local attackType = attackParams.AttackType or "Default"
        local statusEffects = attackParams.StatusEffects

        -- Damage calculation
        local critChance = self:GetStat("CritChance")
        local isCrit = attackParams.IsCrit or UnitUtils:IsCrit(critChance, attackParams)
        local ticks = attackParams.Ticks or attackDelays.Ticks or 1

        local rawDamage = (attackParams.Damage or self:GetDamage(buffedStats and buffedStats.Damage))
            * (attackParams.DamageMultiplier or 1)
        local critDamage = self:GetCritDamage(rawDamage)

        local finalDamage = isCrit and critDamage or rawDamage
        local tickDamage = finalDamage / ticks
        self:PredictDamageFromHitbox(cachedHitboxResult, finalDamage)

        self.AttackStarted:Fire(skillName, attackType, {
            AttackId = attackId,
            TargetId = targetId,
            TargetCFrame = targetCFrame,
            AttackDelays = attackDelays,
            HitboxResult = cachedHitboxResult,
            IsCrit = isCrit,
            AttackParams = attackParams
        })

        if attackParams.AllowOverlap then
            releaseUnit()
        end

        -- Follow the target so ticks land where it is now, or where it was last seen if
        -- it died
        local trackedPosition = nil
        if attackParams.TrackTarget and targetId ~= "NONE" then
            trackedPosition = targetCFrame.Position
            attackMaid:Add(RunService.Heartbeat:Connect(function()
                local enemyCFrame = Nodes.GET_ENEMY_CFRAME:InvokeSelf(targetId)
                if enemyCFrame then
                    trackedPosition = enemyCFrame.Position
                end
            end))
        end

        self.TimeManager:Wait(attackDelays.DelayBeforeAttack)

        -- Attack
        for currentTick = 1, attackDelays.Ticks do
            local tickDelay = attackDelays.DelayBetweenTicks
            tickDelay = typeof(tickDelay) == "table" and tickDelay[currentTick] or tickDelay or 0.1

            -- Cast new hitbox. A released attack's target is no longer the unit's, so
            -- only its aim follows
            if trackedPosition then
                aimPosition = trackedPosition
                if not released then
                    self:SetTargetPosition(trackedPosition)
                end
            end
            local hitboxResult, caughtBy = castHitbox()
            local mergedHitboxResult = TableUtils.Merge(hitboxResult, cachedHitboxResult)
            local mergedCaughtBy = if caughtBy or cachedCaughtBy
                then TableUtils.Merge(caughtBy, cachedCaughtBy)
                else nil

            if attackParams.IgnoreCachedHitbox then
                mergedHitboxResult = hitboxResult
                mergedCaughtBy = caughtBy
            end

            -- Update damage prediction for new hitbox result
            local remainingTicks = ticks - currentTick + 1
            local remainingDamage = tickDamage * remainingTicks
            self:PredictDamageFromHitbox(hitboxResult, remainingDamage)
            TableUtils.Merge(hitEnemies, mergedHitboxResult)

            -- Tick damage
            self.AttackTicked:Fire(targetId, attackDelays, mergedHitboxResult, attackId)
            if currentTick == 1 then
                for _, hitUnit in getHitUnits() do
                    for effectName, unitEffectInfo in statusEffects or self:GetStatusEffects() do
                        self:ApplyStatusEffectToUnit(hitUnit, effectName, unitEffectInfo)
                    end
                end
            end
            deferOwned(self.Maid, Unit.DamageEnemiesFromID, self, mergedHitboxResult, {
                IsCrit = isCrit,
                Damage = tickDamage,
                InitialDamage = tickDamage,

                Tick = currentTick,
                TotalTicks = ticks,

                SkillName = skillName,
                HitboxType = attackParams.HitboxType,
                HitboxTypes = mergedCaughtBy,
                AttackType = attackType,
                AttackId = attackId,
                StatusEffects = statusEffects
            })
            self.TimeManager:Wait(tickDelay / attackDelays.AttackSpeed)
        end

        -- End attack
        self.TimeManager:Wait(attackDelays.DelayAferAttack)
        self.AttackEnded:Fire(skillName, attackType, {
            AttackId = attackId,
            TargetId = targetId,
            AttackDelays = attackDelays,
            HitboxResult = cachedHitboxResult,
            IsCrit = isCrit,
            AttackParams = attackParams
        })
        attackMaid:Destroy()
        pcall(task.defer, self.NextAttack, self)
    end)

    -- Cleanup
    attackMaid:Add(self.Stunned:Once(function()
        attackMaid:Destroy()
    end))

    attackMaid:Add(function()
        pcall(task.cancel, mainThread)
        mainThread = nil
    end)

    attackMaid:Add(function()
        if not self.ReleasedAttacks then
            return
        end
        self.ReleasedAttacks[attackMaid] = nil
        -- A released attack already finished its hold on the unit
        if released then
            return
        end
        self:FinishAttack(attackParams)
    end)

    return attackMaid
end

function Unit.FinishAttack(self: Unit, attackParams: AttackParams)
    self.AttackStopped:Fire()
    if self.Replica.Destroyed then
        return
    end

    if not attackParams.KeepTarget then
        self:ResetTarget()
    end

    self.Replica:Set({ "IsAttacking" }, nil)
end

function Unit.IsAttacking(self: Unit): boolean
    return self.Replica.Data.IsAttacking
end

-- YIELD
function Unit.WaitForAttackFinished(self: Unit)
    if self:IsAttacking() and self:GetTargetID() then
        self.AttackStopped:Wait()
    end
end

function Unit.CanAttack(self: Unit): boolean
    local states = {
        self:GetTargetPosition(),
        self:IsAttacking(),
        self:IsStunned(),
        -- Queued attacks wait for the move to end; MoveToCFrame starts them on arrival
        self:IsMoving()
    }

    for _, value in states do
        if value then
            return false
        end
    end

    return true
end

function Unit.GetNextAttack(self: Unit): number?
    local bestPriority = nil
    for priority, queue in self.QueuedAttacks do
        if #queue <= 0 then
            continue
        end
        if not bestPriority or priority < bestPriority then
            bestPriority = priority
        end
    end
    return bestPriority
end

function Unit.NextAttack(self: Unit)
    if not self:CanAttack() then
        return
    end
    local priority = self:GetNextAttack()
    if not priority then
        return
    end

    local queuedAttack: QueuedAttack = table.remove(self.QueuedAttacks[priority], 1)
    if not queuedAttack then
        return
    end

    if #self.QueuedAttacks[priority] <= 0 then
        self.QueuedAttacks[priority] = nil
    end

    local attackMaid = self:Attack(queuedAttack.SkillName, queuedAttack)
    attackMaid:Add(queuedAttack.Maid)

    local owner = self:GetOwner()
    local playerClass = PlayerClasses[owner]
    if playerClass then
        local attackParams = queuedAttack.AttackParams
        playerClass:IncrementQuestObjective("UnitAttack", 1, {
            AttackType = attackParams and attackParams.AttackType
        })
    end
    -- self.Maid.NextAttackThread = thread
end

function Unit.QueueAttack(self: Unit, skillName: string?, attackParams: AttackParams?, priority: number?): QueuedAttack
    local priority = priority or 0
    if not self.QueuedAttacks[priority] then
        self.QueuedAttacks[priority] = {}
    end

    local newAttack = {
        SkillName = skillName,
        AttackParams = attackParams,
        Started = Signal.new(),
        Stopped = Signal.new(),
        Maid = Maid.new()
    }

    newAttack.Maid:Add(function()
        if not self or not next(self) then
            return
        end
        if not self.QueuedAttacks or not self.QueuedAttacks[priority] then
            return
        end

        local index = table.find(self.QueuedAttacks[priority], newAttack)
        if index then
            table.remove(self.QueuedAttacks[priority], index)
        end
    end)

    newAttack.Maid:Add(function()
        newAttack.Stopped:Fire()
    end)

    newAttack.Maid:Add(function()
        for k, v in newAttack do
            if Signal:Is(v) then
                v:Destroy()
            end
        end
        newAttack = nil
    end)

    table.insert(self.QueuedAttacks[priority], newAttack)
    self:NextAttack()
    return newAttack
end

function Unit.ClearQueuedAttacks(self: Unit)
    for priority, attacks in self.QueuedAttacks do
        for index, attack in attacks do
            attack.Maid:Destroy()
        end
    end
    table.clear(self.QueuedAttacks)
end

function Unit.StopAttackLoop(self: Unit)
    self.Maid.AttackConnection = nil
end

function Unit.IsAttackLoopPaused(self: Unit): boolean
    if self.AttackLoopPaused > 0 then
        return true
    end

    if self:IsMoving() then
        return true
    end

    if not self.Maid.AttackConnection then
        return true
    end

    return false
end

function Unit.StopAttack(self: Unit)
    self.Maid.AttackMaid = nil
    for releasedMaid in table.clone(self.ReleasedAttacks) do
        releasedMaid:Destroy()
    end
    self.SearchingTarget = nil
    self:StopVFX()

    if self.CurrentAttack and next(self.CurrentAttack) then
        self.CurrentAttack.Maid:Destroy()
    end
    self.CurrentAttack = nil
end

function Unit.ResetAttackTime(self: Unit)
    self.LastAttackTime = 0
end

function Unit.SetAttackTime(self: Unit, time: number)
    self.LastAttackTime = time
end

function Unit.PauseAttackLoop(self: Unit)
    self.AttackLoopPaused += 1
end

function Unit.ResumeAttackLoop(self: Unit)
    self.AttackLoopPaused = math.max(self.AttackLoopPaused - 1, 0)
end

function Unit.SetIdleAnimation(self: Unit, animationName: string)
    self.Replica:Set({ "IdleAnimationName" }, animationName)
end

function Unit.ResetIdleAnimation(self: Unit)
    self.Replica:Set({ "IdleAnimationName" }, nil)
end

function Unit.StartAttackLoop(self: Unit)
    local isFirstAttack = true
    local lastAttackName = self:GetCurrentSkill()
    self.CurrentAttack = nil

    local function canAttack()
        if self.CurrentAttack and next(self.CurrentAttack) then
            return
        end
        if self:IsAttacking() then
            return
        end
        return true
    end

    local function queueAttack()
        if not canAttack() then
            return
        end
        self.AttackStarting:Fire(isFirstAttack)

        if self:IsSupport() then
            return
        end
        self.CurrentAttack = self:QueueAttack()

        self.Maid.CurrentAttackStarted = self.CurrentAttack.Started:Once(function()
            self.CurrentAttack = nil
            self.LastAttackTime = self.TimeManager.Time
            self.Maid.CurrentStopped = nil
        end)

        self.Maid.CurrentAttackStopped = self.CurrentAttack.Stopped:Once(function()
            self.CurrentAttack = nil
            self.Maid.CurrentStarted = nil
        end)
    end

    self.Maid.AttackConnection = RunService.Heartbeat:Connect(function()
        if self.Replica.Destroyed then
            return
        end
        if self:IsAttackLoopPaused() then
            return
        end
        if self:IsStunned() then
            return
        end

        local interval = self:GetStat("SPA") or 1
        local newAttackName = self:GetCurrentSkill()
        local isNewAttack = lastAttackName ~= newAttackName

        if isNewAttack or isFirstAttack then
            isFirstAttack = false
            lastAttackName = newAttackName
            queueAttack()
            return
        end

        if self.TimeManager.Time - self.LastAttackTime >= interval then
            queueAttack()
            return
        end
    end)
end

function Unit.IsSupport(self: Unit): boolean
    local upgradeInfo = self:GetUpgradeStats()
    if upgradeInfo.HitboxType == "Support" then
        return true
    elseif upgradeInfo.HitboxType == "Farm" then
        return true
    end

    return false
end

function Unit.IsFarm(self: Unit, upgrade: number?): boolean
    return self:GetUpgradeStats(upgrade).HitboxType == "Farm"
end

function Unit.IsEnemyAlive(self: Unit, enemy: {})
    return next(enemy) ~= nil
end

function Unit.Stun(self: Unit, stunInfo: Types.StunInfo?)
    local stunInfo = stunInfo or {} :: Types.StunInfo
    local stunId = stunInfo.StunId or tostring(self.Replica.Id) .. "_STUN"
    local stunDuration = stunInfo.Duration or 1
    local stunSource = stunInfo.Source or "Game"

    -- Uncleansable stuns (e.g. a unit's own exhaustion) can't be escaped: they ignore
    -- stun immunity and BeforeStunApplied hooks, and take over a stun already running,
    -- keeping whichever lasts longer
    local uncleansable = stunInfo.Uncleansable == true
    if uncleansable then
        local currentStun = self:IsStunned()
        local timeLeft = self:GetStunTimeLeft()
        if currentStun and currentStun.Uncleansable and timeLeft >= stunDuration then
            return
        end
        stunDuration = math.max(stunDuration, timeLeft)
    else
        if self:IsStunned() then
            return
        end
        if self:IsStunImmune() then
            return
        end
        if isBlockedEnemySource(stunSource) then
            return
        end
    end

    local stunData = {
        Source = stunSource,
        Duration = stunDuration,
        StartTime = self.TimeManager.Time,
        -- Set when this stun bounced off a reflecting unit, so it is never reflected
        -- again
        Reflected = stunInfo.Reflected,
        Uncleansable = uncleansable or nil
    }

    if not uncleansable then
        self:FireHook("BeforeStunApplied", stunData)
        if not stunData or not next(stunData) then
            return
        end
        if stunData.Duration <= 0 then
            return
        end
        -- Hooks can shorten the stun (not just veto it), so the timer follows their
        -- duration
        stunDuration = stunData.Duration
    end

    if self:IsAttacking() then
        self.AttackStopped:Fire()
    end

    self.Replica:Set({ "Stunned" }, stunData)
    self.Stunned:Fire(stunInfo)
    self:ResetTarget()

    self.Maid.StunThread = self.TimeManager:Delay(stunDuration, function()
        if self.Replica.Destroyed then
            return
        end
        self.Replica:Set({ "Stunned" }, nil)
        task.defer(self.NextAttack, self)
    end)
end

function Unit.IsStunImmune(self: Unit)
    return self.Replica.Data.StunImmune == true
end

function Unit.SetSellable(self: Unit, value: boolean)
    self.SellableOverride = if value then nil else false
    self:RefreshSellable()
end

function Unit.SetUpgradeable(self: Unit, value: boolean)
    self.Replica:Set({ "Unupgradeable" }, not value)
end

function Unit.SetStunImmune(self: Unit, value: boolean)
    self.Replica:Set({ "StunImmune" }, value)
    self.Maid.StunImmuneThread = nil
    self.StunImmuneEndTime = nil
end

function Unit.MakeStunImmune(self: Unit, duration: number?, cleanse: boolean?)
    if cleanse then
        self:CleanseStun()
    end

    -- Already immune with no timer (set directly, or with no duration): stays that way
    if self:IsStunImmune() and not self.StunImmuneEndTime then
        return
    end

    if not duration then
        self:SetStunImmune(true)
        return
    end

    -- Overlapping windows keep whichever ends last. Restoring the state from before this
    -- call instead would leave the unit immune forever when called during another window
    -- (e.g. an uncleansable stun, which ignores immunity, landing inside one)
    local endTime = self.TimeManager.Time + duration
    if self.StunImmuneEndTime and self.StunImmuneEndTime >= endTime then
        return
    end

    self:SetStunImmune(true)
    self.StunImmuneEndTime = endTime

    local thread = self.TimeManager:Delay(duration, function()
        self:SetStunImmune(false)
    end)

    -- shut "unable to Cancel thread"
    self.Maid.StunImmuneThread = function()
        pcall(task.cancel, thread)
        thread = nil
    end
end

-- Seconds until the current stun ends (0 when not stunned)
function Unit.GetStunTimeLeft(self: Unit): number
    local stunData = self:IsStunned()
    if not stunData then
        return 0
    end

    local startTime = stunData.StartTime or self.TimeManager.Time
    return math.max(startTime + stunData.Duration - self.TimeManager.Time, 0)
end

-- True when stunned by a stun CleanseStun can remove
function Unit.IsStunCleansable(self: Unit): boolean
    local stunData = self:IsStunned()
    return stunData ~= nil and not stunData.Uncleansable
end

-- `force` also removes an uncleansable stun, for the few effects allowed to (e.g.
-- $UnohanaPassive1 on $UnohanaPassive2's stun)
function Unit.CleanseStun(self: Unit, force: boolean?): boolean?
    if not self:IsStunned() then
        return
    end
    if not force and not self:IsStunCleansable() then
        return
    end

    self.Maid.StunThread = nil
    self.Replica:Set({ "Stunned" }, nil)
    task.defer(self.NextAttack, self)
    return true
end

-- // Attributes
function Unit.SetAttribute(self: Unit, attribute: string, value: any)
    self.Replica:Set({ "Attributes", attribute }, value)
    self.AttributeChanged:Fire(attribute, value)
end

function Unit.IsActive(self: Unit): boolean
    return self.Replica and not self.Replica.Destroyed
end

function Unit.GetAttribute(self: Unit, attribute: string): any?
    return self.Replica.Data.Attributes[attribute]
end

function Unit.GetAttributes(self: Unit): { [string]: any? }
    return self.Replica.Data.Attributes
end

-- // Meta Data Stores references only. Does not manage or destroy values.
function Unit.SetMetaValue(self: Unit, valueName: string, value: any)
    self.MetaData[valueName] = value
end

-- Expected to be read-only
function Unit.GetMetaValue(self: Unit, valueName: string)
    return self.MetaData[valueName]
end

-- Expected to be read-only
function Unit.GetMetaData(self: Unit)
    return self.MetaData
end

-- // Meter
function Unit.GetMeter(self: Unit, meterName: string, params: MeterClass.Parameters?): MeterClass.Class
    local meter = self.Meters[meterName]
    if not meter and params then
        local params: MeterClass.Parameters = params or {}
        local passiveInfo = Information.Passives:GetInfo(params.Passive or meterName) or {}
        local abilityInfo = Information.Abilities:GetInfo(params.Ability or meterName) or {}
        local displayName = passiveInfo.DisplayName or abilityInfo.DisplayName

        local mergedParams = TableUtils.Merge({
            DisplayName = displayName or meterName,
            TooltipTitle = displayName,
            Passive = if next(passiveInfo) then meterName else nil,
            Ability = if next(abilityInfo) then meterName else nil
        }, params)

        meter = MeterClass.new(mergedParams)
        meter.Replica:SetParent(self.Replica)
        meter.Maid:GiveTask(function()
            self.Meters[meterName] = nil
        end)

        self.Meters[meterName] = meter
        self.Maid:GiveTask(meter)
        self.MeterAdded:Fire(meterName, meter)
    end

    if not meter then
        warn(`Unable to get meter {meterName}!`)
    end
    return meter
end

-- // Counter
function Unit.GetCounter(self: Unit, counterName: string, params: CounterClass.Parameters?): CounterClass.Class
    local counter = self.Counters[counterName]
    if not counter and params then
        local params: CounterClass.Parameters = params or {}
        local passiveInfo = Information.Passives:GetInfo(params.Passive or counterName) or {}
        local abilityInfo = Information.Abilities:GetInfo(params.Ability or counterName) or {}
        local displayName = passiveInfo.DisplayName or abilityInfo.DisplayName

        local mergedParams = TableUtils.Merge({
            DisplayName = displayName or counterName,
            TooltipTitle = displayName,
            Passive = if next(passiveInfo) then counterName else nil,
            Ability = if next(abilityInfo) then counterName else nil
        }, params)

        counter = CounterClass.new(mergedParams)
        counter.Replica:SetParent(self.Replica)
        counter.Maid:GiveTask(function()
            self.Counters[counterName] = nil
        end)

        self.Counters[counterName] = counter
        self.Maid:GiveTask(counter)
        self.CounterAdded:Fire(counterName, counter)
    end

    if not counter then
        warn(`Unable to get counter {counterName}!`)
    end

    return counter
end

-- // Timer
function Unit.GetTimer(self: Unit, timerName: string, params: TimerClass.Parameters?): TimerClass.Class
    local timer = self.Timers[timerName]
    if not timer and params then
        local params: TimerClass.Parameters? = params or {}
        local passiveInfo = Information.Passives:GetInfo(params.Passive or timerName) or {}
        local abilityInfo = Information.Abilities:GetInfo(params.Ability or timerName) or {}
        local displayName = passiveInfo.DisplayName or abilityInfo.DisplayName

        local mergedParams = TableUtils.Merge({
            DisplayName = displayName or timerName,
            TooltipTitle = displayName,
            Passive = if next(passiveInfo) then timerName else nil,
            Ability = if next(abilityInfo) then timerName else nil
        }, params)
        timer = TimerClass.new(mergedParams, self.TimeManager)

        timer.Replica:SetParent(self.Replica)
        timer.Maid:GiveTask(function()
            self.Timers[timerName] = nil
        end)

        self.Timers[timerName] = timer
        self.Maid:GiveTask(timer)
        self.TimerAdded:Fire(timerName, timer)
    end

    if not timer then
        warn(`Unable to get timer {timerName}!`)
    end
    return timer
end

function Unit.WaitForEntryValue(self: Unit, entry: {}, value: string, maxTime: number?): any?
    local startTime = os.clock()
    local maxTime = maxTime or 10

    if not entry then
        warn(`invalid entry passed`)
        return
    end

    while os.clock() - startTime < maxTime and not entry[value] do
        task.wait()
    end

    if not entry[value] then
        warn(`Unable to find {value}!`)
        return
    end

    return entry[value]
end

function Unit.WaitForMeter(self: Unit, name: string): MeterClass.Class
    return self:WaitForEntryValue(self.Meters, name)
end

function Unit.WaitForCounter(self: Unit, name: string): CounterClass.Class
    return self:WaitForEntryValue(self.Counters, name)
end

function Unit.WaitForTimer(self: Unit, name: string): TimerClass.Class
    return self:WaitForEntryValue(self.Timers, name)
end

-- // Modes Options the owner picks between from the unit view (see UnitModes). Destroy
-- the mode to remove it
function Unit.AddMode(self: Unit, modeName: string, params: UnitModes.Parameters): UnitModes.Class
    local existing = self.Modes[modeName]
    if existing then
        existing:Destroy()
    end

    local mode = UnitModes.new(self, modeName, params)
    self.Modes[modeName] = mode
    return mode
end

function Unit.GetMode(self: Unit, modeName: string): UnitModes.Class?
    return self.Modes[modeName]
end

-- From the owner's request: returns whether it changed, and why not
function Unit.SetMode(self: Unit, modeName: string, optionName: string): (boolean, string?)
    local mode = self.Modes[modeName]
    if not mode then
        return false, "Invalid mode"
    end
    return mode:Set(optionName)
end

function Unit.RemoveMeter(self: Unit, meterName: string)
    local meter = self.Meters[meterName]
    if meter then
        meter:Destroy()
    end
end

-- // Hooks
function Unit.FireHook(self: Unit, hook: string, ...: unknown): ()
    HookDispatch.fire(self, hook, ...)
end

function Unit.AddHook<Args..., Results...>(self: Unit, hook: string, callback: (Args...) -> Results...): () -> ()
    return HookDispatch.add(self, hook, callback)
end

function Unit.BeforeStunApplied(self: Unit, callback: (stunInfo: Types.StunInfo) -> Types.StunInfo?)
    return self:AddHook("BeforeStunApplied", callback)
end

-- Veto hook: runs before a buff is wired to this unit. Set data.Canceled to refuse it
-- (the buff is never applied).
function Unit.BeforeBuffReceived(self: Unit, callback: (data: BuffReceiveData) -> ())
    return HookDispatch.beforeBuffReceived(self, callback)
end

function Unit.BeforeStatusEffectApplied(
    self: Unit,
    callback: (
        statusEffectParameters: StatusEffectClass.Parameters,
        enemy: EnemyClass.Class
    ) -> StatusEffectClass.Parameters?
)
    return self:AddHook("BeforeStatusEffectApplied", callback)
end

function Unit.BeforeAttackStarted(self: Unit, callback: (damageInfo: Types.DamageInfo) -> Types.DamageInfo?)
    return self:AddHook("BeforeAttackStarted", callback)
end

-- Runs once an attack has its target ("NONE" when it ignores targets), before its range,
-- hitbox, damage and crit are read
function Unit.BeforeAttackDamage(self: Unit, callback: (attackParams: AttackParams, targetId: string) -> ())
    return self:AddHook("BeforeAttackDamage", callback)
end

function Unit.BeforeDamageDealt(self: Unit, callback: (damageInfo: Types.DamageInfo) -> Types.DamageInfo?)
    return HookDispatch.beforeDamageDealt(self, callback)
end

function Unit.BeforeAbilityCooldownApplied(
    self: Unit,
    callback: (CooldownClass.CooldownParams) -> CooldownClass.CooldownParams?
)
    return self:AddHook("BeforeAbilityCooldownApplied", callback)
end

function Unit.AfterDamageDealt(
    self: Unit,
    callback: (
        damageInfo: Types.DamageInfo,
        takenDamageInfo: Types.TakenDamageInfo
    ) -> (Types.DamageInfo?, Types.TakenDamageInfo?)
)
    return self:AddHook("AfterDamageDealt", callback)
end

-- // Destroy
function Unit.Destroy(self: Unit)
    if self.IsDestroying then
        return
    end
    self.IsDestroying = true
    self.Destroying:Fire()

    -- After the maid: a destroyed clock ends the waits still on it, which would run what
    -- the maid is about to cancel
    local timeManager = self.TimeManager
    self.Maid:Destroy()
    self.Replica:Destroy()
    timeManager:Destroy()
    table.clear(self :: any)
    setmetatable(self :: any, nil)
end

Nodes.GET_GAME_UNIT_FROM_ID:IgnoreClient()
Nodes.GET_GAME_UNIT_FROM_ID:Connect(Unit.GetFromReplicaID)

Nodes.GET_ALL_UNITS:IgnoreClient()
Nodes.GET_ALL_UNITS:Connect(Unit.GetAll)

return Unit
