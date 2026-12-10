local ServerScriptService = game:GetService("ServerScriptService")

local EnemyClass = require(ServerScriptService.GameSystems.EnemySystem.EnemyClass)

local Components = ServerScriptService.GameSystems.StatusEffectSystem.Components
local BaseEffect = require(Components.BaseEffect)
local Lifetime = require(Components.Lifetime)

--[[
$Burdened: Enemies are stopped in place until the effect expires. Overrides lockouts and
other effects.

Applied by $AlucardAbility1 to every enemy on the map (including ones that spawn
mid-domain) for as long as the Cadaver Domain lasts. Vampires and ghouls rise from beneath
the track to hold them. Holds Bosses for the full duration and ignores apply caps,
lockouts, the Immunity modifier and reversing effects (Rewind, Knockback). Never leaves a
lockout behind for other units' stuns.

The hold itself comes from the sheet (the enemy stops while it has the effect); this only
decides how long it stays on. It never ticks or deals damage.

Built from components (see Components/BaseEffect).

Icon: recycled Warlock modifier icon, recoloured blood red and black. Sheet: Stun = true,
Tags = { "Hold" } (no crowd control tags, so cleanses and Immunity leave it alone).
]]

local StatusEffect = BaseEffect.extend({})

-- Each Cadaver Domain holds on its own, so a second Alucard's domain keeps holding once
-- the first ends
StatusEffect.MaxInstances = math.huge

export type Class = BaseEffect.Class & {
    Lifetime: Lifetime.Class
}

function StatusEffect.new(enemy: EnemyClass.Class, params: BaseEffect.Parameters): Class
    local self = BaseEffect.new(StatusEffect, enemy, params) :: Class

    -- Never leaves a lockout behind and never counts toward an apply cap
    self.Cooldown = nil
    self.CountTowardCap = false

    self.Lifetime = self:Use(Lifetime.new(self.Clock, params.Duration or self.EffectInfo.Duration or 1))
    self.Lifetime.Expired:Connect(function()
        self:End()
    end)

    return self
end

function StatusEffect.GetDuration(self: Class): number
    return self.Lifetime.Duration
end

-- Overrides lockouts, apply caps (including the Boss crowd control cap) and immunity
-- modifiers
function StatusEffect.CanApply(self: Class): boolean
    local target = self.Target
    return target ~= nil and next(target) ~= nil and target.Alive == true
end

return StatusEffect
