local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Information = require(ReplicatedStorage.Shared.Information)
local Maid = require("@packages/Maid")

local ByakuyaKit = require(ServerScriptService.GameSystems.UnitSystem.UnitClass.Passives.Byakuya.ByakuyaKit)
local CooldownClass = require(ServerScriptService.GameSystems.CooldownSystem.CooldownClass)
local PassiveUtils = require(ServerScriptService.GameSystems.UnitSystem.PassiveUtils)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

--[[
On activation:

- This unit lets go of its sword and switches into Full Release Mode
- Loses $Physical and gains $Magical
- Switches to $ByakuyaEVO_Skill3
- Becomes unsellable
]]

local Ability = {}

-- Both match the UnitVisualEffects/Byakuya/ByakuyaAbility1 timeline
local CAST_DURATION = 6.5 -- the release animation; his attacks pause for it
local SWORD_RELEASE_AT = 3.0 -- the sword-release effect, when his held sword is hidden

-- One use, gated by the sheet's Uses
function Ability.Start(unit: UnitClass.Class, _parameters, _abilityMaid: Maid.Class, _cooldown: CooldownClass.Class)
    local blossomingSlash = ByakuyaKit.Skills.BlossomingSlash

    -- On the unit's maid so it outlasts the ability maid. A re-run (uses are refunded if
    -- this errors) replaces the previous state instead of stacking on it
    local releaseMaid = Maid.new()
    unit.Maid.ByakuyaFullRelease = releaseMaid

    -- Attacks pause for the release animation, then resume as Blossoming Slash
    unit:PauseAttackLoop()
    unit:ClearQueuedAttacks()
    unit:StopAttack()

    -- Persistent so nothing attack-related cuts it; the client ends it on its own at
    -- CAST_DURATION
    unit:CastVFX({ SkillName = script.Name, Persistent = true, Duration = CAST_DURATION })

    local castOver = false
    local function finishCast()
        if castOver then
            return
        end
        castOver = true
        if next(unit) then
            unit:ResumeAttackLoop()
        end
    end
    releaseMaid:Add(function()
        if not castOver and next(unit) and not unit.IsDestroying then
            unit:StopVFX(script.Name)
        end
        finishCast()
    end)
    releaseMaid:Add(unit.TimeManager:Delay(CAST_DURATION, finishCast))

    releaseMaid:Add(unit.TimeManager:Delay(SWORD_RELEASE_AT, function()
        unit:SetAttribute("ByakuyaSwordReleased", true)
    end))
    releaseMaid:Add(function()
        if not next(unit) or unit.IsDestroying then
            return
        end
        unit:SetAttribute("ByakuyaSwordReleased", nil)
    end)

    unit:SetSellable(false)
    unit:SetArchetype("Magical")

    -- Fires Transformed for transform-based effects (e.g. Warrior Pole) without setting
    -- the Transformation state, which would swap the client model to a transformation rig
    unit.Transformed:Fire(script.Name)
    releaseMaid:Add(function()
        if not unit or not next(unit) then
            return
        end
        unit.Transformed:Fire(nil)
    end)

    -- The hitbox goes in the base stats too so CurrentStats (and the client's hitbox
    -- indicator) shows Blossoming Slash's shape. Unscaled, since the stat calculation
    -- applies hitbox buffs
    local blossomingSlashInfo = Information:GetUnitSkillInfo(unit:GetUnitName(), blossomingSlash)
    releaseMaid:Add(unit:SetOverridedBaseStats({
        SkillName = blossomingSlash,
        HitboxType = blossomingSlashInfo.HitboxType,
        HitboxSize = blossomingSlashInfo.HitboxSize
    }))
    releaseMaid:Add(unit:BeforeAttackStarted(function(attackParams)
        if attackParams.AttackType and attackParams.AttackType ~= "Default" then
            return
        end

        local skillHitbox = PassiveUtils:GetSkillHitbox(unit, blossomingSlash)
        attackParams.SkillName = blossomingSlash
        attackParams.HitboxType = skillHitbox.HitboxType
        attackParams.HitboxSize = skillHitbox.HitboxSize
    end))

    ByakuyaKit.SetFullyReleased(unit, true)
    releaseMaid:Add(function()
        ByakuyaKit.SetFullyReleased(unit, false)
    end)

    releaseMaid:Add(unit:GrantPassive(ByakuyaKit.Passives.PrideOnTheBlade))

    local state = ByakuyaKit.GetState(unit)
    local function grantDomain()
        if state.IsFullyReleased then
            releaseMaid.Domain = unit:GrantAbility(ByakuyaKit.GetDomainAbility(unit))
        end
    end
    grantDomain()
    releaseMaid:Add(state.Changed:Connect(grantDomain))
end

return Ability
