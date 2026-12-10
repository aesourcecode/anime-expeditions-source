local ServerScriptService = game:GetService("ServerScriptService")

local EnemyClass = require(ServerScriptService.GameSystems.EnemySystem.EnemyClass)

local Components = ServerScriptService.GameSystems.StatusEffectSystem.Components
local BaseEffect = require(Components.BaseEffect)
local Lifetime = require(Components.Lifetime)

--[[
$Gloom: Enemies afflicted are immobilized for {ImmobilizeDuration}s and cannot inflict
$StatusEffects on units for the effect's duration

Lasts {Duration}s; the immobilize only covers the first {ImmobilizeDuration}s of it.
Applied by $PeronaPassive1 (and $PeronaEquipmentPassive1, the same module with its own
values) when a $OnePieceCategory unit attacks an enemy in Perona's range. Perona's attacks
on an enemy with it inflict $Possession, and deaths while afflicted feed $PeronaPassive2's
explosion.

Only one per enemy (BaseEffect.MaxInstances). Hits while it's on the enemy don't refresh
it, so it lasts exactly {Duration}s; a new one (and a new immobilize) can land once it
ends and its sheet Cooldown is over.

Gloom does the immobilize itself (Enemy.Immobilize), with no Stun on the enemy, but only
when a Stun from the unit that applied it could land, and it counts as one
(Unit.ClaimStatusEffect): it respects the Immunity modifier, the Boss stun cap and Stun's
cooldown, and uses them up like a Stun would. Gloom itself always lands and keeps the
enemy from stunning or debuffing units (Enemy.CanInflictStatusEffects, checked in
Unit.Stun and Unit.ReceiveBuff). The hold ends after {ImmobilizeDuration}s, or with Gloom
if that's sooner. Since there's no Stun on the enemy, things that react to enemy Stuns or
crowd control (e.g. $ByakuyaPassive1) don't react to the immobilize.

Built from components (see Components/BaseEffect).

Icon: sad chubby ghost with three lines of sadness on the top corner of its head. Sheet:
no Stun, no crowd control tags.
]]

local StatusEffect = BaseEffect.extend({})

-- Read by Enemy.CanInflictStatusEffects
StatusEffect.BlocksInflicting = true

export type Parameters = BaseEffect.Parameters & {
    ImmobilizeDuration: number?
}

export type Class = BaseEffect.Class & {
    Lifetime: Lifetime.Class,
    ImmobilizeDuration: number
}

function StatusEffect.new(enemy: EnemyClass.Class, params: Parameters): Class
    local self = BaseEffect.new(StatusEffect, enemy, params) :: Class

    self.ImmobilizeDuration = params.ImmobilizeDuration or 0

    self.Lifetime = self:Use(Lifetime.new(self.Clock, params.Duration or self.EffectInfo.Duration or 8))
    self.Lifetime.Expired:Connect(function()
        self:End()
    end)

    return self
end

function StatusEffect.GetDuration(self: Class): number
    return self.Lifetime.Duration
end

function StatusEffect.Apply(self: Class)
    BaseEffect.Apply(self)
    if not next(self) then
        return
    end

    local unit = self.Unit
    local target = self.Target
    if self.ImmobilizeDuration <= 0 or not unit or not next(unit) then
        return
    end

    local holdDuration = unit:ClaimStatusEffect(target, "Stun", { Duration = self.ImmobilizeDuration })
    if not holdDuration or holdDuration <= 0 then
        return
    end

    local release = target:Immobilize(self.EffectName)
    self.Maid:Add(release)

    -- On Gloom's clock, so pausing Gloom pauses the hold too
    local hold = self:Use(Lifetime.new(self.Clock, holdDuration))
    hold:Start(self.Clock:Now() or 0)
    hold.Expired:Connect(release)
end

return StatusEffect
