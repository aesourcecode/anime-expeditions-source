local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Signal = require("@packages/Signal")
local TableUtils = require(ReplicatedStorage.Shared.Utils.Table)

local PassiveUtils = require(ServerScriptService.GameSystems.UnitSystem.PassiveUtils)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

-- Shared by Starrk's passives, equipment passive and ability (not a passive itself)
local StarrkKit = {}

StarrkKit.Skills = {
    Rhythm = "Skill1", -- forced by $StarrkPassive1 on attacks 1-4 of each cycle
    ZeroMachineGun = "Skill3" -- $StarrkAbility1 fires a modified version of it
}

StarrkKit.CycleLength = 5

StarrkKit.StackIds = {
    RhythmSPA = "StarrkPassive1_SPA" -- $StarrkPassive1's slowdown buff
}

-- See Unit.SetStatFloor, set by $StarrkPassive1
StarrkKit.StatFloorKey = "StarrkPassive1_Floor"

-- Unit modifier keys (see UnitModifiers), added by $StarrkPassive2
StarrkKit.Modifiers = {
    FinisherAOE = "StarrkFinisherAOE", -- Sum
    FinisherDamage = "StarrkFinisherDamage", -- Sum
    FinisherInfiniteRange = "StarrkFinisherInfiniteRange" -- Latest: set while infinite
}

-- // Finisher: the 5th attack of each cycle, and $StarrkAbility1 ("treated as the 5th
-- attack")
export type FinisherBonuses = {
    AOE: number,
    Damage: number,
    InfiniteRange: boolean
}

-- Fired by the 5th attack of each cycle and by $StarrkAbility1 when it starts firing
function StarrkKit.GetFinisherSignal(unit: UnitClass.Class): Signal.Signal<{ TargetId: string? }>
    return unit:GetSignal("StarrkFinisher")
end

-- $StarrkPassive2's bonuses; none without it
function StarrkKit.GetFinisherBonuses(unit: UnitClass.Class): FinisherBonuses
    return {
        AOE = unit:GetModifier(StarrkKit.Modifiers.FinisherAOE, "Sum") or 0,
        Damage = unit:GetModifier(StarrkKit.Modifiers.FinisherDamage, "Sum") or 0,
        InfiniteRange = unit:GetModifier(StarrkKit.Modifiers.FinisherInfiniteRange, "Latest") ~= nil
    }
end

-- The bonuses as buffs: they add into his other Damage / HitboxSize buffs like any buff
-- would
function StarrkKit.GetFinisherBuffs(unit: UnitClass.Class): { { Stat: string, Type: string, Value: number } }
    local bonuses = StarrkKit.GetFinisherBonuses(unit)
    local buffs = {}

    if bonuses.Damage ~= 0 then
        table.insert(buffs, { Stat = "Damage", Type = "Multiply", Value = bonuses.Damage })
    end
    if bonuses.AOE ~= 0 then
        table.insert(buffs, { Stat = "HitboxSize", Type = "Multiply", Value = bonuses.AOE })
    end
    return buffs
end

-- The bonuses on one attack, as its own AttackParams.Buffs (not his), so overlapping
-- attacks and wolves never get them. Its skill and hitbox type are pinned to the current
-- upgrade's, so an upgrade while it's still firing doesn't change its remaining shots.
-- Infinite range only extends its hitbox: its target is still found within his range
function StarrkKit.ApplyFinisher(unit: UnitClass.Class, attackParams: UnitClass.AttackParams)
    local skillName = attackParams.SkillName or unit:GetCurrentSkill()
    attackParams.SkillName = skillName
    attackParams.HitboxType = attackParams.HitboxType or PassiveUtils:GetSkillHitbox(unit, skillName).HitboxType

    attackParams.Buffs = attackParams.Buffs or {}
    for _, buffData in StarrkKit.GetFinisherBuffs(unit) do
        table.insert(attackParams.Buffs, buffData)
    end

    if StarrkKit.GetFinisherBonuses(unit).InfiniteRange then
        attackParams.Range = UnitClass.INFINITE_RANGE
    end
end

-- // Finisher display Display-only copies of the finisher buffs (Buff DisplayOnly), shown
-- overhead and in his stats, and the finisher's hitbox on the AOE indicator, while a
-- finisher fires. One at a time: showing replaces the current one, and an owner only
-- hides its own (e.g. a stun hiding the 5th attack's doesn't hide $StarrkAbility1's)
export type HitboxGetter = () -> (string?, number?)
type FinisherDisplay = { Owner: string, Buffs: { UnitClass.Buff }, GetHitbox: HitboxGetter?, Expiry: thread? }

local displayByUnit: { [UnitClass.Class]: FinisherDisplay } = setmetatable({}, { __mode = "k" }) :: any
-- What the indicator shows outside a finisher, set by $StarrkPassive1 (attack 1's hitbox)
local defaultHitboxByUnit: { [UnitClass.Class]: HitboxGetter } = setmetatable({}, { __mode = "k" }) :: any

-- Getters, so a re-run picks up upgrades and other units' AOE buffs
function StarrkKit.UpdateHitboxIndicator(unit: UnitClass.Class)
    if not next(unit) or unit.IsDestroying then
        return
    end

    local display = displayByUnit[unit]
    local getHitbox = display and display.GetHitbox or defaultHitboxByUnit[unit]
    if getHitbox then
        unit:SetHitboxIndicatorOverride(getHitbox())
    else
        unit:SetHitboxIndicatorOverride(nil)
    end
end

function StarrkKit.SetDefaultHitbox(unit: UnitClass.Class, getHitbox: HitboxGetter?)
    defaultHitboxByUnit[unit] = getHitbox
    StarrkKit.UpdateHitboxIndicator(unit)
end

local function clearDisplay(unit: UnitClass.Class, display: FinisherDisplay)
    displayByUnit[unit] = nil
    if display.Expiry then
        task.cancel(display.Expiry)
    end
    for _, buff in display.Buffs do
        if buff and next(buff) then
            buff:Destroy()
        end
    end
end

function StarrkKit.HideFinisher(unit: UnitClass.Class, owner: string?)
    local display = displayByUnit[unit]
    if not display then
        return
    end
    if owner and display.Owner ~= owner then
        return
    end

    clearDisplay(unit, display)
    StarrkKit.UpdateHitboxIndicator(unit)
end

function StarrkKit.ShowFinisher(unit: UnitClass.Class, owner: string, duration: number, getHitbox: HitboxGetter?)
    local current = displayByUnit[unit]
    if current then
        clearDisplay(unit, current)
    end

    local buffs = {}
    for _, buffData in StarrkKit.GetFinisherBuffs(unit) do
        local buff = unit:ApplyBuff(
            unit,
            TableUtils.Merge(buffData, {
                Duration = duration,
                DisplayOnly = true,
                SourceText = "$StarrkPassive2"
            })
        )
        if buff then
            table.insert(buffs, buff)
        end
    end

    local display: FinisherDisplay = { Owner = owner, Buffs = buffs, GetHitbox = getHitbox }
    displayByUnit[unit] = display

    -- The buffs expire on their own; the indicator goes back with them
    display.Expiry = unit.TimeManager:Delay(duration, function()
        display.Expiry = nil
        if displayByUnit[unit] ~= display then
            return
        end
        StarrkKit.HideFinisher(unit)
    end)
    StarrkKit.UpdateHitboxIndicator(unit)
end

return StarrkKit
