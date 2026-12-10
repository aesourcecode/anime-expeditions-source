local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")

local ByakuyaKit = require(ServerScriptService.GameSystems.UnitSystem.UnitClass.Passives.Byakuya.ByakuyaKit)
local CooldownClass = require(ServerScriptService.GameSystems.CooldownSystem.CooldownClass)
local PassiveUtils = require(ServerScriptService.GameSystems.UnitSystem.PassiveUtils)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

--[[
On activation, form a domain of swords around the unit. The domain will:

- Inflict an instance of damage, dealing {1}% of this unit's damage every second on all
  enemies inside for {4} seconds
- All values and amounts in $ByakuyaPassive1 are doubled
- Increase the $Bleed from $ByakuyaPassive3 to {2}%
- Inflict $Slow for {3}% with constant uptime in the domain
]]

local Ability = {}

-- One use, gated by the sheet's Uses. Granted by $ByakuyaAbility1 (Full Release)
function Ability.Start(unit: UnitClass.Class, parameters, _abilityMaid: Maid.Class, _cooldown: CooldownClass.Class)
    local parameters = parameters or {}
    local damageScaling = parameters[1] and parameters[1] / 100 or 1
    local bleedScaling = parameters[2] and parameters[2] / 100 or 1
    local slowScaling = parameters[3] and parameters[3] / 100 or 0.1
    local duration = parameters[4] or 20
    -- The domain sits in the world, so it ticks and ends on match time
    local matchTimeManager = unit.MatchTimeManager

    -- On the unit's maid so the domain keeps running if abilities get disabled
    local domainMaid = Maid.new()
    unit.Maid.ByakuyaDomain = domainMaid

    -- Cut any in-flight attack so the cast animation plays from his spot. He resumes
    -- attacking during the domain; the VFX is Persistent so those attacks don't cut it
    unit:StopAttack()
    unit:CastVFX({ SkillName = script.Name, Persistent = true, Duration = duration })

    -- The client times the VFX on his own clock, which can run behind the domain's match
    -- time
    domainMaid:Add(function()
        if not next(unit) or unit.IsDestroying then
            return
        end
        unit:StopVFX(script.Name)
    end)

    domainMaid:Add(unit:AddModifier(ByakuyaKit.Modifiers.BrokenCodaMultiplier, 2))
    domainMaid:Add(unit:AddModifier(ByakuyaKit.Modifiers.PrideBleedScaling, bleedScaling))

    -- Resizes itself when the unit's Range changes
    local domain = PassiveUtils:CreateZone(unit, {
        Name = script.Name,
        Size = unit:GetStat("Range"),
        Color = Color3.fromRGB(255, 145, 205)
    })
    domainMaid:Add(domain)

    local appliedSlows = {}

    local function applySlow(enemy)
        if not PassiveUtils:IsValidEnemy(enemy) then
            return
        end

        local currentSlow = appliedSlows[enemy]
        if currentSlow and next(currentSlow) then
            return
        end

        local slow = unit:ApplyStatusEffect(enemy, "Slow", {
            SpeedScaling = slowScaling,
            Duration = 999_999,
            Cooldown = 0,
            IgnoreCooldown = true,
            IgnoreDuration = true,
            -- A zone aura reapplied on every re-entry: it ignores the enemy's Slow cap
            -- and doesn't use it up for other units' Slows
            IgnoreApplyCount = true,
            CountTowardCap = false
        })
        if not slow then
            return
        end

        appliedSlows[enemy] = slow
        slow.Maid:Add(function()
            if appliedSlows[enemy] == slow then
                appliedSlows[enemy] = nil
            end
        end)
    end

    domainMaid:Add(domain.Entered:Connect(applySlow))
    domainMaid:Add(domain.Exited:Connect(function(enemy)
        local slow = appliedSlows[enemy]
        if slow and next(slow) then
            slow:Destroy()
        end
        appliedSlows[enemy] = nil
    end))

    domainMaid:Add(PassiveUtils:RunInterval(unit, 0.5, function()
        for _, enemy in domain.Inside do
            applySlow(enemy)
        end
    end, matchTimeManager))

    domainMaid:Add(PassiveUtils:RunInterval(unit, 1, function()
        local damage = unit:GetDamage() * damageScaling
        for _, enemy in table.clone(domain.Inside) do
            if not PassiveUtils:IsValidEnemy(enemy) then
                continue
            end

            unit:DamageEnemy(enemy, {
                Damage = damage,
                AttackType = "Ability",
                SkillName = script.Name,
                -- An area hit; without this it takes his base hitbox type, which Full
                -- Release overrides
                HitboxType = "Full"
            })
        end
    end, matchTimeManager))

    domainMaid:Add(function()
        for _, slow in table.clone(appliedSlows) do
            if slow and next(slow) then
                slow:Destroy()
            end
        end
        table.clear(appliedSlows)
    end)

    -- Deferred so the cleanup doesn't run inside, and cancel, its own thread
    domainMaid:Add(matchTimeManager:Delay(duration, function()
        task.defer(domainMaid.Destroy, domainMaid)
    end))
end

return Ability
