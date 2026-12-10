local ReplicatedStorage = game:GetService("ReplicatedStorage")

local EnemyUtils = require(ReplicatedStorage.Shared.EnemyUtils)
local Maid = require("@packages/Maid")
local Signal = require("@packages/Signal")

const EnemyInterval = require("./EnemyInterval")

--[[
    ModifierClass

    One instance per (enemy, modifier name). A modifier function receives it as its
    third argument and composes behaviour from the helpers below. Every helper funnels
    through `Activate`, so outside systems (e.g. AizenPassive3) can gate a modifier
    uniformly with `BeforeActivation` without knowing how it is triggered.

    Composition, not inheritance: nothing subclasses this. Unusual modifiers call
    `Activate` / `Try` directly; common shapes use `OnInterval`, `OnEvent`, `OnDeath`.

    While the enemy's modifiers are suppressed (Enemy.SuppressModifiers) a suppressible
    modifier does nothing: `Activate` refuses, and standing effects set up with
    `WhileActive` are cleaned until suppression ends.
]]

local ModifierClass = {}
ModifierClass.__index = ModifierClass

export type ActivationData = {
    -- `any` is EnemyClass.Class; naming it here would be a cyclic require.
    Enemy: any,
    Modifier: Class,
    Trigger: string,
    Context: { [string]: any }?,

    Canceled: boolean,
    CancelReason: string?
}

export type Hook = (ActivationData) -> ()
export type Body = (ActivationData, ...any) -> ()
export type ActiveSetup = (activeMaid: Maid.Class) -> ()

export type Class = typeof(setmetatable(
    {} :: {
        Name: string,
        Enemy: any,
        Data: { [string]: any },
        Maid: Maid.Class,

        Activated: Signal.Signal<ActivationData>,
        ActivationCanceled: Signal.Signal<ActivationData>,

        _activationHooks: { Hook },
        _marks: { [any]: any },
        _destroyed: boolean,

        -- WhileActive setups, and the maid holding what they set up while in effect
        _activeSetups: { ActiveSetup },
        _activeMaid: Maid.Class,
        _suppressed: boolean
    },
    ModifierClass
))

function ModifierClass.new(enemy: any, name: string): Class
    local self: Class = setmetatable({}, ModifierClass) :: any

    self.Name = name
    self.Enemy = enemy
    self.Data = enemy:GetModifierData(name)
    self.Maid = Maid.new()

    self.Activated = Signal.new()
    self.ActivationCanceled = Signal.new()
    self.Maid:GiveTask(self.Activated)
    self.Maid:GiveTask(self.ActivationCanceled)

    self._activationHooks = {}
    self._marks = {}
    self._destroyed = false

    self._activeSetups = {}
    self._activeMaid = Maid.new()
    self.Maid:GiveTask(self._activeMaid)
    self._suppressed = self:IsSuppressed()

    return self
end

-- // Gating

-- Instance and enemy table still exist. Deliberately not an `Alive` check: Enemy.Die sets
-- Alive = false before firing Died, and death-triggered activations (OnDeath) must pass.
function ModifierClass.IsIntact(self: Class): boolean
    local enemy = self.Enemy
    return not self._destroyed and enemy ~= nil and next(enemy) ~= nil
end

function ModifierClass.IsAlive(self: Class): boolean
    return self:IsIntact() and self.Enemy.Alive == true
end

-- The enemy's modifiers are suppressed and this one isn't a marker that keeps applying
function ModifierClass.IsSuppressed(self: Class): boolean
    local enemy = self.Enemy
    if not enemy or not enemy.AreModifiersSuppressed then
        return false
    end
    return EnemyUtils:IsModifierSuppressible(self.Name) and enemy:AreModifiersSuppressed()
end

-- Runs the BeforeActivation hooks. Returns true (and fires `Activated`) unless a hook
-- cancelled it, in which case `ActivationCanceled` fires and false is returned. While
-- suppressed it is cancelled before any hook runs, so no hook claims it.
function ModifierClass.Activate(self: Class, trigger: string, context: { [string]: any }?): (boolean, ActivationData?)
    if not self:IsIntact() then
        return false
    end

    local activationData: ActivationData = {
        Enemy = self.Enemy,
        Modifier = self,
        Trigger = trigger or "Manual",
        Context = context,

        Canceled = false,
        CancelReason = nil
    }

    if self:IsSuppressed() then
        activationData.Canceled = true
        activationData.CancelReason = "Suppressed"
        self.ActivationCanceled:Fire(activationData)
        return false, activationData
    end

    -- Snapshot: a hook may disconnect itself (or others) while we iterate.
    for _, hook in table.clone(self._activationHooks) do
        local success, result = pcall(hook, activationData)
        if not success then
            warn(`[Modifier {self.Name}]: BeforeActivation hook failed!\n{result}`)
        end
        if activationData.Canceled then
            break
        end
    end

    -- A hook may have removed the modifier or destroyed the enemy.
    if not self:IsIntact() then
        return false
    end

    if activationData.Canceled then
        self.ActivationCanceled:Fire(activationData)
        return false, activationData
    end

    self.Activated:Fire(activationData)
    return true, activationData
