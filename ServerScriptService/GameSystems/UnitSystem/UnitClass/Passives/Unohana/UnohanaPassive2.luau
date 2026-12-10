local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")

local PassiveUtils = require(ServerScriptService.GameSystems.UnitSystem.PassiveUtils)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)
local UnohanaKit = require(script.Parent.UnohanaKit)

--[[
Killers Not Dead

If $KenpachiEVO is in range, for this unit:
- Switch to $Unohana_Skill3
- +{1}% Damage
- +{2}% Range

When this unit performs $Unohana_Skill3, for any $KenpachiEVO in range:
- Stun that unit for {3}s, bypassing any immunities
- Enhance that unit's next attack for x{4}% damage dealt
- Enable that unit's next attack to stun this unit and all enemies in range for {5}s
]]

return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    local parameters = parameters or {}
    local damageIncrease = parameters[1] and parameters[1] / 100 or 0.1
    local rangeIncrease = parameters[2] and parameters[2] / 100 or 0.05
    local stunDuration = parameters[3] or 2
    local kenpachiDamageIncrease = parameters[4] and parameters[4] / 100 or 0.15
    -- Falls back to {3} until the sheet lists {5}
    local enhancedStunDuration = parameters[5] or stunDuration

    -- $UnohanaEquipmentPassive1 is this same module, so it's keyed by whichever passive
    -- is running it
    local passiveName = parameters.Passive or script.Name

    local gameClass = unit.GameClass
    if not gameClass then
        return
    end

    UnohanaKit.Attach(unit, maid)

    -- // Any player's KenpachiEVO in range, same as the Skill3 stun below
    local damageBuff = PassiveUtils:SelfBuffSlot(unit, maid, {
        Stat = "Damage",
        Type = "Multiply",
        SourceText = "$" .. passiveName
    })
    local rangeBuff = PassiveUtils:SelfBuffSlot(unit, maid, {
        Stat = "Range",
        Type = "Multiply",
        SourceText = "$" .. passiveName
    })

    local kenpachisInRange: { [UnitClass.Class]: true } = {}

    -- One Kenpachi or several in range: the same bonuses, never stacked
    local function refreshInRange()
        if not next(unit) or unit.IsDestroying then
            return
        end

        local isActive = next(kenpachisInRange) ~= nil
        UnohanaKit.SetForceSkill3(unit, passiveName, isActive)
        damageBuff:Set(if isActive then damageIncrease else 0)
        rangeBuff:Set(if isActive then rangeIncrease else 0)
    end

    local function onEntered(otherUnit: UnitClass.Class)
        if kenpachisInRange[otherUnit] or not UnohanaKit.IsKenpachiEVO(otherUnit) then
            return
        end

        kenpachisInRange[otherUnit] = true
        refreshInRange()
    end

    -- No KenpachiEVO check: a removed unit no longer passes it
    local function onLeft(otherUnit: UnitClass.Class)
        if not kenpachisInRange[otherUnit] then
            return
        end

        kenpachisInRange[otherUnit] = nil
        refreshInRange()
    end

    -- Range is checked against her buffed Range, so a Kenpachi brought in by the bonus
    -- stays in
    maid:Add(PassiveUtils:ConnectUnitsInRange(unit, { IncludePhantoms = false }, onEntered, onLeft))

    maid:Add(function()
        table.clear(kenpachisInRange)
        UnohanaKit.SetForceSkill3(unit, passiveName, false)
    end)

    -- // Skill3: any player's KenpachiEVO in range Stunned on her first stab rather than
    -- when the attack starts, so the stun lines up with the hit. A Skill3 cancelled
    -- before its first stab stuns no one
    local skill3AttackId: string? = nil

    maid:Add(unit.AttackStarted:Connect(function(skillName, _attackType, attackInfo)
        if skillName ~= UnohanaKit.Skills.Skill3 then
            return
        end
        skill3AttackId = attackInfo and attackInfo.AttackId
    end))

    maid:Add(unit.AttackTicked:Connect(function(_targetId, _attackDelays, _hitboxResult, attackId)
        if not skill3AttackId or attackId ~= skill3AttackId then
            return
        end
        skill3AttackId = nil

        for _, otherUnit in PassiveUtils:GetUnitsInRange(unit) do
            if not UnohanaKit.IsKenpachiEVO(otherUnit) then
                continue
            end
            -- Skipped while his enhanced attack is still waiting, so a fast Unohana can't
            -- keep him stunned
            if UnohanaKit.HasEnhancedAttack(otherUnit) then
                continue
            end

            -- Uncleansable: ignores stun immunity and his own cleanses. Only
            -- $UnohanaPassive1 removes it
            UnohanaKit.StunKenpachi(otherUnit, unit, stunDuration)

            UnohanaKit.EnhanceNextAttack(otherUnit, unit, maid, {
                DamageIncrease = kenpachiDamageIncrease,
                StunDuration = enhancedStunDuration
            })
        end
    end))
end
