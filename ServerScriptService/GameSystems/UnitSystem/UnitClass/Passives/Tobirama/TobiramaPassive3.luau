local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Information = require(ReplicatedStorage.Shared.Information)
local Maid = require("@packages/Maid")

local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

--[[
This unit has a $FlyingRaijinMeter (Capacity: {1})

Every {2} $FollowUpAttacks from this unit or a $ShadowClone will:

- Increase $FlyingRaijinMeter by {3}

When the closest allied unit in this unit's range is stunned:

- Consume {4} $FlyingRaijin stack
- Cleanse the $Stun
]]

return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    local parameters = parameters or {}
    local stackCapacity = parameters[1] or 3
    local attacksPerStack = parameters[2] or 3
    local stacksPerTrigger = parameters[3] or 1
    local stackCost = parameters[4] or 1

    local gameClass = unit.GameClass
    if not gameClass then
        return
    end

    local followUpCount = 0
    local trackedAttackers = {}
    local trackedAllies = {}

    local flyingRaijin = unit:GetMeter("FlyingRaijinMeter", {
        DisplayName = Information.Keywords:GetDisplayName("StormFlashMeter"),
        FillGradient = "Blue",
        MaxValue = stackCapacity,
        Passive = parameters.Passive
    })
    maid:Add(flyingRaijin)

    local attackCounter = unit:GetCounter(script.Name, {
        DisplayName = "Attacks",
        MaxValue = attacksPerStack,
        FillGradient = "Blue",
        Passive = parameters.Passive
    })
    maid:Add(attackCounter)

    local function setAttackCounter(value: number)
        if not next(attackCounter) then
            return
        end

        attackCounter:Set(value)
    end

    local function isShadowClone(sourceUnit: UnitClass.Class): boolean
        if not sourceUnit or not next(sourceUnit) then
            return false
        end
        if not sourceUnit:IsClone() then
            return false
        end

        return sourceUnit.TobiramaShadowCloneOwner == unit
    end

    local function addFlyingRaijinStack()
        followUpCount += 1
        if followUpCount < attacksPerStack then
            setAttackCounter(followUpCount)
            return
        end

        local triggers = math.floor(followUpCount / attacksPerStack)
        followUpCount -= triggers * attacksPerStack
        setAttackCounter(followUpCount)
        flyingRaijin:Add(triggers * stacksPerTrigger)
    end

    local function trackAttacker(sourceUnit: UnitClass.Class)
        if trackedAttackers[sourceUnit] then
            return
        end
        if not sourceUnit or not next(sourceUnit) then
            return
        end
        if sourceUnit ~= unit and not isShadowClone(sourceUnit) then
            return
        end

        local attackMaid = Maid.new()
        trackedAttackers[sourceUnit] = attackMaid
        maid:Add(attackMaid)

        attackMaid:Add(sourceUnit.AttackStarted:Connect(function(_skillName, attackType)
            if attackType ~= "FollowUp" then
                return
            end

            addFlyingRaijinStack()
        end :: UnitClass.AttackListener))

        attackMaid:Add(sourceUnit.Destroying:Once(function()
            trackedAttackers[sourceUnit] = nil
        end))
    end

    local function canCleanseAlly(allyUnit: UnitClass.Class): boolean
        if not allyUnit or not next(allyUnit) then
            return false
        end
        if isShadowClone(allyUnit) then
            return false
        end
        if allyUnit:HasTag("PartiallyStunImmune") then
            return false
        end
        if allyUnit:HasTag("CompleteStunImmune") then
            return false
        end

        return true
    end

    local function getClosestAlly()
        local closestUnit = nil
        local closestDistance = math.huge

        for _, allyUnit in unit:GetUnitsInRange() do
            if not canCleanseAlly(allyUnit) then
                continue
            end

            local distance = (unit:GetCFrame().Position - allyUnit:GetCFrame().Position).Magnitude
            if distance >= closestDistance then
                continue
            end

            closestUnit = allyUnit
            closestDistance = distance
        end

        return closestUnit
    end

    maid:Add(flyingRaijin.Increased:Connect(function()
        if flyingRaijin:GetValue() < stackCost then
            return
        end

        local allyUnit = getClosestAlly()
        if not allyUnit or not allyUnit:IsStunCleansable() then
            return
        end

        flyingRaijin:Remove(stackCost)
        allyUnit:CleanseStun()
    end))

    local function untrackAlly(allyUnit: UnitClass.Class)
        local allyMaid = trackedAllies[allyUnit]
        if not allyMaid then
            return
        end

        allyMaid:Destroy()
        trackedAllies[allyUnit] = nil
    end

    local function trackAlly(allyUnit: UnitClass.Class)
        if trackedAllies[allyUnit] then
            return
        end

        local allyMaid = Maid.new()
        trackedAllies[allyUnit] = allyMaid
        maid:Add(allyMaid)

        allyMaid:Add(allyUnit:BeforeStunApplied(function(stunData)
            if flyingRaijin:GetValue() < stackCost then
                return
            end
            if not canCleanseAlly(allyUnit) then
                return
            end
            if getClosestAlly() ~= allyUnit then
                return
            end

            flyingRaijin:Remove(stackCost)
            stunData.Duration = 0
        end))

        allyMaid:Add(allyUnit.Destroying:Once(function()
            untrackAlly(allyUnit)
        end))
    end

    trackAttacker(unit)

    for _, clone in unit.Clones do
        trackAttacker(clone)
    end

    maid:Add((unit:GetSignal("TobiramaShadowCloneAdded") :: UnitClass.Signal<UnitClass.Class>):Connect(trackAttacker))

    for _, allyUnit in gameClass:GetGamePlayerUnits() do
        trackAlly(allyUnit)
    end

    maid:Add(gameClass.UnitAdded:Connect(function(otherUnit)
        trackAttacker(otherUnit)
        trackAlly(otherUnit)
    end))

    maid:Add(gameClass.UnitRemoved:Connect(function(otherUnit)
        untrackAlly(otherUnit)
    end))

    maid:Add(function()
        table.clear(trackedAttackers)
        table.clear(trackedAllies)
    end)
end
