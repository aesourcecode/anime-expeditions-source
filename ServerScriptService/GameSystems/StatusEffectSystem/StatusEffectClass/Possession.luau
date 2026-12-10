local ServerScriptService = game:GetService("ServerScriptService")

local EnemyClass = require(ServerScriptService.GameSystems.EnemySystem.EnemyClass)

local Components = ServerScriptService.GameSystems.StatusEffectSystem.Components
local BaseEffect = require(Components.BaseEffect)

--[[
$Possession: Upon death, revive as friendly summon for {X}% of this unit's damage

Inflicted by $PeronaPassive1 (and $PeronaEquipmentPassive1) when Perona or her Small
Ghosts attack an enemy afflicted with $Gloom. It has no duration: it lasts until the enemy
dies, when BaseEffect ends it, or until its Perona is sold, when $PeronaPassive1 removes
it.

The revive is $PeronaPassive1's, which watches the enemies it possessed (this effect's
Unit is the Perona whose summon it becomes). The summon replaces anything else the death
would spawn: a possessed enemy doesn't rise ($Zombie), respawn ($Sword), split ($Splitter)
or get raised by a $Zombify enemy (Enemy.CanSpawnOnDeath). Its other death effects
($Explosive, $WetGrenadier) still happen.

Only one per enemy (BaseEffect.MaxInstances).

Built from components (see Components/BaseEffect); it needs none.

Sheet: needs a StatusEffects row (icon); no Stun, no crowd control tags (cleanses would
strip it).
]]

local StatusEffect = BaseEffect.extend({})

-- Read by Enemy.CanSpawnOnDeath
StatusEffect.BlocksDeathSpawns = true

export type Parameters = BaseEffect.Parameters

export type Class = BaseEffect.Class

function StatusEffect.new(enemy: EnemyClass.Class, params: Parameters): Class
    return BaseEffect.new(StatusEffect, enemy, params) :: Class
end

return StatusEffect
