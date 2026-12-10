local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Maid = require("@packages/Maid")
local Utils = require(ReplicatedStorage.Shared.Utils)

local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

--[[
If 2 $GutsSpill overlap, they will combine into 1 $GutsSpill.

Each time $GutsSpill combines:
- Add {2} seconds to its despawn timer
- Increase its radius by {3}% Only {6} non-permanent $GutsSpill may exist at a time.

When a $GutsSpill combines {4} times:
- The $GutsSpill becomes permanent

Permanent $GutsSpill's cannot combine. Only {5} permanent $GutsSpill can exist at a time.

-- If 2 $GutsSpill overlap, they will combine into 1 $GutsSpill.

Each time $GutsSpill combines:
- Add {2} seconds to its despawn timer
- Increase its radius by {3}%

When a $GutsSpill combines {4} times:
- The $GutsSpill becomes permanent

Permanent $GutsSpill's cannot combine. Only {6} permanent $GutsSpill may exist at a time.
]]

return function(unit: UnitClass.Class, parameters, maid: Maid.Class)
    local parameters = parameters or {}
    local overlapsPerUpgrade = math.max(parameters[1] or 1, 1)
    local despawnTimeAdded = parameters[2] or 1
    local radiusIncrease = (parameters[3] or 5) / 100
    local permanentOverlapCount = parameters[4] or 3
    local permanentCapacity = parameters[5] or 1

    local passive2Params = unit:GetPassiveParameters("GutsPassive2")
    local nonPermanentCapacity = passive2Params[6] or 2

    local activeSpills = unit.GutsSpills or {}
    unit.GutsSpills = activeSpills
    unit.GutsNonPermanentSpillCapacity = nonPermanentCapacity

    local function isValidSpill(spillData)
        return spillData and spillData.Zone and next(spillData.Zone) and spillData.Maid
    end

    local function getPermanentSpillCount(): number
        local count = 0

        for _, spillData in activeSpills do
            if isValidSpill(spillData) and spillData.Permanent then
                count += 1
            end
        end

        return count
    end

    local function isOverlapping(spillA, spillB): boolean
        if not isValidSpill(spillA) or not isValidSpill(spillB) then
            return false
        end

        local cframeA = spillA.Zone:GetCFrame()
        local cframeB = spillB.Zone:GetCFrame()
        if not cframeA or not cframeB then
            return false
        end

        local distance = Utils:GetMagnitude(cframeA, cframeB, true)
        return distance <= spillA.Zone:GetSize() + spillB.Zone:GetSize()
    end

    local function upgradeSpill(spillData)
        if spillData.Permanent or spillData.Maxed then
            return
        end

        local permanentCapReached = getPermanentSpillCount() >= permanentCapacity
        spillData.OverlapCount = (spillData.OverlapCount or 0) + 1

        if spillData.OverlapCount >= permanentOverlapCount then
            if not permanentCapReached then
                spillData.Permanent = true
            else
                spillData.Maxed = true
            end
            return
        end

        if spillData.OverlapCount % overlapsPerUpgrade == 0 then
            spillData.DespawnTime += despawnTimeAdded

            local newSizeMultiplier = spillData.Zone:GetSizeMultiplier() + radiusIncrease
            spillData.Zone:SetProperty("SizeMultiplier", newSizeMultiplier)

            if permanentCapReached then
                spillData.Maxed = true
            end
        end
    end

    maid:Add(unit:GetSignal("GutsSpillCreated"):Connect(function(newSpill)
        if not isValidSpill(newSpill) then
            return
        end

        for _, spillData in activeSpills do
            if spillData == newSpill then
                continue
            end
            if spillData.Permanent or spillData.Maxed then
                continue
            end
            if not isOverlapping(spillData, newSpill) then
                continue
            end

            upgradeSpill(spillData)
            newSpill.Maid:Destroy()
            return
        end
    end))
end
