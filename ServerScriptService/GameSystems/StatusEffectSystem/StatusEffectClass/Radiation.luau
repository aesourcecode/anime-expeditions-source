local ServerScriptService = game:GetService("ServerScriptService")

local EnemyClass = require(ServerScriptService.GameSystems.EnemySystem.EnemyClass)

local Components = ServerScriptService.GameSystems.StatusEffectSystem.Components
local BaseEffect = require(Components.BaseEffect)
local Lifetime = require(Components.Lifetime)
local Ticker = require(Components.Ticker)
local StackingFactor = require(Components.StackingFactor)
local EffectDamage = require(Components.Rules.EffectDamage)

--[[
$Radiation: Enemies take {DamageFactor}x damage in {Ticks} ticks over {Duration} seconds.
Non-Boss enemies with $Radiation will be executed at or below {ExecuteThreshold}% Health.

Applied by $CidPassive3 (0.1x, 7 ticks over 14s, execute at 10%) after Cid attacks the
same enemy 3 times. Further attacks on an afflicted enemy boost the damage factor by +0.15
(0.1 -> 0.25 -> ... up to 0.85); each boost is one stack (max 5). The placement that
applied it also refreshes it: 7 more ticks and the full duration from then, with a tick
that's already scheduled keeping its time. $CidAbility1 removes every Radiation on the
map, gaining damage per stack removed.

Stacks, the current factor and whether it's capped are sent to clients
(Enemy:SetStatusEffectStacks) for the badge on its icon, and cleared when it's destroyed.

Only one per enemy (BaseEffect.MaxInstances). Built from components (see
Components/BaseEffect).

Icon: atomic (trefoil) symbol. Color: violet and pink.
]]

local StatusEffect = BaseEffect.extend({})

export type Parameters = BaseEffect.Parameters & {
    ExecuteThreshold: number?, -- 0 - 1
    FactorCap: number? -- the most the boosts can add over the base factor
}

export type Class = BaseEffect.Class & {
    Lifetime: Lifetime.Class,
    Ticker: Ticker.Class,
    Factor: StackingFactor.Class,
    ExecuteThreshold: number,
    ExecutePending: boolean?,

    Boost: (self: Class, amount: number) -> boolean,
    GetStacks: (self: Class) -> number,
    ResetBoosts: (self: Class) -> number,
    PublishStacks: (self: Class) -> (),
    Refresh: (self: Class) -> (),

    TryExecute: (self: Class) -> (),
    CanExecute: (self: Class) -> boolean,
    Execute: (self: Class) -> ()
}

function StatusEffect.new(enemy: EnemyClass.Class, params: Parameters): Class
    local self = BaseEffect.new(StatusEffect, enemy, params) :: Class
    local effectInfo = self.EffectInfo
    local duration = params.Duration or effectInfo.Duration or 14
    local ticks = params.Ticks or effectInfo.Ticks or 7

    self.ExecuteThreshold = params.ExecuteThreshold or 0.1

    self.Lifetime = self:Use(Lifetime.new(self.Clock, duration))
    self.Ticker = self:Use(Ticker.new(self.Clock, { Ticks = ticks, Over = duration }))
    self.Factor = self:Use(StackingFactor.new({
        Base = params.Scaling or effectInfo.Scaling or 0.1,
        MaxBonus = params.FactorCap or 0.75
    }))

    -- Each tick deals the current factor, so boosts apply to the ticks still to come
    self.Ticker.TickDue:Connect(function(tickIndex: number)
        self:DealTick(tickIndex)
    end)
    self.Lifetime.Expired:Connect(function()
        self:End()
    end)

    return self
end

function StatusEffect.GetScaling(self: Class): number
    return self.Factor:Get()
end

function StatusEffect.GetTicks(self: Class): number
    return self.Ticker.Ticks
end

function StatusEffect.GetDuration(self: Class): number
    return self.Lifetime.Duration
end

-- // Stacks Adds `amount` to the damage factor, up to the cap. Each boost that lands is
-- one stack
function StatusEffect.Boost(self: Class, amount: number): boolean
    local landed = self.Factor:Add(amount)
    if landed then
        self:PublishStacks()
    end
    return landed
end

function StatusEffect.GetStacks(self: Class): number
    return self.Factor:GetStacks()
end

-- Back to the base damage factor. Returns the stacks removed
function StatusEffect.ResetBoosts(self: Class): number
    local stacks = self.Factor:Reset()
    self:PublishStacks()
    return stacks
end

-- Sends the stacks to clients for the icon's badge (only once it's on the enemy)
function StatusEffect.PublishStacks(self: Class)
    if not self.IsActive then
        return
    end

    local target = self.Target
    if not target or not next(target) or not target.Alive then
        return
    end

    target:SetStatusEffectStacks(self.EffectName, {
        Stacks = self.Factor:GetStacks(),
        Factor = self.Factor:Get(),
        Capped = self.Factor:IsCapped()
    })
end

-- // Refresh {Ticks} more ticks and the full duration from now. A tick that's already
-- scheduled keeps its time, so refreshing on every attack can't hold the ticks back
function StatusEffect.Refresh(self: Class)
    self.Lifetime:Refresh()
    self.Ticker:Restart({ KeepPhase = true })
end

-- // Execute
function StatusEffect.Apply(self: Class)
    BaseEffect.Apply(self)
    if not next(self) then
        return
    end

    local target = self.Target
    local effectName = self.EffectName
    self.Maid:Add(function()
        if next(target) and target.Alive then
            target:SetStatusEffectStacks(effectName, nil)
        end
    end)
    self:PublishStacks()

    if not target.Alive or target:IsBoss() then
        return
    end

    local function tryExecute()
        self:TryExecute()
    end
    self.Maid:Add(target.HealthChanged:Connect(tryExecute))
    -- A shield blocks the execute, so it's retried once the shield is gone
    self.Maid:Add(target.ShieldChanged:Connect(tryExecute))
    self:TryExecute()
end

-- Deferred so the execute never runs inside the TakeDamage call that dropped the health
function StatusEffect.TryExecute(self: Class)
    if self.ExecutePending or not self:CanExecute() then
        return
    end

    self.ExecutePending = true
    task.defer(function()
        -- Removed before this ran: writing to it would make the cleared table look like a
        -- live effect
        if not next(self) then
            return
        end

        self.ExecutePending = nil
        self:Execute()
    end)
end

function StatusEffect.CanExecute(self: Class): boolean
    local target = self.Target
    if not target or not next(target) or not target.Alive then
        return false
    end
    if not target:CanRecieveDamage() then
        return false
    end
    if target:GetShield() > 0 then
        return false
    end
    if target:GetHealth() <= 0 then
        return false
    end

    return target:GetRemainHealthPercent() <= self.ExecuteThreshold
end

-- True damage for the remaining health
function StatusEffect.Execute(self: Class)
    if not self:CanExecute() then
        return
    end

    -- TakeDamage stops at overhealth, so that's cleared with its own hit first
    local overhealth = self.Target:GetOverhealth()
    if overhealth > 0 then
        EffectDamage.DealTrueDamage(self, overhealth)
        if not next(self) or not self:CanExecute() then
            return
        end
        if self.Target:GetOverhealth() > 0 then
            return
        end
    end

    EffectDamage.DealTrueDamage(self, self.Target:GetHealth())
end

return StatusEffect
