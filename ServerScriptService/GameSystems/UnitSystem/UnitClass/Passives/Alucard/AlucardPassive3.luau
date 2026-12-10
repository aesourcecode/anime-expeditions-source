local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")

local AlucardKit = require(script.Parent.AlucardKit)
local PassiveUtils = require(ServerScriptService.GameSystems.UnitSystem.PassiveUtils)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

--[[
The Ultimate Undead: This unit can regenerate from any Status Effect and Debuff,
decreasing their duration by {1}%. This unit has built-in access to Unit Moving. On usage:
- Transform into mist, instantly relocating to the selected position
- Disable Unit Moving for {2} seconds

For Path Summons created by this unit, spawn at the end of its range. When this unit gets
a kill:
- Summon a Vampire for {3}% of this unit's damage (Cap: {4}) If this unit gets a takedown
  instead:
- Summon a Ghoul for {5}% of this unit's damage (Cap: {6})

Uncleansable stuns (e.g. Rock Lee's exhaustion) aren't reduced. Unit Moving is blocked in
Tournament and Tower of God. Vampires and Ghouls have Health equal to their Damage and
standard summon speed; nothing spawns while that summon type is at its cap.
]]

local SUMMON_SPAWN_DELAY = 0.25

return function(unit: UnitClass.Class, parameters, maid: Maid.Class, sourceName: string?)
    local parameters = parameters or {}
    local debuffDurationReduction = parameters[1] and parameters[1] / 100 or 0.99
    local moveCooldown = parameters[2] or 7
    local vampireDamage = parameters[3] and parameters[3] / 100 or 0.35
    local vampireCap = parameters[4] or 2
    local ghoulDamage = parameters[5] and parameters[5] / 100 or 0.1
    local ghoulCap = parameters[6] or 6
    local passiveName = sourceName or script.Name
    local durationMultiplier = 1 - debuffDurationReduction

    -- // Regeneration Debuffs from enemies (and other sources) run for a fraction of
    -- their duration. At 100% he's fully immune instead: debuffs are refused and stuns
    -- never land, so his attack isn't cut. Uncleansable stuns skip these hooks entirely
    local isImmune = durationMultiplier <= 0

    maid:Add(unit:BeforeBuffReceived(function(data)
        if data.Canceled or not data.IsDebuff then
            return
        end

        if isImmune then
            data.Canceled = true
            return
        end

        local duration = data.Buff:GetDuration()
        if duration and duration > 0 then
            data.Buff:SetDuration(duration * durationMultiplier)
        end
    end))

    maid:Add(unit:BeforeStunApplied(function(stunData)
        if not stunData.Duration or stunData.Duration <= 0 then
            return
        end
        -- A 0 duration stops the stun before it cancels the attack
        stunData.Duration = if isImmune then 0 else stunData.Duration * durationMultiplier
    end))

    -- // Mist: built-in Unit Moving
    local mistMaid = Maid.new()
    maid:Add(mistMaid)

    local function showMistCooldown()
        mistMaid:DoCleaning()

        local cooldownTimer = unit:GetTimer(passiveName, {
            Interval = moveCooldown,
            FillGradient = "KitsuneRed",
            Passive = parameters.Passive or passiveName
        })
        mistMaid:Add(cooldownTimer)
        mistMaid:Add(cooldownTimer.Ticked:Once(function()
            mistMaid:DoCleaning()
        end))
    end

    maid:Add(unit:GrantRelocate({
        Cooldown = moveCooldown,
        Instant = true,
        OnRelocate = function(fromCFrame: CFrame, toCFrame: CFrame)
            if not next(unit) or unit.IsDestroying then
                return
            end

            unit:CastVFX({
                SkillName = AlucardKit.Skills.Mist,
                UnitAttackCFrame = fromCFrame,
                TargetCFrame = toCFrame,
                AlwaysPlay = true,
                PlaySeparate = true
            })
            showMistCooldown()
        end
    }))

    -- // Vampires and Ghouls
    unit.SummonSpawnRule = "EndOfRange"
    maid:Add(function()
        if next(unit) and not unit.IsDestroying then
            unit.SummonSpawnRule = nil
        end
    end)

    -- Kills from one attack land together and would spawn on the same spot, so each
    -- summon type spawns at most once per SUMMON_SPAWN_DELAY. The cap is checked as each
    -- one spawns
    local nextSpawnTimes: { [string]: number } = {}

    local function summon(summonName: string, damageMultiplier: number, cap: number)
        local now = unit.TimeManager.Time
        local spawnTime = math.max(now, nextSpawnTimes[summonName] or 0)
        nextSpawnTimes[summonName] = spawnTime + SUMMON_SPAWN_DELAY

        local function spawn()
            if not next(unit) or unit.IsDestroying then
                return
            end
            local damage = unit:GetStat("Damage") * damageMultiplier
            PassiveUtils:SpawnPooledSummon(unit, summonName, cap, {
                Name = AlucardKit.SummonDisplayNames[summonName],
                ModelName = summonName,
                Damage = damage,
                Health = damage
            })
        end

        if spawnTime <= now then
            spawn()
        else
            maid:Add(unit.TimeManager:Delay(spawnTime - now, spawn))
        end
    end

    maid:Add(unit.Killed:Connect(function()
        summon(AlucardKit.Summons.Vampire, vampireDamage, vampireCap)
    end))

    maid:Add(unit.Takedown:Connect(function(_, enemy)
        -- A kill already summoned a Vampire
        if enemy and enemy.Killer == unit then
            return
        end
        summon(AlucardKit.Summons.Ghoul, ghoulDamage, ghoulCap)
    end))
end
