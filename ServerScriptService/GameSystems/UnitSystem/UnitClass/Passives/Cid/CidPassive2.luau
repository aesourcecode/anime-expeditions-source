local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")

local CidKit = require(script.Parent.CidKit)
local CooldownClass = require(ServerScriptService.GameSystems.CooldownSystem.CooldownClass)
local PassiveUtils = require(ServerScriptService.GameSystems.UnitSystem.PassiveUtils)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

--[[
Phantom Nuclear: When a Boss enters range:
- That Boss receives +{1}% Damage Dealt for {2}s After {2}s have passed:
- That Boss is dealt an instance of damage for {3}% of this unit's Damage
- All enemies in range are dealt an instance of damage for {4}% of this unit's Damage
  Per-Player Cooldown: {5}s

A Boss that enters range during the cooldown is marked once it ends, if it's still in
range. Both damage instances bypass Shield, going straight to health.
]]

return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    local parameters = parameters or {}
    local bossDamageTaken = parameters[1] and parameters[1] / 100 or 0.2
    local markDuration = parameters[2] or 10
    local bossHitDamage = parameters[3] and parameters[3] / 100 or 2
    local areaHitDamage = parameters[4] and parameters[4] / 100 or 1
    local cooldown = parameters[5] or 10

    local zone = PassiveUtils:CreateZone(unit, {
        Name = script.Name,
        Hidden = true
    })
    maid:Add(zone)

    -- Bosses marked during their current time in range. Leaving range lets them be marked
    -- again
    local markedBosses = setmetatable({}, { __mode = "k" })

    -- // Cooldown display: every placement of the player shows the shared cooldown
    local cooldownTimer = unit:GetTimer(script.Name, {
        Interval = cooldown,
        FillGradient = "Purple",
        Passive = parameters.Passive,
        TooltipDescription = "Shared by all of your Atom placements",
        Hidden = true
    })
    cooldownTimer:Pause()
    maid:Add(cooldownTimer)

    local cooldownMaid = Maid.new()
    maid:Add(cooldownMaid)

    local function hideCooldown()
        cooldownMaid:DoCleaning()
        cooldownTimer:Pause()
        cooldownTimer:Hide()
    end

    local function showCooldown(activeCooldown: CooldownClass.Class)
        cooldownMaid:DoCleaning()

        -- Elapsed time, so a placement made mid-cooldown shows what's left
        local elapsed = activeCooldown.TimeManager.Time - activeCooldown.Replica.Data.StartTime
        cooldownTimer:Resume()
        cooldownTimer:SetInterval(activeCooldown:GetDuration())
        cooldownTimer:SetStartTime(cooldownTimer.TimeManager.Time - elapsed)
        cooldownTimer:Show()

        cooldownMaid:Add(activeCooldown.Destroyed:Once(hideCooldown))
        cooldownMaid:Add(cooldownTimer.Ticked:Once(hideCooldown))
    end

    local function detonate(boss: UnitClass.Enemy)
        if PassiveUtils:IsEnemyAlive(boss) then
            unit:DamageEnemy(boss, {
                Damage = unit:GetDamage() * bossHitDamage,
                AttackType = "Extra",
                IgnoreShield = true
            })
        end

        for _, enemy in PassiveUtils:GetEnemiesInRange(unit, { Blacklist = { boss } }) do
            unit:DamageEnemy(enemy, {
                Damage = unit:GetDamage() * areaHitDamage,
                AttackType = "Extra",
                IgnoreShield = true
            })
        end
    end

    local function tryMark(enemy: UnitClass.Enemy)
        if not PassiveUtils:IsValidEnemy(enemy) or not enemy:IsBoss() then
            return
        end
        if markedBosses[enemy] or maid[enemy] then
            return
        end
        if CooldownClass.Get(unit, CidKit.PhantomNuclearCooldownName) then
            return
        end

        markedBosses[enemy] = true
        local newCooldown = PassiveUtils:CreateCooldown(unit, {
            Name = CidKit.PhantomNuclearCooldownName,
            Duration = cooldown,
            Type = "PerPlayer"
        })
        -- A failed Apply hands back a cleared cooldown
        if next(newCooldown) then
            CidKit.PhantomNuclearCooldownStarted:Fire(unit:GetOwner(), newCooldown)
        end

        -- No duration: removed right after the Boss hit, so that hit always gets the
        -- bonus. Selling this unit mid-mark removes it without the hits
        local markMaid = Maid.new()
        markMaid:Add(enemy:AddDebuff("Damage", bossDamageTaken))
        markMaid:Add(unit.MatchTimeManager:Delay(markDuration, function()
            detonate(enemy)
            maid[enemy] = nil
        end))
        maid[enemy] = markMaid
    end

    -- // Cooldown end: Bosses that entered range during the cooldown were skipped, so
    -- everything in range gets another try. Deferred: Destroyed fires before the cooldown
    -- stops being listed
    local passiveActive = true
    maid:Add(function()
        passiveActive = false
    end)

    local function retryMarks()
        if not passiveActive then
            return
        end
        for _, enemy in table.clone(zone.Inside) do
            tryMark(enemy)
        end
    end

    local function watchCooldown(activeCooldown: CooldownClass.Class)
        showCooldown(activeCooldown)
        maid.CooldownEnded = activeCooldown.Destroyed:Once(function()
            task.defer(retryMarks)
        end)
    end

    maid:Add(CidKit.PhantomNuclearCooldownStarted:Connect(function(owner: Player, activeCooldown: CooldownClass.Class)
        if owner ~= unit:GetOwner() then
            return
        end
        watchCooldown(activeCooldown)
    end))

    if unit.GameClass then
        local activeCooldown = CooldownClass.Get(unit, CidKit.PhantomNuclearCooldownName)
        if activeCooldown then
            watchCooldown(activeCooldown)
        end
    end

    maid:Add(zone.Entered:Connect(tryMark))
    maid:Add(zone.Exited:Connect(function(enemy)
        markedBosses[enemy] = nil
    end))
end