end

function ModifierClass.BeforeActivation(self: Class, hook: Hook): () -> ()
    table.insert(self._activationHooks, hook)

    return function()
        local index = table.find(self._activationHooks, hook)
        if index then
            table.remove(self._activationHooks, index)
        end
    end
end

-- // Marks: runtime tags other systems attach to this instance (e.g. which unit has
-- claimed it). Lives as long as the instance; cleared only by Destroy.

function ModifierClass.SetMark(self: Class, key: any, value: any)
    self._marks[key] = value
end

function ModifierClass.GetMark(self: Class, key: any): any?
    return self._marks[key]
end

-- // Composition helpers

-- Activate, and run `body(activationData, ...)` only if nothing cancelled. Inline
-- alternative to `Activated:Connect`.
function ModifierClass.Try(self: Class, trigger: string, context: { [string]: any }?, body: Body, ...: any): boolean
    local activated, activationData = self:Activate(trigger, context)
    if not activated or not activationData then
        return false
    end

    local success, result = pcall(body, activationData, ...)
    if not success then
        warn(`[Modifier {self.Name}]: body failed!\n{result}`)
    end
    return true
end

-- Every `interval` seconds of enemy time, try to activate with trigger "Interval".
function ModifierClass.OnInterval(self: Class, interval: number, body: Body): RBXScriptConnection
    local connection = EnemyInterval(self.Enemy, interval, function(totalExecutions: number)
        self:Try("Interval", { Tick = totalExecutions + 1 }, body)
    end)
    self.Maid:Add(connection)
    return connection
end

-- On `signal`, try to activate with trigger `triggerName` (default "Event"). `filter`
-- receives the signal arguments and can veto without counting as an activation attempt
-- (put counters/thresholds there so they advance even when the activation is cancelled).
-- `body` receives (activationData, ...signalArgs). Returns the connection. While
-- suppressed the filter isn't called, so its counters don't advance.
function ModifierClass.OnEvent(
    self: Class,
    signal: any,
    body: Body,
    filter: ((...any) -> boolean)?,
    triggerName: string?
)
    local connection = signal:Connect(function(...)
        if self:IsSuppressed() then
            return
        end
        if filter and not filter(...) then
            return
        end
        self:Try(triggerName or "Event", { Args = { ... } }, body, ...)
    end)
    self.Maid:Add(connection)
    return connection
end

-- On enemy death, try to activate with trigger "Death". `body` receives (activationData,
-- damageInfo, assistedUnits, assistedPlayers).
function ModifierClass.OnDeath(self: Class, body: Body)
    return self:OnEvent(self.Enemy.Died, body, nil, "Death")
end

-- // Standing effects

local function runSetup(self: Class, setup: ActiveSetup)
    local activeMaid = Maid.new()
    self._activeMaid:GiveTask(activeMaid)

    local success, result = pcall(setup, activeMaid)
    if not success then
        warn(`[Modifier {self.Name}]: WhileActive setup failed!\n{result}`)
    end
end

-- Runs `setup` whenever the modifier is in effect: now if it isn't suppressed, and again
-- each time suppression ends. `activeMaid` is cleaned when suppression starts and on
-- Destroy. Keep counters and one-time grants outside, so they survive and never repeat.
function ModifierClass.WhileActive(self: Class, setup: ActiveSetup)
    if self._destroyed then
        return
    end
    table.insert(self._activeSetups, setup)

    if not self._suppressed then
        runSetup(self, setup)
    end
end

-- Called by the enemy when its suppression starts or ends: cleans or re-runs the
-- WhileActive setups
function ModifierClass.UpdateSuppression(self: Class)
    if self._destroyed then
        return
    end

    local isSuppressed = self:IsSuppressed()
    if isSuppressed == self._suppressed then
        return
    end
    self._suppressed = isSuppressed

    if isSuppressed then
        self._activeMaid:DoCleaning()
        return
    end

    for _, setup in table.clone(self._activeSetups) do
        -- A setup may remove the modifier or suppress it again
        if self._destroyed or self._suppressed then
            break
        end
        runSetup(self, setup)
    end
end

-- // Destroy

function ModifierClass.Destroy(self: Class)
    if self._destroyed then
        return
    end
    self._destroyed = true

    table.clear(self._activationHooks)
    table.clear(self._marks)
    table.clear(self._activeSetups)
    self.Maid:Destroy()
end

return ModifierClass
