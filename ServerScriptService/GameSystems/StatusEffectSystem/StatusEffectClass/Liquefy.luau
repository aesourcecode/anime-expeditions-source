local ServerScriptService = game:GetService("ServerScriptService")

local EnemyClass = require(ServerScriptService.GameSystems.EnemySystem.EnemyClass)
local StatusEffectClass = require(script.Parent)

local StatusEffect = {}
StatusEffect.__index = StatusEffect

--[[
    Liquefy

    - Deals 30% of this unit's damage over 3 seconds
    - On expiry: Enemy heals equal to the damage that the initial application dealt,
      then $Liquefy is reapplied at double the damage factor

    Inflicted by $UnohanaPassive3 when performing $UnohanaEVO_Skill3.

    - One instance per enemy. Applying it again while one is running does nothing.
    - Only the initial application heals and reapplies; the reapplied one just runs out.
    - The heal shows as a heal number. The reapplied one's first tick waits one tick interval, so
      the two don't land together; it still ends after the same duration.
    - The reapplied one doubles the initial one's damage (its `Damage` is carried over), not
      whatever the unit's damage is by then.
    - No heal if the enemy can't regenerate ($UlquiorraPassive1's RegenDisabled). It's still reapplied.
    - No heal and no reapply if the unit that applied it is gone.

    Force removal (cleanse / RemoveStatusEffectByName) and death don't heal or reapply:
    the base class only fires `Ended` from its duration thread.
]]

local REAPPLIED_KEY = "LiquefyReapplied"
local REGEN_DISABLED_ATTRIBUTE = "RegenDisabled"
local HEAL_INDICATOR_TYPE = "Reg" -- the green heal number (Information.DamageTypes)

type Class =
    typeof(setmetatable(
        {} :: {
            DealtDamage: number
        },
        StatusEffect
    ))
    & StatusEffectClass.Class

function StatusEffect.new(enemy: EnemyClass.Class, params: StatusEffectClass.Parameters): Class
    local self = setmetatable(StatusEffectClass.new(enemy, params) :: any, StatusEffect) :: Class
    setmetatable(StatusEffect, StatusEffectClass)

    self.DealtDamage = 0

    return self
end

-- A running one on the same enemy. The one that just ran out is still on the enemy while
-- `Ended` fires, but no longer active, so it never blocks its own reapplication
local function getActiveLiquefy(self: Class): Class?
    local target = self.Target
    if not target or not next(target) then
        return nil
    end

    for _, effect in target.StatusEffects do
        if effect == self or not next(effect) then
            continue
        end
        if effect.EffectName == self.EffectName and effect.IsActive then
            return effect
        end
    end
    return nil
end

function StatusEffect.CanApply(self: Class): boolean
    if getActiveLiquefy(self) then
        return false
    end

    return StatusEffectClass.CanApply(self)
end

function StatusEffect.Reapply(self: Class)
    local target = self.Target
    local unit = self.Unit
    if not target or not next(target) or not target.Alive then
        return
    end
    if not unit or not next(unit) or unit.IsDestroying then
        return
    end

    if self.DealtDamage > 0 and not target:GetAttribute(REGEN_DISABLED_ATTRIBUTE) then
        -- Shows what was actually healed: AddHealth stops at max health
        local oldHealth = target:GetHealth()
        target:AddHealth(self.DealtDamage)
        target:DisplayDamageIndicator(HEAL_INDICATOR_TYPE, target:GetHealth() - oldHealth)
    end

    unit:ApplyStatusEffect(
        target,
        self.EffectName,
        {
            Damage = self.Damage,
            Scaling = self.Scaling * 2,
            Ticks = self.Ticks,
            Duration = self.Duration,
            -- Its first tick waits one interval, so the heal number isn't hidden behind
            -- it
            DelayFirstTick = true,
            [REAPPLIED_KEY] = true,

            -- Part of the same application: never blocked by, or counted toward,
            -- cooldowns and caps
            IgnoreCooldown = true,
            IgnoreApplyCount = true,
            CountTowardCap = false
        } :: any
    )
end

function StatusEffect.Apply(self: Class)
    StatusEffectClass.Apply(self)

    self.Maid:Add(self.Ticked:Connect(function(receivedDamage: number)
        self.DealtDamage += receivedDamage or 0
    end))

    if (self.Parameters :: any)[REAPPLIED_KEY] then
        return
    end

    -- `Ended` fires only when the duration runs out (with the target's alive state)
    self.Maid:Add(self.Ended:Connect(function(alive: boolean?)
        if not alive then
            return
        end
        self:Reapply()
    end))
end

return StatusEffect
