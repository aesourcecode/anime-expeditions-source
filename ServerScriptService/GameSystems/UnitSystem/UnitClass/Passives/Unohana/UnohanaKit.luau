local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Information = require(ReplicatedStorage.Shared.Information)
local Maid = require("@packages/Maid")
local Types = require(ReplicatedStorage.Shared.Types)

local PassiveUtils = require(ServerScriptService.GameSystems.UnitSystem.PassiveUtils)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

-- Shared by Unohana's passives (not a passive itself)
local UnohanaKit = {}

UnohanaKit.Skills = {
    Skill3 = "Skill3" -- forced by $UnohanaPassive2 (KenpachiEVO in range) and $UnohanaPassive3 (empowered attack)
}

UnohanaKit.KenpachiName = "KenpachiEVO"

UnohanaKit.StackIds = {
    AllyDamage = "UnohanaPassive1_Ally",
    SelfDamage = "UnohanaPassive1_Self"
}

UnohanaKit.Liquefy = "Liquefy"

-- AttackParams flags: UnohanaEmpowered on her empowered attack, UnohanaEnhanced on
-- Kenpachi's enhanced one (set to its entry, so an old entry's flag is never mistaken for
-- a new one)

export type State = {
    ForceSkill3: { [string]: true }, -- sources forcing every attack to Skill3
    EmpowerDamage: number?, -- set while the next attack is empowered by $UnohanaPassive3
    Liquefy: Types.UnitStatusEffectInfo? -- set while Skill3 inflicts $Liquefy with these values ($UnohanaPassive3)
}

type Entry = {
    State: State,
    Count: number,
    Maid: Maid.Class
}

local entriesByUnit: { [UnitClass.Class]: Entry } = setmetatable({}, { __mode = "k" }) :: any

local function isDefaultAttack(attackParams: UnitClass.AttackParams): boolean
    local attackType = attackParams.AttackType
    return attackType == nil or attackType == "Default"
end

function UnohanaKit.IsKenpachiEVO(otherUnit: UnitClass.Class): boolean
    if not PassiveUtils:IsValidUnit(otherUnit) or otherUnit.IsDestroying then
        return false
    end
    if otherUnit:IsClone() then
        return false
    end
    return otherUnit:GetUnitName() == UnohanaKit.KenpachiName
end

-- Skill3 isn't on the sheet, so its hitbox always comes from its SkillInfo
-- (AssetInfo/Units/Unohana), never from a sheet attack that the sheet parser also happens
-- to name Skill3
local function getSkill3Hitbox(unit: UnitClass.Class): { HitboxType: string?, HitboxSize: number? }
    local skillInfo = Information:GetUnitSkillInfo(unit:GetUnitName(), UnohanaKit.Skills.Skill3) :: any
    return { HitboxType = skillInfo.HitboxType, HitboxSize = skillInfo.HitboxSize }
end

-- // Attack resolution The only hook that changes her attacks, so the skill, its hitbox,
-- the empowered bonus and $Liquefy are decided together and never depend on which
-- passive's hook runs first
local function resolveAttack(unit: UnitClass.Class, state: State, attackParams: UnitClass.AttackParams)
    if not isDefaultAttack(attackParams) then
        return
    end

    local skill3 = UnohanaKit.Skills.Skill3
    local empowerDamage = state.EmpowerDamage

    if empowerDamage or next(state.ForceSkill3) then
        local hitbox = getSkill3Hitbox(unit)
        attackParams.SkillName = skill3
        attackParams.HitboxType = hitbox.HitboxType
        attackParams.HitboxSize = hitbox.HitboxSize
    end

    if empowerDamage then
        attackParams.Buffs = attackParams.Buffs or {}
        table.insert(attackParams.Buffs, { Stat = "Damage", Type = "Multiply", Value = empowerDamage })
        attackParams.UnohanaEmpowered = true
    end

    -- Only the Skill3 switched to above (or by another hook), not her sheet attacks
    if attackParams.SkillName == skill3 and state.Liquefy then
        -- Attack status effects replace the unit's own, so start from those
        local statusEffects = table.clone(attackParams.StatusEffects or unit:GetStatusEffects())
        statusEffects[UnohanaKit.Liquefy] = table.clone(state.Liquefy)
        attackParams.StatusEffects = statusEffects
    end
end

