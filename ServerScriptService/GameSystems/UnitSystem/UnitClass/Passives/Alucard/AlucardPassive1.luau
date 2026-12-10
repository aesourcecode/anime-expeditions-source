local HttpService = game:GetService("HttpService")
local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")

local AlucardKit = require(script.Parent.AlucardKit)
local PassiveUtils = require(ServerScriptService.GameSystems.UnitSystem.PassiveUtils)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

--[[
Piety & Obliteration: This unit has two attack modes to switch between. Select a mode at
the top of this unit's Upgrade UI.

Custom Arms "Piety" (Left):
- -{1}% SPA
- +{2}% Damage
- On attack: Inflicts $Bleed for {3}% damage over {4} seconds to any enemy type except
  Boss

Anti-Freak "Obliteration" (Right):
- +{5}% SPA
- +{6}% Damage
- +{7}% Range
- On attack: Inflicts $Bleed for {8}% damage over {9} seconds to any enemy type except
  Basic and deal {10}% more damage

Obliteration's extra damage applies to every hit, not only enemies it can $Bleed, and adds
to the attack's damage multiplier instead of multiplying it ($AlucardAbility1's Restraint
lvl 0: 300% + 100% = 400%). Minibosses aren't Bosses, so Piety still bleeds them.
Switching modes has a {GunSwitchCooldown}s cooldown (see AlucardKit).

Each attack keeps the mode it started in for its extra damage and $Bleed, and switching
restarts the attack timer so the new mode's SPA always applies in full: switching
mid-attack can't give Piety's SPA Obliteration's damage. Both modes' $Bleed tick once per
second (Piety 6 ticks over 6s, Obliteration 12 over 12s).
]]

local GUN_MODES = AlucardKit.GunModes
local BLEED_TICKS_PER_SECOND = 1

local function getBleedTicks(duration: number): number
    return math.max(math.round(duration * BLEED_TICKS_PER_SECOND), 1)
end

