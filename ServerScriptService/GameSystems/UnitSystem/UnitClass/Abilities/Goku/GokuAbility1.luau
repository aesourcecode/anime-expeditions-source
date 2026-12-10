local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")
local Types = require(ReplicatedStorage.Shared.Types)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

local AbilityUtils = require(ServerScriptService.GameSystems.UnitSystem.AbilityUtils)
local CooldownClass = require(ServerScriptService.GameSystems.CooldownSystem.CooldownClass)
local PassiveUtils = require(ServerScriptService.GameSystems.UnitSystem.PassiveUtils)

--[[
    Select a unit or position on the map within this unit's range to $Relocate to for {1} seconds.

    On $Relocate to a unit:
    - Immediately perform a $FollowUpAttack dealing {2}% of this unit's current damage
    - Trigger the selected unit to perform the same $FollowUpAttack dealing {3}% of the selected unit's current damage

    On $Relocate to a position:
    - Immediately perform a $FollowUpAttack dealing {4}% of this unit's current damage
    - Increase this unit's damage by {5}% for {1} seconds
]]

local Ability = {}

local function isBlacklisted(unitClass, otherUnitClass): boolean
    if otherUnitClass:IsClone() then
        return true
    end
    if otherUnitClass:IsFarm() then
        return true
    end
    return false
end

local function getSelectionBlacklist(unit: UnitClass.Class): { [number]: string }
    local list = {}
    local gameClass = unit.GameClass
    if not gameClass then
        return list
    end

    local unitList = gameClass:GetGamePlayerUnits()
    for otherUnitId, otherUnitClass: UnitClass.Class in unitList do
        if not isBlacklisted(unit, otherUnitClass) then
            continue
        end
        table.insert(list, otherUnitId)
    end
    return list
end

function Ability.Start(unit: UnitClass.Class, parameters: {}, abilityMaid: Maid.Class, cooldown: CooldownClass.Class)
    local _owner = unit:GetOwner()
    local gameClass: Types.GameClass = unit.GameClass

    local relocationDuration = parameters[1] or 10

    local toUnitFollowupMulti1 = parameters[2] and parameters[2] / 100 or 0.1
    local toUnitFollowupMulti2 = parameters[3] and parameters[3] / 100 or 0.1

    local toPositionFollowupMulti = parameters[4] and parameters[4] / 100 or 0.1
    local toPositionDamageMutli = parameters[5] and parameters[5] / 100 or 0.1

    local response = unit:GetCFrame()
    local blacklist = getSelectionBlacklist(unit)

    local originalDuration = cooldown:GetDuration()
    cooldown:SetDuration(999_999)

    if parameters.AutoUsed then
        local highestDamage = 0
        for _, otherUnit in unit:GetUnitsInRange(999_999) do
            if otherUnit:IsFarm() then
                continue
            end
            if otherUnit:IsClone() then
                continue
            end
            if otherUnit.ID == unit.ID then
                continue
            end

            local damage = otherUnit:GetDamage()
            if damage > highestDamage then
                highestDamage = damage
                response = otherUnit
            end
        end
    else
        response = AbilityUtils:HybridPlacement({
            Ability = parameters.Ability,
            UnitClass = unit,
            RestrictPlacementRange = true,
            RestrictSelectionRange = false,
            SelectionBlacklist = blacklist,
            OnVerifyResponse = function(selected)
                return typeof(selected) ~= "table" or not isBlacklisted(unit, selected)
            end,
            Maid = abilityMaid
        })
    end

    if not response then
        cooldown:Destroy()
        return
    end

    local targetCFrame = nil
    local originalCFrame = unit:GetCFrame()

    cooldown:ResetStartTime()
    cooldown:SetDuration(originalDuration)

    if typeof(response) == "table" then
        unit:StopAttack()
        targetCFrame = AbilityUtils:GenerateOffsetCFrame({
            UnitClass = unit,
            Target = response
        })
        unit:SetCFrame(targetCFrame, true)

        local ownFollowUp = PassiveUtils:FollowUp(unit, nil, -1, { Damage = unit:GetDamage() * toUnitFollowupMulti1 })
        abilityMaid:Add(ownFollowUp.Maid)

        local otherFollowUp =
            PassiveUtils:FollowUp(response, nil, -1, { Damage = response:GetDamage() * toUnitFollowupMulti2 })
        abilityMaid:Add(otherFollowUp.Maid)
    elseif typeof(response) == "CFrame" then
        unit:StopAttack()
        targetCFrame = response
        unit:SetCFrame(targetCFrame, true)

        abilityMaid:Add(unit:ApplyBuff(unit, {
            Value = toPositionDamageMutli,
            Stat = "Damage",
            Duration = relocationDuration,
            Type = "Multiply",
            SourceText = "$" .. script.Name
        }))

        local followUp = PassiveUtils:FollowUp(unit, nil, -1, { Damage = unit:GetDamage() * toPositionFollowupMulti })
        abilityMaid:Add(followUp.Maid)
    end

    abilityMaid:Add(unit.CFrameChanged:Connect(function(newCFrame)
        if (newCFrame.Position - targetCFrame.Position).Magnitude < 1 then
            return
        end
        originalCFrame = newCFrame
    end))

    abilityMaid:Add(function()
        unit:StopAttack()
        unit:SetCFrame(originalCFrame, true)
    end)

    local newTimer = unit:GetTimer(script.Name, {
        Interval = relocationDuration,
        FillGradient = "Grey",
        Passive = parameters.Passive
    })
    abilityMaid:Add(newTimer)

    abilityMaid:Add(newTimer.Ticked:Once(function()
        abilityMaid:Destroy()
    end))
end

return Ability
