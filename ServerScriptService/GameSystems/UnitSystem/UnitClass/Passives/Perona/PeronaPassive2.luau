local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")

local PassiveUtils = require(ServerScriptService.GameSystems.UnitSystem.PassiveUtils)
local PeronaKit = require(script.Parent.PeronaKit)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

--[[
Ghost Masquerade: Final Act: Every {1}s:
- Spawn a $PeronaSpecialGhost at the end of this unit's range

When this $PeronaSpecialGhost hits an enemy:
- Instantly explodes in a {2} radius for {3}% of this unit's damage

For every enemy that died in this unit's range while afflicted with $Gloom:
- Increase this explosion's damage dealt by +{4}% and its radius by +{5}% (Cap: {6}% and
  {7}%)
- Counter resets every cycle and only counts enemies within each cycle

The caps are on the totals: at most {6}% of this unit's damage and {7}% of the base
radius. The Special Ghost walks the path from the end of her range; its bonus is the
deaths counted before it spawned. Any $Gloom counts, and "this unit's range" includes her
Small Ghosts' ($PeronaAbility1)

The explosion plays Skill3's burst where the ghost touched, grown by the same radius bonus
(PeronaKit.Skills.SpecialGhostExplosion). The ghost has no death effect of its own: the
burst replaces it
]]

return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    local parameters = parameters or {}
    local interval = parameters[1] or 30
    local radius = parameters[2] or 12
    local explosionDamage = parameters[3] and parameters[3] / 100 or 1
    local damagePerDeath = parameters[4] and parameters[4] / 100 or 0.05
    local radiusPerDeath = parameters[5] and parameters[5] / 100 or 0.1
    local damageCap = parameters[6] and parameters[6] / 100 or 2
    local radiusCap = parameters[7] and parameters[7] / 100 or 1.5

    local gameClass = unit.GameClass
    if not gameClass then
        return
    end

    -- // Counter: enemies that died in range with Gloom since the last Special Ghost
    local gloomDeaths = 0

    local function trackEnemy(enemy: UnitClass.Enemy)
        if not PassiveUtils:IsValidEnemy(enemy) or maid[enemy] then
            return
        end

        -- Died runs while its effects and position are still readable (it's no longer
        -- Alive, so the range check goes by position)
        maid[enemy] = enemy.Died:Once(function()
            if not enemy:HasStatusEffect(PeronaKit.Gloom) then
                return
            end

            local cframe = enemy:GetCFrame()
            if cframe and PeronaKit.IsPositionInRange(unit, cframe) then
                gloomDeaths += 1
            end
        end)
        enemy.Destroyed:Once(function()
            maid[enemy] = nil
        end)
    end

    for _, enemy in gameClass.Enemies do
        trackEnemy(enemy)
    end
    maid:Add(gameClass.EnemyAdded:Connect(trackEnemy))

    -- // Special Ghost The ones out now, taken back if the passive is removed (they're in
    -- her Maid too, for selling her)
    local specialGhosts = {}
    maid:Add(function()
        for ghost in table.clone(specialGhosts) do
            if ghost.Alive then
                ghost:Destroy()
            end
        end
    end)

    local function spawnSpecialGhost(damageMultiplier: number, radiusMultiplier: number)
        local explosionRadius = radius * radiusMultiplier

        -- Her range includes her Small Ghosts', so it ends at whichever end of range is
        -- nearest the base
        local spawnParams = PassiveUtils:GetEndOfRangeSpawn(unit)
        for _, smallGhost in PeronaKit.GetSmallGhosts(unit) do
            if not PassiveUtils:IsValidUnit(smallGhost) then
                continue
            end

            local ghostSpawnParams = PassiveUtils:GetEndOfRangeSpawn(smallGhost)
            if
                ghostSpawnParams
                and (not spawnParams or ghostSpawnParams.RemainingDistance < spawnParams.RemainingDistance)
            then
                spawnParams = ghostSpawnParams
            end
        end
        if not spawnParams then
            return
        end

        local ghost = PassiveUtils:SpawnSummon(unit, {
            Name = "SpecialGhost",
            ModelName = PeronaKit.SpecialGhostModel,
            -- It leaves as the explosion: gone on every client the moment it's removed,
            -- with no corpse
            DeadEffect = "Instant",

            Damage = 0,
            Health = 100,
            IgnoreHitDamage = true,

            PathIndex = spawnParams.PathIndex,
            WaypointIndex = spawnParams.WaypointIndex,
            PathProgress = spawnParams.PathProgress
        })
        if not ghost then
            return
        end

        specialGhosts[ghost] = true
        ghost.Destroyed:Once(function()
            specialGhosts[ghost] = nil
        end)

        ghost.Touched:Once(function()
            local origin = ghost:GetCFrame()
            if origin and PassiveUtils:IsValidUnit(unit) then
                unit:CastVFX({
                    SkillName = PeronaKit.Skills.SpecialGhostExplosion,
                    TargetCFrame = origin,
                    HitboxScale = radiusMultiplier,
                    PlaySeparate = true
                })
                PassiveUtils:DamageEnemiesFromPosition(unit, explosionRadius, origin, {
                    Damage = unit:GetDamage() * damageMultiplier,
                    SkillName = script.Name
                })
            end

            if ghost.Alive then
                ghost:Destroy()
            end
        end)
    end

    local timer = unit:GetTimer(script.Name, {
        Interval = interval,
        FillGradient = "Purple",
        Passive = parameters.Passive
    })
    maid:Add(timer)

    maid:Add(timer.Ticked:Connect(function()
        local deaths = gloomDeaths
        gloomDeaths = 0

        local damageMultiplier = math.min(explosionDamage + damagePerDeath * deaths, damageCap)
        local radiusMultiplier = math.min(1 + radiusPerDeath * deaths, radiusCap)
        spawnSpecialGhost(damageMultiplier, radiusMultiplier)
    end))
end