return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    local parameters = parameters or {}
    local automaticSpa = parameters[1] and parameters[1] / 100 or 0.5
    local automaticDamage = parameters[2] and parameters[2] / 100 or 0.25
    local automaticBleedDamage = parameters[3] and parameters[3] / 100 or 0.25
    local automaticBleedDuration = parameters[4] or 6
    local explosiveSpa = parameters[5] and parameters[5] / 100 or 0.5
    local explosiveDamage = parameters[6] and parameters[6] / 100 or 1
    local explosiveRange = parameters[7] and parameters[7] / 100 or 0.15
    local explosiveBleedDamage = parameters[8] and parameters[8] / 100 or 0.5
    local explosiveBleedDuration = parameters[9] or 12
    local explosiveBonusDamage = parameters[10] and parameters[10] / 100 or 1
    local sourceText = "$" .. script.Name

    local gunMode = unit:AddMode(AlucardKit.GunMode, {
        Options = AlucardKit.GunModeOptions,
        Default = AlucardKit.DefaultGunMode,
        Cooldown = AlucardKit.GunSwitchCooldown,
        Theme = AlucardKit.GunModeTheme
    })
    maid:Add(gunMode)

    local function isExplosive(): boolean
        return gunMode:Get() == GUN_MODES.Explosive
    end

    -- // Mode stats
    local damageBuff = PassiveUtils:SelfBuffSlot(unit, maid, {
        Stat = "Damage",
        Type = "Multiply",
        SourceText = sourceText,
        StackId = AlucardKit.StackIds.GunModeDamage
    })
    local spaBuff = PassiveUtils:SelfBuffSlot(unit, maid, {
        Stat = "SPA",
        Type = "Multiply",
        SourceText = sourceText,
        StackId = AlucardKit.StackIds.GunModeSPA
    })
    local rangeBuff = PassiveUtils:SelfBuffSlot(unit, maid, {
        Stat = "Range",
        Type = "Multiply",
        SourceText = sourceText,
        StackId = AlucardKit.StackIds.GunModeRange
    })

    -- Includes $AlucardPassive2's damage factor bonus, which every Bleed this unit
    -- applies gets
    local hideBleed: (() -> ())? = nil
    local function showBleed()
        local explosive = isExplosive()
        local factorBonus = unit:GetModifier(AlucardKit.Modifiers.BleedFactorBonus, "Sum") or 0

        local duration = if explosive then explosiveBleedDuration else automaticBleedDuration

        if hideBleed then
            hideBleed()
        end
        hideBleed = unit:ShowStatusEffect(AlucardKit.Bleed, {
            Scaling = (if explosive then explosiveBleedDamage else automaticBleedDamage) + factorBonus,
            Duration = duration,
            Ticks = getBleedTicks(duration)
        })
    end

    local function applyMode()
        local explosive = isExplosive()
        damageBuff:Set(if explosive then explosiveDamage else automaticDamage)
        -- Negative SPA attacks faster
        spaBuff:Set(if explosive then explosiveSpa else -automaticSpa)
        rangeBuff:Set(if explosive then explosiveRange else 0)
        showBleed()
    end
    applyMode()
    maid:Add(gunMode.Changed:Connect(function()
        applyMode()
        -- The new mode's SPA runs in full from the switch
        unit:SetAttackTime(unit.TimeManager.Time)
    end))
    maid:Add(AlucardKit.SetShownBleedRefresher(unit, showBleed))
    maid:Add(function()
        if hideBleed then
            hideBleed()
        end
    end)

    -- // Mode per attack Locked when the attack starts. His attacks never overlap, so
    -- only the latest is kept; hits from any other attack use the current mode
    local lockedAttackId: string? = nil
    local lockedExplosive = false
    maid:Add(unit.AttackStarted:Connect(function(_skillName, _attackType, attackInfo)
        lockedAttackId = attackInfo.AttackId
        lockedExplosive = isExplosive()
    end))

    local function isExplosiveAttack(attackId: string?): boolean
        if attackId ~= nil and attackId == lockedAttackId then
            return lockedExplosive
        end
        return isExplosive()
    end

    -- // Explosive's extra damage
    maid:Add(unit:BeforeDamageDealt(function(damageInfo)
        if not AlucardKit.IsOwnAttack(damageInfo) then
            return
        end

        -- Bleed only comes from this passive, never the sheet's status effects
        local statusEffects = table.clone(damageInfo.StatusEffects or unit:GetStatusEffects() or {})
        statusEffects[AlucardKit.Bleed] = nil
        damageInfo.StatusEffects = statusEffects

        if isExplosiveAttack(damageInfo.AttackId) then
            damageInfo.Damage += AlucardKit.GetBonusDamage(unit, damageInfo, explosiveBonusDamage)
        end
    end))

    -- // Bleed After the hit, so $AlucardPassive2 consumes the previous Bleed before this
    -- attack's lands. Once per enemy per attack
    local bleedAttackId: string? = nil
    local bledEnemies = setmetatable({}, { __mode = "k" })

    maid:Add(unit:AfterDamageDealt(function(damageInfo)
        if not AlucardKit.IsOwnAttack(damageInfo) then
            return
        end

        local enemy = damageInfo.Enemy
        if not PassiveUtils:IsValidEnemy(enemy) or not enemy.Alive then
            return
        end

        if damageInfo.AttackId ~= bleedAttackId then
            bleedAttackId = damageInfo.AttackId
            table.clear(bledEnemies)
        end
        if bledEnemies[enemy] then
            return
        end
        bledEnemies[enemy] = true

        local explosive = isExplosiveAttack(damageInfo.AttackId)
        if explosive and enemy:GetTypeKey() == "Basic" then
            return
        end
        if not explosive and enemy:IsBoss() then
            return
        end

        local duration = if explosive then explosiveBleedDuration else automaticBleedDuration

        -- Each Bleed is its own stack: it's consumed on the next attack, long before a
        -- shared lockout would end
        unit:ApplyStatusEffect(enemy, AlucardKit.Bleed, {
            Scaling = if explosive then explosiveBleedDamage else automaticBleedDamage,
            Duration = duration,
            Ticks = getBleedTicks(duration),
            IgnoreCooldown = true,
            CooldownId = AlucardKit.Bleed .. HttpService:GenerateGUID(false)
        })
    end))
end
