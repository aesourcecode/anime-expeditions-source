local ServerScriptService = game:GetService("ServerScriptService")

local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

-- Shared by Alucard's passives, equipment passives and ability (not a passive itself)
local AlucardKit = {}

-- $AlucardAbility1 performs Restraint lvl 0 with its own VFX. Mist is the relocation
-- effect from $AlucardPassive3
AlucardKit.Skills = {
    Basic = "Skill1",
    RestraintLevelZero = "AlucardAbility1",
    Mist = "AlucardMist"
}

AlucardKit.Passives = {
    PietyAndObliteration = "AlucardPassive1",
    HumanitysTrumpCard = "AlucardPassive2",
    TheUltimateUndead = "AlucardPassive3"
}

AlucardKit.Abilities = {
    TotalReleaseLevelZero = "AlucardAbility1"
}

-- Picked from the buttons at the top of this unit's Upgrade UI (UnitModes), read by
-- $AlucardPassive1. Placements start in Automatic
AlucardKit.GunMode = "GunMode"
AlucardKit.GunModes = {
    Automatic = "Automatic", -- Custom Arms "Piety" (left)
    Explosive = "Explosive" -- Anti-Freak "Obliteration" (right)
}
AlucardKit.DefaultGunMode = AlucardKit.GunModes.Automatic
AlucardKit.GunSwitchCooldown = 1
-- Draws the guns crossed above the unit view (GameUnitView.GameModes.Themes.AlucardGuns)
AlucardKit.GunModeTheme = "AlucardGuns"

-- Order is left to right
AlucardKit.GunModeOptions = {
    {
        Name = AlucardKit.GunModes.Automatic,
        DisplayName = 'Custom Arms "Piety"',
        Description = 'Switch to Custom Arms "Piety" mode.',
        Image = "rbxassetid://94832528864592",
        Gradient = "Gold"
    },
    {
        Name = AlucardKit.GunModes.Explosive,
        DisplayName = 'Anti-Freak "Obliteration"',
        Description = 'Switch to Anti-Freak "Obliteration" mode.',
        Image = "rbxassetid://136520863780085",
        Gradient = "KitsuneRed"
    }
}

-- Existing status effect: applied by $AlucardPassive1, taken over, enhanced and consumed
-- by $AlucardPassive2. Transfer, AddDamageFactor, Protect and CompleteInstantly are on
-- the effect (see StatusEffectClass/Bleed)
AlucardKit.Bleed = "Bleed"

-- Bleed Parameters key: the unit ID that applied a Bleed before $AlucardPassive2 took it
-- over, so consuming it can also buff that unit
AlucardKit.OriginalSourceKey = "AlucardOriginalSource"

-- Bleed Parameters key: set once $AlucardPassive2 has enhanced a Bleed (as it's applied,
-- or when taken over). Carried over by Transfer, so a Bleed is only ever enhanced once,
-- whichever Alucard owns it
AlucardKit.EnhancedKey = "AlucardEnhanced"

-- Applied to every enemy on the map by $AlucardAbility1 for as long as the Cadaver Domain
-- lasts
AlucardKit.Burdened = "Burdened"

-- Path summons from $AlucardPassive3, spawned at the end of this unit's range. Also their
-- model names
AlucardKit.Summons = {
    Vampire = "AlucardVampire", -- on kill
    Ghoul = "AlucardGhoul" -- on takedown
}

-- In-game names for the summons above, shown on their health bars
AlucardKit.SummonDisplayNames = {
    [AlucardKit.Summons.Vampire] = "Vampire",
    [AlucardKit.Summons.Ghoul] = "Ghoul"
}

-- Shared by the base and equipment versions, so the two never stack
AlucardKit.StackIds = {
    GunModeDamage = "AlucardPassive1_Damage",
    GunModeSPA = "AlucardPassive1_SPA",
    GunModeRange = "AlucardPassive1_Range",
    ConsumeDamage = "AlucardPassive2_ConsumeDamage" -- also shared between Alucards
}

-- Unit modifier keys (see UnitModifiers)
AlucardKit.Modifiers = {
    BleedFactorBonus = "AlucardBleedFactorBonus" -- Sum: added by $AlucardPassive2, shown on $AlucardPassive1's Bleed
}

-- // Bleed shown in the unit view Shown by $AlucardPassive1, which knows the gun mode;
-- $AlucardPassive2 refreshes it when its bonus changes
local shownBleedRefreshers = setmetatable({}, { __mode = "k" })

function AlucardKit.SetShownBleedRefresher(unit: UnitClass.Class, refresh: () -> ()): () -> ()
    shownBleedRefreshers[unit] = refresh
    return function()
        if shownBleedRefreshers[unit] == refresh then
            shownBleedRefreshers[unit] = nil
        end
    end
end

function AlucardKit.RefreshShownBleed(unit: UnitClass.Class)
    local refresh = shownBleedRefreshers[unit]
    if refresh then
        refresh()
    end
end

-- // Hits A hit from one of the unit's own attacks: not a DoT tick, summon or another
-- passive's extra damage
function AlucardKit.IsOwnAttack(damageInfo): boolean
    if damageInfo.SkillName == nil or damageInfo.AttackId == nil then
        return false
    end
    return damageInfo.AttackType ~= "Extra" and damageInfo.AttackType ~= "StatusEffect" and not damageInfo.IsSummon
end

-- Alucard's % damage bonuses add to the attack's multiplier instead of multiplying it
-- (Restraint lvl 0 at 300% with +100% deals 400%): each adds that share of the unit's own
-- damage, split across the attack's ticks
function AlucardKit.GetBonusDamage(unit: UnitClass.Class, damageInfo, bonus: number): number
    local baseHit = unit:GetDamage() / math.max(damageInfo.TotalTicks or 1, 1)
    if damageInfo.IsCrit then
        baseHit = unit:GetCritDamage(baseHit)
    end
    return baseHit * bonus
end

return AlucardKit
