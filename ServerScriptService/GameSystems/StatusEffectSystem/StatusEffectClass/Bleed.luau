local ServerScriptService = game:GetService("ServerScriptService")
local HttpService = game:GetService("HttpService")

local EnemyClass = require(ServerScriptService.GameSystems.EnemySystem.EnemyClass)

local Components = ServerScriptService.GameSystems.StatusEffectSystem.Components
local BaseEffect = require(Components.BaseEffect)
local Lifetime = require(Components.Lifetime)
local Ticker = require(Components.Ticker)
local StackingFactor = require(Components.StackingFactor)
local Protection = require(Components.Protection)

--[[
$Bleed: Enemies take {DamageFactor}x damage in {Ticks} ticks over {Duration} seconds.

Applied by $AlucardPassive1, $GutsPassive1, $GutsPassive2, $ByakuyaPassive3 and any unit
whose sheet lists it (e.g. $KitePassive3). Every application is its own stack, so an enemy
can have any number at once; appliers that want one per enemy (Byakuya) keep it to one
through their own CooldownId.

What other units do to a Bleed goes through this class:
- $AlucardPassive2 takes over Bleed in range (Transfer), boosts its factor
  (AddDamageFactor), protects it from other units (Protect) and consumes it
  (CompleteInstantly).
- $GutsPassive1 deals what's left as True Damage (GetRemainingTicks) unless another unit
  protects it.
- $CursedFingerPassive changes Damage while it runs, so later ticks deal the new amount.

Built from components (see Components/BaseEffect).
]]

local StatusEffect = BaseEffect.extend({})

-- Every application is its own stack
StatusEffect.MaxInstances = math.huge

export type Parameters = BaseEffect.Parameters & {
    TransferredFrom: string? -- set by Transfer: the previous owner's unit ID
}

export type Class = BaseEffect.Class & {
    Lifetime: Lifetime.Class,
    Ticker: Ticker.Class,
    Factor: StackingFactor.Class,
    Protection: Protection.Class,

    AddDamageFactor: (self: Class, amount: number) -> (),
    GetRemainingTicks: (self: Class) -> number,
    CompleteInstantly: (self: Class) -> number,

    Protect: (self: Class, unit: any) -> (),
    CanBeModifiedBy: (self: Class, unit: any) -> boolean,
    Transfer: (self: Class, unit: any, extraParams: { [string]: any }?) -> Class?
}

function StatusEffect.new(enemy: EnemyClass.Class, params: Parameters): Class
    local self = BaseEffect.new(StatusEffect, enemy, params) :: Class
    local effectInfo = self.EffectInfo
    local duration = params.Duration or effectInfo.Duration or 1
    local ticks = params.Ticks or effectInfo.Ticks or 0

    self.Lifetime = self:Use(Lifetime.new(self.Clock, duration))
    self.Ticker = self:Use(Ticker.new(self.Clock, { Ticks = ticks, Over = duration }))
    self.Factor = self:Use(StackingFactor.new({
        Base = params.Scaling or effectInfo.Scaling or 0,
        MaxBonus = math.huge
    }))
    self.Protection = self:Use(Protection.new())

    -- Each tick deals the current factor and Damage, so changes apply to the ticks still
    -- to come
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

-- // Damage Damage factors are additive: a 0.25 factor with +0.05 becomes 0.3
function StatusEffect.AddDamageFactor(self: Class, amount: number)
    self.Factor:Add(amount)
end

function StatusEffect.GetRemainingTicks(self: Class): number
    return self.Ticker:GetRemainingTicks()
end

-- Deals every remaining tick right now, then ends the effect as if it ran out (Ended
-- fires). Each tick still rolls DoT crit and counts as this effect's damage. Returns the
-- damage dealt
function StatusEffect.CompleteInstantly(self: Class): number
    if not self.IsActive then
        return 0
    end

    local dealtDamage = 0
    while next(self) and self.Target.Alive do
        local tickIndex = self.Ticker:TakeNext()
        if not tickIndex then
            break
        end
        dealtDamage += self:DealTick(tickIndex)
    end

    -- A tick can kill the target, and a listener on its damage can remove this effect
    if next(self) then
        self:Finish(self.Target.Alive == true)
    end
    return dealtDamage
end

-- // Ownership A protected Bleed can only be changed, taken over or consumed by the unit
-- protecting it. Anything that changes another unit's Bleed checks CanBeModifiedBy first
function StatusEffect.Protect(self: Class, unit)
    self.Protection:Set(unit)
end

function StatusEffect.CanBeModifiedBy(self: Class, unit): boolean
    return self.Protection:Allows(unit)
end

-- Re-applies what's left of this Bleed (damage, factor, remaining ticks and time) as the
-- given unit's, then removes this one. The new one is added first, so the enemy is never
-- without it, and ends when this one would have. The previous owner's lockout is cleared,
-- since it no longer has a Bleed running. Not a new application: skips CanApply, the
-- apply cap, quests and stats. Returns nil if nothing was left to transfer
function StatusEffect.Transfer(self: Class, unit, extraParams: { [string]: any }?): Class?
    local target = self.Target
    if not self.IsActive or not target or not target.Alive or self.Unit == unit then
        return nil
    end

    local totalTicks = self.Ticker.Ticks
    local remainingTicks = self.Ticker:GetRemainingTicks()
    local remainingDuration = self.Lifetime:GetRemaining()
    -- Every tick already landed: only the icon is left until it runs out
    if totalTicks > 0 and remainingTicks <= 0 then
        return nil
    end
    if remainingDuration <= 0 then
        return nil
    end

    -- Damage is shared across ticks, so fewer ticks keep the same per-tick damage with a
    -- smaller total
    local remainingShare = if totalTicks > 0 then remainingTicks / totalTicks else 1
    local params: Parameters = table.clone(self.Parameters) :: any
    params.Source = unit.ID
    params.Unit = unit
    params.Damage = self.Damage * remainingShare
    params.Scaling = self.Factor:Get()
    params.DecayedDamageScaling = self.DecayedDamageScaling
    params.Ticks = remainingTicks
    params.Duration = remainingDuration
    params.CooldownId = self.EffectName .. "Transfer" .. HttpService:GenerateGUID(false)
    params.IgnoreCooldown = true
    params.IgnoreApplyCount = true
    params.CountTowardCap = false
    params.Transferred = true
    params.TransferredFrom = self.Source
    for key, value in extraParams or {} do
        (params :: any)[key] = value
    end

    local newEffect = StatusEffect.new(target, params)
    newEffect:Apply()
    if next(newEffect) and unit.StoreStatusEffect then
        unit:StoreStatusEffect(newEffect)
    end

    if self.Cooldown then
        self:ResetCooldown()
    end
    self.ForceRemoved = true
    self:Destroy()

    -- A listener on the enemy can remove it as soon as it's added (e.g. a cleanse)
    return if next(newEffect) then newEffect else nil
end

return StatusEffect
