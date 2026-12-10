local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")
local Types = require(ReplicatedStorage.Shared.Types)

local PassiveUtils = require(ServerScriptService.GameSystems.UnitSystem.PassiveUtils)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

--[[
When the nearest unit in this unit's range attacks:
- Attach a $DoflamingoString to nearest unit (Capacity: {1})

On this unit Attack:
- Units with $DoflamingoString will perform a $FollowUpAttack dealing {3}% of this unit's
  damage and breaking the $DoflamingoString attachment
- After $DoflamingoString breaks, it cannot be reapplied for {2}s
]]

return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    local _owner = unit:GetOwner()
    local gameClass: Types.GameClass = unit.GameClass

    local cooldowns = {}
    local linkedUnits = {}
    local attachmentCap = parameters[1] or 1
    local cooldown = parameters[2] or 10
    local damageMulti = parameters[3] and parameters[3] / 100 or 1

    local stringMaid = Maid.new()
    maid:Add(stringMaid)

    -- Check is possible to link
    local function canLink(attackType, otherUnit: UnitClass.Class): boolean
        if otherUnit == unit then
            return
        end
        if attackType ~= "Default" then
            return
        end
        if #linkedUnits >= attachmentCap then
            return
        end
        if table.find(linkedUnits, otherUnit) then
            return
        end
        if otherUnit:GetAttribute("DoffyLink") then
            return
        end
        if not unit:IsUnitInRange(otherUnit) then
            return
        end
        if otherUnit:IsAttackLoopPaused() then
            return
        end
        if otherUnit:IsClone() then
            return
        end
        local cooldownStartTime = otherUnit:GetAttribute("DoffyStringCooldown")
        if
            cooldownStartTime
            and not PassiveUtils:IsTimePassed(unit, cooldownStartTime, cooldown, unit.MatchTimeManager)
        then
            return
        end
        return true
    end

    -- On Unit Removed
    local function onUnitRemoved(otherUnit: UnitClass.Class)
        local index = table.find(linkedUnits, otherUnit)
        if index then
            table.remove(linkedUnits, index)
        end

        if index and next(otherUnit) and otherUnit:IsActive() then
            otherUnit:SetAttribute("DoffyStringCooldown", unit.MatchTimeManager.Time)
            otherUnit:SetAttribute("DoffyLink", nil)
        end
    end

    local connection = PassiveUtils:ConnectUnitRemovedInRange(unit, nil, onUnitRemoved)
    maid:Add(connection)

    -- On Unit Added
    local function onUnitAdded(otherUnit: UnitClass.Class)
        maid:Add(otherUnit.AttackStarted:Connect(function(skillName, attackType, params)
            if not canLink(attackType, otherUnit) then
                return
            end
            table.insert(linkedUnits, otherUnit)
            otherUnit:SetAttribute("DoffyLink", unit:GetReplicaID())
        end))

        maid:Add(otherUnit.CFrameChanged:Connect(function()
            onUnitRemoved(otherUnit)
        end))
    end

    local connection = PassiveUtils:ConnectUnitAddedInRange(unit, { IncludePlacedUnits = true }, onUnitAdded)
    maid:Add(connection)

    -- Trigger linked units to attack
    maid:Add(unit.AttackStarted:Connect(function(skillName, attackType, params)
        if attackType ~= "Default" then
            return
        end
        stringMaid:Destroy()

        local cachedLinked = table.clone(linkedUnits)
        for _, otherUnit: UnitClass.Class in cachedLinked do
            if otherUnit:IsAttackLoopPaused() then
                continue
            end
            onUnitRemoved(otherUnit)

            local followUpDamage = unit:GetDamage() * damageMulti
            local attackInfo: UnitClass.AttackParams = {
                Range = 99_999,
                HitboxSize = 99_999,
                HitboxType = "Single",
                Damage = followUpDamage,
                TargetId = params.TargetId
            }
            local queuedAttack = PassiveUtils:FollowUp(otherUnit, nil, -1, attackInfo)
            stringMaid[tostring(otherUnit.Replica.Id) .. "Attack"] = queuedAttack.Maid
        end
    end))

    -- If doffy moved
    maid:Add(unit.CFrameChanged:Connect(function()
        for _, otherUnit in table.clone(linkedUnits) do
            onUnitRemoved(otherUnit)
        end
        table.clear(cooldowns)
        table.clear(linkedUnits)
    end))

    -- If doffy sold
    maid:Add(function()
        for _, otherUnit in table.clone(linkedUnits) do
            onUnitRemoved(otherUnit)
        end
        table.clear(cooldowns)
        table.clear(linkedUnits)
    end)
end
