local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")

local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)
local UnohanaKit = require(script.Parent.UnohanaKit)

--[[
Eliminate From Heaven

If this unit is afflicted with a $StatusEffect or $Debuff, for the next attack:
- Switch to $UnohanaEVO_Skill3
- +{1}% Damage

When performing $UnohanaEVO_Skill3, inflict $Liquefy. $Liquefy:
- Deals {2}% of this unit's damage over {3} seconds
- On expiry: Enemy heals equal to the damage that the initial application dealt, then
  $Liquefy is reapplied at double the damage factor
]]

-- Only sets the kit's state: UnohanaKit's attack hook switches the skill, adds the bonus
-- and $Liquefy
return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    local parameters = parameters or {}
    local damageIncrease = parameters[1] and parameters[1] / 100 or 0.5
    local liquefyDamage = parameters[2] and parameters[2] / 100 or 0.75
    local liquefyDuration = parameters[3] or 2

    local state = UnohanaKit.Attach(unit, maid)
    state.Liquefy = {
        Scaling = liquefyDamage,
        Duration = liquefyDuration
    }

    -- Display-only copy of the bonus (Buff DisplayOnly), shown overhead and in her stats
    -- while armed; the real bonus is added to the empowered attack's AttackParams.Buffs
    -- by UnohanaKit
    local displayBuff: UnitClass.Buff? = nil

    local function hideBuff()
        if displayBuff and next(displayBuff) then
            displayBuff:Destroy()
        end
        displayBuff = nil
    end

    -- Armed when afflicted, not while afflicted: being cleansed right after still
    -- empowers the attack. Arming again while armed doesn't stack
    local function arm()
        UnohanaKit.SetEmpowerDamage(unit, damageIncrease)

        if displayBuff and next(displayBuff) then
            return
        end
        displayBuff = unit:ApplyBuff(unit, {
            Stat = "Damage",
            Type = "Multiply",
            Value = damageIncrease,

            DisplayOnly = true,
            SourceText = "$UnohanaPassive3"
        })
    end

    -- Once the debuff has landed: one refused by a veto (e.g. a stat lock) never
    -- afflicted her
    maid:Add(unit.BuffReceived:Connect((function(buff)
        if not buff:IsDebuff() then
            return
        end
        if not buff.Source or buff.Source == "Game" then
            return
        end

        arm()
    end) :: (UnitClass.Buff, UnitClass.Class) -> ()))

    -- Includes $KenpachiEVO's stun from $UnohanaPassive2 (intended loop)
    maid:Add(unit.Stunned:Connect(function(stunInfo)
        if not stunInfo or not stunInfo.Source or stunInfo.Source == "Game" then
            return
        end

        arm()
    end))

    -- Used up only once the empowered attack really starts; one cancelled before it
    -- starts (no target, stunned) keeps it for the next attack
    maid:Add(unit.AttackStarted:Connect(function(_skillName, _attackType, attackInfo)
        local attackParams = attackInfo and attackInfo.AttackParams
        if not attackParams or not attackParams.UnohanaEmpowered then
            return
        end

        UnohanaKit.SetEmpowerDamage(unit, nil)
        hideBuff()
    end))

    maid:Add(function()
        state.Liquefy = nil
        UnohanaKit.SetEmpowerDamage(unit, nil)
        hideBuff()
    end)
end