-- Her next default attack is Skill3, decided the same way as in resolveAttack
local function isSkill3Next(state: State): boolean
    return state.EmpowerDamage ~= nil or next(state.ForceSkill3) ~= nil
end

-- Her stats panel and AOE indicator show Skill3 while her next attack is Skill3 (display
-- only: her SkillName stat stays, since changing it would start an attack right away)
function UnohanaKit.UpdateShownSkill(unit: UnitClass.Class)
    if not next(unit) or unit.IsDestroying then
        return
    end

    local entry = entriesByUnit[unit]
    if entry and isSkill3Next(entry.State) then
        local skill3 = UnohanaKit.Skills.Skill3
        local hitbox = getSkill3Hitbox(unit)
        unit:SetShownSkill(skill3, hitbox.HitboxType, hitbox.HitboxSize)
    else
        unit:SetShownSkill(nil)
    end
end

-- Each passive attaches with its own maid; the hook is removed (and the state reset) once
-- the last one is cleaned up, e.g. on a passive refresh
function UnohanaKit.Attach(unit: UnitClass.Class, maid: Maid.Class): State
    local entry = entriesByUnit[unit]

    if not entry then
        local state: State = {
            ForceSkill3 = {},
            EmpowerDamage = nil,
            Liquefy = nil
        }
        local entryMaid = Maid.new()
        entry = { State = state, Count = 0, Maid = entryMaid }
        entriesByUnit[unit] = entry

        entryMaid:Add(unit:BeforeAttackStarted(function(attackParams)
            resolveAttack(unit, state, attackParams)
        end))

        -- Keeps the shown skill in step when her stats change
        entryMaid:Add(unit.StatsChanged:Connect(function()
            if not isSkill3Next(state) then
                return
            end
            UnohanaKit.UpdateShownSkill(unit)
        end))
    end

    local attached = entry :: Entry
    attached.Count += 1

    maid:Add(function()
        attached.Count -= 1
        if attached.Count > 0 then
            return
        end

        if entriesByUnit[unit] == attached then
            entriesByUnit[unit] = nil
        end
        attached.Maid:Destroy()
        UnohanaKit.UpdateShownSkill(unit)
    end)

    return attached.State
end

function UnohanaKit.SetForceSkill3(unit: UnitClass.Class, source: string, isForced: boolean)
    local entry = entriesByUnit[unit]
    if not entry then
        return
    end

    local wasNext = isSkill3Next(entry.State)
    entry.State.ForceSkill3[source] = if isForced then true else nil

    if wasNext ~= isSkill3Next(entry.State) then
        UnohanaKit.UpdateShownSkill(unit)
    end
end

-- Arms (or with nil, disarms) the empowered attack of $UnohanaPassive3
function UnohanaKit.SetEmpowerDamage(unit: UnitClass.Class, damage: number?)
    local entry = entriesByUnit[unit]
    if not entry then
        return
    end

    local wasNext = isSkill3Next(entry.State)
    entry.State.EmpowerDamage = damage

    if wasNext ~= isSkill3Next(entry.State) then
        UnohanaKit.UpdateShownSkill(unit)
    end
end

-- // Skill3's stun on Kenpachi ($UnohanaPassive2) Uncleansable, so it ignores his stun
-- immunity and his own cleanses, but $UnohanaPassive1 may still remove it. Kept by source
-- and start time, so a later stun is never mistaken for it
local skill3StunByKenpachi: { [UnitClass.Class]: { Source: string, StartTime: number? } } = setmetatable({}, {
    __mode = "k"
}) :: any

function UnohanaKit.StunKenpachi(kenpachi: UnitClass.Class, unohana: UnitClass.Class, duration: number)
    kenpachi:Stun({
        Source = unohana.ID,
        Duration = duration,
        Uncleansable = true
    })

    -- Not applied when a longer uncleansable stun is already running
    local stunData = kenpachi:IsStunned()
    if stunData and stunData.Source == unohana.ID then
        skill3StunByKenpachi[kenpachi] = { Source = stunData.Source, StartTime = stunData.StartTime }
    end
end

function UnohanaKit.IsSkill3Stunned(otherUnit: UnitClass.Class): boolean
    local stunData = otherUnit:IsStunned()
    local skill3Stun = skill3StunByKenpachi[otherUnit]
    if not stunData or not skill3Stun then
        return false
    end

    return stunData.Source == skill3Stun.Source and stunData.StartTime == skill3Stun.StartTime
