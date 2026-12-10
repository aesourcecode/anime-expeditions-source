local ServerScriptService = game:GetService("ServerScriptService")

local EnemyClass = require(ServerScriptService.GameSystems.EnemySystem.EnemyClass)

local Components = ServerScriptService.GameSystems.StatusEffectSystem.Components
local BaseEffect = require(Components.BaseEffect)
local Lifetime = require(Components.Lifetime)
local Ticker = require(Components.Ticker)
local StackingFactor = require(Components.StackingFactor)

local BURN = "Fire"

local StatusEffect = BaseEffect.extend({})

export type Parameters = BaseEffect.Parameters & {
    BurnBonus: number?,
    EnhancementCap: number?
}

export type Class = BaseEffect.Class & {
    Lifetime: Lifetime.Class,
    Ticker: Ticker.Class,
    Factor: StackingFactor.Class,
    BurnBonus: number,

    ConsumeBurn: (self: Class, burn: any) -> ()
}

function StatusEffect.new(enemy: EnemyClass.Class, params: Parameters): Class
    local self = BaseEffect.new(StatusEffect, enemy, params) :: Class
    local effectInfo = self.EffectInfo
    local duration = params.Duration or effectInfo.Duration or 5
    local ticks = params.Ticks or effectInfo.Ticks or 5

    self.BurnBonus = params.BurnBonus or 0

    self.Lifetime = self:Use(Lifetime.new(self.Clock, duration))
    self.Ticker = self:Use(Ticker.new(self.Clock, { Ticks = ticks, Over = duration }))
    self.Factor = self:Use(StackingFactor.new({
        Base = params.Scaling or effectInfo.Scaling or 0,
        MaxBonus = params.EnhancementCap or 0
    }))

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

function StatusEffect.Apply(self: Class)
    BaseEffect.Apply(self)
    if not next(self) then
        return
    end

    local target = self.Target
    self.Maid:Add(target.StatusEffectAdded:Connect(function(_effectName, _effectCount, statusEffect)
        self:ConsumeBurn(statusEffect)
    end))

    for _, statusEffect in table.clone(target.StatusEffects) do
        self:ConsumeBurn(statusEffect)
    end
end

function StatusEffect.ConsumeBurn(self: Class, burn)
    if not next(burn) or burn.EffectName ~= BURN then
        return
    end
    if burn.CanBeModifiedBy and not burn:CanBeModifiedBy(self.Unit) then
        return
    end
    if not self.Factor:Add(self.BurnBonus) then
        return
    end

    burn.ForceRemoved = true
    burn:Destroy()
end

return StatusEffect
