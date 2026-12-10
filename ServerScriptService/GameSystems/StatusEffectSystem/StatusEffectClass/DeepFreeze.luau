local ServerScriptService = game:GetService("ServerScriptService")

local EnemyClass = require(ServerScriptService.GameSystems.EnemySystem.EnemyClass)

local Components = ServerScriptService.GameSystems.StatusEffectSystem.Components
local BaseEffect = require(Components.BaseEffect)
local Lifetime = require(Components.Lifetime)
local Bookkeeping = require(Components.Rules.Bookkeeping)

--[[
$DeepFreeze: Immobilizes enemies for {Duration}s. $OnePieceCategory units deal
+{OnePieceDamage}% damage to enemies afflicted with $DeepFreeze

Applied by $BrookPassive2 (Hero's Melody, on attack) and $BrookPassive3 (Ice Hell area).
The damage bonus is $BrookPassive2's {5} either way (BrookKit.InflictDeepFreeze).

Only one per enemy (BaseEffect.MaxInstances). Brook freezing a frozen enemy does nothing;
only $BrookPassive3 lengthens it (Extend, up to its cap). That isn't a new application, so
it doesn't count toward apply caps. Extensions counts the Extends, so the cap holds across
every Brook.

Its lockout runs on the enemy's time, from the end of the freeze. Whenever the freeze is
lengthened or resumes after a pause (e.g. a time stop, which pauses the freeze but not the
lockout), the lockout moves to run from the new end, so it never runs out before the
freeze does.

The immobilize is the effect itself (the sheet's Stun), so it's crowd control like any
stun: the Immunity modifier and Boss apply caps stop the whole effect, damage bonus
included.

Built from components (see Components/BaseEffect).

Sheet: Stun = true, the same crowd control tags as Stun.
]]

local ONE_PIECE_TAG = "OnePieceCategory"

local StatusEffect = BaseEffect.extend({})

export type Parameters = BaseEffect.Parameters & {
    OnePieceDamage: number?
}

export type Class = BaseEffect.Class & {
    Lifetime: Lifetime.Class,
    OnePieceDamage: number,
    Extensions: number,

    Extend: (self: Class, seconds: number) -> (),
    Resume: (self: Class) -> ()
}

function StatusEffect.new(enemy: EnemyClass.Class, params: Parameters): Class
    local self = BaseEffect.new(StatusEffect, enemy, params) :: Class

    self.OnePieceDamage = params.OnePieceDamage or 0.2
    self.Extensions = 0

    self.Lifetime = self:Use(Lifetime.new(self.Clock, params.Duration or self.EffectInfo.Duration or 2))
    self.Lifetime.Expired:Connect(function()
        self:End()
    end)

    return self
end

function StatusEffect.GetDuration(self: Class): number
    return self.Lifetime.Duration
end

local function moveLockout(self: Class)
    if not self.Cooldown or not self.Target.Alive then
        return
    end
    Bookkeeping.ApplyCooldown(self, self.Lifetime:GetRemaining())
end

function StatusEffect.Extend(self: Class, seconds: number)
    self.Lifetime:Extend(seconds)
    self.Extensions += 1
    moveLockout(self)
end

function StatusEffect.Resume(self: Class)
    BaseEffect.Resume(self)
    if self:IsPaused() then
        return
    end
    moveLockout(self)
end

function StatusEffect.Apply(self: Class)
    BaseEffect.Apply(self)
    if not next(self) then
        return
    end

    -- Captured so the hook never reads a cleared self
    local damageMultiplier = 1 + self.OnePieceDamage
    self.Maid:Add(self.Target:BeforeDamageTaken(function(damageInfo)
        local sourceUnit = damageInfo.Unit
        if not sourceUnit or not next(sourceUnit) then
            return
        end

        local tags = sourceUnit:GetTags()
        if not tags or not tags[ONE_PIECE_TAG] then
            return
        end

        damageInfo.Damage *= damageMultiplier
    end))
end

return StatusEffect
