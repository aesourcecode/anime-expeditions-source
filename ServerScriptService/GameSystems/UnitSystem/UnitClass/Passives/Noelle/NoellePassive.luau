local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local GeneralUtils = require(ReplicatedStorage.Shared.Utils)
local Maid = require("@packages/Maid")
local Types = require(ReplicatedStorage.Shared.Types)

local PassiveUtils = require(ServerScriptService.GameSystems.UnitSystem.PassiveUtils)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

--[[
    Each Water Princess will protect her nearest ally with a Sea Dragon Shield.
    If the shield is destroyed it will regenerate every {1} seconds.
    The shield will be destroyed upon successfully blocking any $Debuff/$Attack from an enemy.
]]

local unitBlacklist = { "Kenpachi", "KenpachiEVO", "Ichigo", "IchigoEVO" }

return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    local _owner = unit:GetOwner()
    local gameClass: Types.GameClass = unit.GameClass

    local cooldownDuration = parameters[1] or 1
    -- The shield sits on another unit, so its cooldown and regen run on match time
    local matchTimeManager = unit.MatchTimeManager
    local currentClosest = nil
    local lastDebuffSource = nil

    local shieldMaid = Maid.new()
    maid:Add(shieldMaid)

    local function isCooldown(cooldownTime): boolean
        if matchTimeManager.Time - cooldownTime < cooldownDuration then
            return true
        end
        return false
    end

    local function breakShield(closestUnit)
        closestUnit:SetAttribute("NoelleShield", nil)

        shieldMaid:Add(matchTimeManager:Delay(cooldownDuration, function()
            if not closestUnit or not next(closestUnit) then
                return
            end
            closestUnit:SetAttribute("NoelleShield", unit.ID)
            lastDebuffSource = nil
        end))
    end

    local function findClosestUnit(blacklist: {})
        local unitsInRange = PassiveUtils:GetUnitsInRange(unit)
        local blacklist = blacklist or {}

        PassiveUtils:FilterUnits(unitsInRange, function(otherUnit)
            if otherUnit:IsSupport() and otherUnit:GetUnitName() ~= "Zeref" then
                return false
            end
            if otherUnit:IsClone() then
                return false
            end
            if table.find(blacklist, otherUnit) then
                return false
            end

            if table.find(unitBlacklist, otherUnit:GetUnitName()) then
                return false
            end

            if otherUnit:GetUnitName() == unit:GetUnitName() then
                return false
            end

            if otherUnit:GetAttribute("NoelleShield") and otherUnit:GetAttribute("NoelleShield") ~= unit.ID then
                return false
            end
            if otherUnit:HasTag("CompleteStunImmune") then
                return false
            end
            return true
        end)

        PassiveUtils:SortUnits(unitsInRange, function(a, b)
            local magA = GeneralUtils:GetMagnitude(unit:GetCFrame(), a:GetCFrame())
            local magB = GeneralUtils:GetMagnitude(unit:GetCFrame(), b:GetCFrame())
            return magA < magB
        end)

        return unitsInRange[1]
    end

    local function connectShield(closestUnit: UnitClass.Class)
        -- No need to reapply effect to the same unit
        if currentClosest == closestUnit then
            return
        end

        -- Cleanup prev stuff
        shieldMaid:Destroy()

        -- Verify unit
        if not unit or not next(unit) then
            return
        end
        if not closestUnit or not next(closestUnit) then
            return
        end

        -- Set attribute
        local cooldownTime = 0
        closestUnit:SetAttribute("NoelleShield", unit.ID)
        currentClosest = closestUnit

        -- Cleanse debuff
        shieldMaid:Add(closestUnit.BuffReceived:Connect(
            (
                    function(buff: UnitClass.Buff)
                        if not buff or not next(buff) then
                            return
                        end -- another handler may have destroyed it
                        if not buff:IsDebuff() then
                            return
                        end

                        if lastDebuffSource and lastDebuffSource == buff:GetSource() then
                            buff:Destroy()
                            return
                        end

                        if not isCooldown(cooldownTime) then
                            breakShield(closestUnit)
                            cooldownTime = matchTimeManager.Time
                            lastDebuffSource = buff:GetSource()
                            buff:Destroy()

                            shieldMaid:Add(task.defer(function()
                                lastDebuffSource = nil
                            end))
                        end
                    end
                ) :: (UnitClass.Buff, UnitClass.Class) -> ()
        ))

        -- Cleanse stun
        shieldMaid:Add(closestUnit:BeforeStunApplied(function(stunData: Types.StunInfo)
            if isCooldown(cooldownTime) then
                return
            end

            breakShield(closestUnit)
            cooldownTime = matchTimeManager.Time
            stunData.Duration = 0
        end))

        -- On closest unit destroyed
        shieldMaid:Add(closestUnit.Destroying:Once(function()
            local newClosestUnit = findClosestUnit({ closestUnit })
            connectShield(newClosestUnit)
        end))

        -- Reset Attribute
        shieldMaid:Add(function()
            if not closestUnit or not next(closestUnit) then
                return
            end
            closestUnit:SetAttribute("NoelleShield", nil)
        end)
    end

    -- On unit added
    local function onEntered(otherUnit)
        local closestUnit = findClosestUnit()
        connectShield(closestUnit)
    end

    local function onLeft(otherUnit)
        if otherUnit ~= currentClosest then
            return
        end

        local closestUnit = findClosestUnit()
        connectShield(closestUnit)
    end

    maid:Add(PassiveUtils:ConnectUnitsInRange(unit, { IncludePlacedUnits = true }, onEntered, onLeft))
end
