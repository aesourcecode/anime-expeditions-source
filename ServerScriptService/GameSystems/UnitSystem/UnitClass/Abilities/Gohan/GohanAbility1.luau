local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")
local Types = require(ReplicatedStorage.Shared.Types)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

local AbilityUtils = require(ServerScriptService.GameSystems.UnitSystem.AbilityUtils)
local CooldownClass = require(ServerScriptService.GameSystems.CooldownSystem.CooldownClass)

--[[
    On activation:
    - Select a point within this unit's range to fire $GohanAbility1 at for {3} seconds
    Enemies within $GohanAbility1:
    - Take {1}% of this unit's damage every {2} seconds
    This unit cannot $Attack while this ability is active
]]

local Ability = {}

function Ability.Start(unit: UnitClass.Class, parameters: {}, abilityMaid: Maid.Class, cooldown: CooldownClass.Class)
    local _owner = unit:GetOwner()
    local gameClass: Types.GameClass = unit.GameClass

    local damageMulti = parameters[1] / 100
    local interval = parameters[2]
    local duration = parameters[3]
    local attackDelays = unit:GetSkillDelays(nil, "Skill5")

    local originalDuration = cooldown:GetDuration()
    cooldown:SetDuration(999_999)
    local targetCFrame = nil

    if parameters.AutoUsed then
        local target = unit:FindTarget()
        targetCFrame = target and target:GetCFrame()
    else
        targetCFrame = AbilityUtils:FreePlacement({
            Ability = parameters.Ability,
            UnitClass = unit,
            RestrictRange = true,
            Maid = abilityMaid
        })
    end

    if not targetCFrame then
        cooldown:Destroy()
        return "Placement Canceled"
    end

    cooldown:ResetStartTime()
    cooldown:SetDuration(originalDuration)

    unit:PauseAttackLoop()
    unit:ClearQueuedAttacks()
    unit:StopAttack()

    local cleanup = unit:SetOverridedStats({ HitboxType = "Line", HitboxSize = 10 })
    abilityMaid:Add(cleanup)

    abilityMaid:Add(function()
        unit:ClearQueuedAttacks()
        unit:ResumeAttackLoop()
    end)

    local attackInfo = {
        Damage = (unit:GetDamage() * damageMulti) * attackDelays.Ticks,
        HitboxType = "Line",
        HitboxSize = 10,
        TargetCFrame = targetCFrame,
        IgnoreTarget = true,
        AttackType = "Ability"
    }

    local queuedAttack = unit:QueueAttack("Skill5", attackInfo, -1)
    abilityMaid:Add(queuedAttack.Maid)

    queuedAttack.Maid:Add(function()
        abilityMaid:Destroy()
        unit:ResetTarget()
    end)
end

return Ability