end

-- // Kenpachi's enhanced next attack ($UnohanaPassive2) One per Kenpachi, shared by every
-- Unohana: while one is waiting, he isn't stunned or enhanced again
local enhancedByKenpachi: { [UnitClass.Class]: Maid.Class } = setmetatable({}, { __mode = "k" }) :: any

function UnohanaKit.HasEnhancedAttack(kenpachi: UnitClass.Class): boolean
    return enhancedByKenpachi[kenpachi] ~= nil
end

-- His next default attack gets +`DamageIncrease` Damage and stuns `unohana` and every
-- enemy in his range on its first hit, so the stun lines up with the hit. An attack
-- cancelled before its first hit (no target, stunned during the wind-up) leaves it
-- waiting for the next one, and he still counts as enhanced until then. Removed if either
-- unit is removed (`ownerMaid` is Unohana's passive maid)
function UnohanaKit.EnhanceNextAttack(
    kenpachi: UnitClass.Class,
    unohana: UnitClass.Class,
    ownerMaid: Maid.Class,
    params: { DamageIncrease: number, StunDuration: number }
)
    local entryMaid = Maid.new()
    enhancedByKenpachi[kenpachi] = entryMaid

    entryMaid:Add(function()
        if enhancedByKenpachi[kenpachi] == entryMaid then
            enhancedByKenpachi[kenpachi] = nil
        end
    end)

    -- Display-only copy of the bonus (Buff DisplayOnly), shown overhead and in his stats
    -- while it waits; the real bonus is added to the enhanced attack's AttackParams.Buffs
    -- below. A Kenpachi that refuses support vetoes this copy, so nothing is shown, but
    -- he still gets the bonus
    local displayBuff = unohana:ApplyBuff(kenpachi, {
        Stat = "Damage",
        Type = "Multiply",
        Value = params.DamageIncrease,
        DisplayOnly = true,
        SourceText = "$UnohanaPassive2"
    })
    entryMaid:Add(function()
        if displayBuff and next(displayBuff) then
            displayBuff:Destroy()
        end
    end)

    -- A final multiplier on the attack itself, not a received buff, so his support veto
    -- doesn't block it
    entryMaid:Add(kenpachi:BeforeAttackStarted(function(attackParams)
        if not isDefaultAttack(attackParams) then
            return
        end

        attackParams.DamageMultiplier = (attackParams.DamageMultiplier or 1) * (1 + params.DamageIncrease)
        attackParams.UnohanaEnhanced = entryMaid
    end))

    -- The enhanced attack in progress, used up on its first hit
    local pendingAttackId: string? = nil

    entryMaid:Add(kenpachi.AttackStarted:Connect(function(_skillName, _attackType, attackInfo)
        local attackParams = attackInfo and attackInfo.AttackParams
        if not attackParams or attackParams.UnohanaEnhanced ~= entryMaid then
            return
        end

        pendingAttackId = attackInfo.AttackId
    end))

    -- Stopped before its first hit: his next attack is enhanced instead
    entryMaid:Add(kenpachi.AttackStopped:Connect(function()
        pendingAttackId = nil
    end))

    entryMaid:Add(kenpachi.AttackTicked:Connect(function(_targetId, _attackDelays, _hitboxResult, attackId)
        if not pendingAttackId or attackId ~= pendingAttackId then
            return
        end

        -- Used up: destroys this entry and drops its key from Unohana's maid
        ownerMaid[kenpachi] = nil

        for _, enemy in PassiveUtils:GetEnemiesInRange(kenpachi, {}) do
            if not PassiveUtils:IsValidEnemy(enemy) then
                continue
            end
            kenpachi:ApplyStatusEffect(enemy, "Stun", { Duration = params.StunDuration })
        end

        if not PassiveUtils:IsValidUnit(unohana) or unohana.IsDestroying then
            return
        end

        unohana:Stun({
            Source = kenpachi.ID,
            Duration = params.StunDuration
        })
    end))

    entryMaid:Add(kenpachi.Destroying:Once(function()
        ownerMaid[kenpachi] = nil
    end))

    -- Keyed, so Unohana's maid holds one entry per Kenpachi instead of one per Skill3
    ownerMaid[kenpachi] = entryMaid
end

return UnohanaKit
