local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local UnitUtils = require(ReplicatedStorage.Shared.UnitUtils)

local UnitAttachments = require(ServerScriptService.GameSystems.UnitSystem.UnitAttachments)
local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)

local UnitPlacementUtils = {}

function UnitPlacementUtils:FindPlacementNextTo(unit, selectedUnit, followOffset): CFrame?
    local gameClass = unit.GameClass
    local gamePlayer = unit.GamePlayerClass
    if not gamePlayer or not gameClass then
        return
    end

    local unitData = unit:GetUnitData()
    local unitName = unitData.Asset

    local mapClass = gameClass.MapClass
    local map = mapClass and mapClass:GetMap()
    if not map then
        return
    end

    local isExpedition = gameClass:GetGamemode() == "Expedition"
    local payload = isExpedition and mapClass:GetPayload() or nil

    local gameIdentity = gameClass.GameID
    local gameIncrement = gameClass.GameIncrement

    local selectedCFrame = selectedUnit:GetCFrame()
    local selectedName = selectedUnit:GetUnitName()

    local gameId = selectedUnit:GetGameID()
    local mapId = selectedUnit:GetMapID()
    local player = selectedUnit:GetOwner()

    local function isContextCurrent(): boolean
        if not next(selectedUnit) or selectedUnit.IsDestroying then
            return false
        end
        if selectedUnit.GameClass ~= gameClass or gamePlayer.GameClass ~= gameClass then
            return false
        end
        if selectedUnit.GamePlayerClass ~= gamePlayer or selectedUnit:GetOwner() ~= player then
            return false
        end
        if selectedUnit:GetUnitName() ~= selectedName then
            return false
        end
        if selectedUnit:IsClone() or selectedUnit:IsSubUnit() then
            return false
        end

        -- if selectedUnit.Replica.Data.Hidden or
        -- selectedUnit.Replica.Data.HiddenUnitManager then return false end

        if gameClass.GameID ~= gameIdentity or gameClass.GameIncrement ~= gameIncrement then
            return false
        end
        if gameClass.MapClass ~= mapClass or not next(mapClass) or mapClass:GetMap() ~= map then
            return false
        end
        if isExpedition and mapClass:GetPayload() ~= payload then
            return false
        end

        if selectedUnit:GetGameID() ~= gameId or selectedUnit:GetMapID() ~= mapId then
            return false
        end
        if gamePlayer:GetGameID() ~= gameId or gamePlayer.MapID ~= mapId then
            return false
        end
        if selectedUnit:GetCFrame() ~= selectedCFrame then
            return false
        end
        return true
    end

    local boundingBox = UnitUtils:GetUnitBoundingBoxSize(unitName)
    local selectedSize = UnitUtils:GetUnitBoundingBoxSize(selectedName)
    if not isContextCurrent() then
        return
    end

    local rayParams = RaycastParams.new()
    rayParams.ExcludeInstances = UnitUtils:GetPlacementIgnoreList()
    local function getSupport(cframe: CFrame, size: Vector3)
        local halfY = size.Y / 2
        return workspace:Blockcast(cframe + Vector3.new(0, halfY, 0), size, Vector3.new(0, -(halfY + 1), 0), rayParams)
    end

    local placementRoot = map
    local excludedRoot = nil
    if isExpedition then
        local parentSupport = getSupport(selectedCFrame, selectedSize)
        if not parentSupport or not parentSupport.Instance:IsDescendantOf(map) then
            return
        end
        if payload and parentSupport.Instance:IsDescendantOf(payload) then
            placementRoot = payload
        else
            excludedRoot = payload
        end
    end

    local function tryOffset(offset: CFrame): CFrame?
        local candidate = selectedCFrame * offset
        if excludedRoot then
            local support = getSupport(candidate, boundingBox)
            if not support or support.Instance:IsDescendantOf(excludedRoot) then
                return
            end
        end
        if
            not UnitUtils:IsPlacementAllowed(unitName, candidate, {
                Player = player,
                GameID = gameId,
                MapID = mapId,
                PlacementRoot = placementRoot
            })
        then
            return
        end
        return candidate
    end

    -- Every spot aligns its bottom with the parent's bottom, so a shorter unit doesn't
    -- float beside a taller one
    local heightOffset = (boundingBox.Y - selectedSize.Y) / 2

    local preferred = tryOffset(CFrame.new(0, heightOffset, 0) * followOffset)
    if preferred then
        return preferred, isContextCurrent
    end

    -- Keep alternatives nearby
    local radius =
        math.max(4, (math.max(selectedSize.X, selectedSize.Z) + math.max(boundingBox.X, boundingBox.Z)) / 2 + 0.25)
    local diagonal = radius / math.sqrt(2)
    for _, offset in
        {
            CFrame.new(radius, heightOffset, 0),
            CFrame.new(-radius, heightOffset, 0),
            CFrame.new(0, heightOffset, radius),
            CFrame.new(0, heightOffset, -radius),
            CFrame.new(diagonal, heightOffset, diagonal),
            CFrame.new(-diagonal, heightOffset, diagonal),
            CFrame.new(diagonal, heightOffset, -diagonal),
            CFrame.new(-diagonal, heightOffset, -diagonal)
        }
    do
        local candidate = tryOffset(offset)
        if candidate then
            return candidate, isContextCurrent
        end
    end
end

-- Swaps oldUnit for a new unit. createReplacement builds the unit without adding it to
-- the game; if it returns nil, nothing changes and oldUnit stays. Otherwise oldUnit fires
-- "Replaced" with the new unit, is destroyed, the new unit is added through
-- addReplacement, and units attached to oldUnit (UnitAttachments) move onto it.
function UnitPlacementUtils:ReplaceUnit(
    oldUnit: UnitClass.Class,
    createReplacement: () -> UnitClass.Class?,
    addReplacement: (newUnit: UnitClass.Class) -> ()
): UnitClass.Class?
    local newUnit = createReplacement()
    if not newUnit then
        return
    end
    (oldUnit:GetSignal("Replaced") :: UnitClass.Signal<UnitClass.Class>):Fire(newUnit)

    -- Star mission placement stats survive destroy; reverse the bait so only the
    -- replacement counts.
    local gamePlayer = oldUnit.GamePlayerClass
    if gamePlayer and not oldUnit:IsClone() then
        gamePlayer:DecrementTotalUnitsPlaced(oldUnit)
    end

    local finishHandover = UnitAttachments:BeginHandover(oldUnit, newUnit)
    oldUnit:Destroy()
    addReplacement(newUnit)
    finishHandover()

    return newUnit
end

return UnitPlacementUtils
