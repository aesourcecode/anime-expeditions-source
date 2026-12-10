local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BaseNode = require(script.Parent.BaseNode)
local EnemyUtils = require(ReplicatedStorage.Shared.EnemyUtils)
local ExpeditionsInfo = require(ReplicatedStorage.Shared.Information.Expeditions)
local Information = require(ReplicatedStorage.Shared.Information)
local Nodes = require(ReplicatedStorage.Nodes)
local UnitUtils = require(ReplicatedStorage.Shared.UnitUtils)

local UNIT_SPEED = 20
local PAYLOAD_RESTORE_REASON = "ExpeditionPayloadRestore"

local WaveNode = setmetatable({}, { __index = BaseNode })
WaveNode.__index = WaveNode

export type Class =
    typeof(setmetatable(
        {} :: {
            originalWaves: {},
            originalWaveSkipVoteDisabled: boolean,
            originalIntermissionVisualDisabled: boolean,
            originalIntermissionTime: number,
            storedUnitCFrames: { [string]: CFrame }?
        },
        WaveNode
    ))
    & BaseNode.Class

export type Game = BaseNode.Game
type Unit = BaseNode.Unit

local function pointKey(cf: CFrame): string
    local p = cf.Position
    return `{math.round(p.X)},{math.round(p.Y)},{math.round(p.Z)}`
end

local function getFollowUnit(unit: Unit): Unit?
    local followUnit = unit.FollowUnit
    if not followUnit or not next(followUnit) or followUnit.IsDestroying then
        return
    end
    return followUnit
end

local function getFollowCFrame(unit: Unit): CFrame?
    local followUnit = getFollowUnit(unit)
    if not followUnit then
        return
    end

    return followUnit:GetCFrame() * (unit.FollowOffset or CFrame.new())
end

local function moveFollowUnit(unit: Unit, movementReason: string?): boolean?
    local followCFrame = getFollowCFrame(unit)
    if not followCFrame then
        return
    end

    return unit:MoveToCFrame(followCFrame, UNIT_SPEED, true, true, movementReason)
end

function WaveNode.new(gameClass: BaseNode.Game, nodeType: string?): Class
    local self: Class = setmetatable(BaseNode.new(gameClass, nodeType or "Defense") :: any, WaveNode) :: Class
    self.originalWaves = gameClass.Waves
    self.originalWaveSkipVoteDisabled = gameClass.Settings.WaveSkipVoteDisabled
    self.originalIntermissionVisualDisabled = gameClass.Settings.IntermissionVisualDisabled
    self.originalIntermissionTime = gameClass.Settings.IntermissionTime
    self.storedUnitCFrames = nil
    return self
end

function WaveNode.Reset(self: Class)
    local gameClass = self.GameClass
    if not gameClass or not next(gameClass) then
        return
    end

    local hadStoredUnitCFrames = self.storedUnitCFrames ~= nil
    self.Maid:DoCleaning()
    self:RestoreState()

    if hadStoredUnitCFrames then
        EnemyUtils:ClearMapCachedValues(gameClass.MapClass:GetMapID())
        Nodes.CLEAR_ENEMY_CACHE:FireAllClients(gameClass.MapClass:GetMapID())
        self:ChangeSpawningPaths()
    end

    self.originalWaves = gameClass.Waves
    self.originalWaveSkipVoteDisabled = gameClass.Settings.WaveSkipVoteDisabled
    self.originalIntermissionVisualDisabled = gameClass.Settings.IntermissionVisualDisabled
    self.originalIntermissionTime = gameClass.Settings.IntermissionTime
    self.storedUnitCFrames = nil
end

function WaveNode.RestoreState(self: Class)
    local gameClass = self.GameClass
    if not gameClass or not next(gameClass) then
        return
    end

    gameClass.Waves = self.originalWaves
    gameClass.Settings.WaveSkipVoteDisabled = self.originalWaveSkipVoteDisabled
    gameClass.Settings.IntermissionVisualDisabled = self.originalIntermissionVisualDisabled
    gameClass.Settings.IntermissionTime = self.originalIntermissionTime
    gameClass:SetEnemyModifiers(nil)
    gameClass:SetResistances(nil)
    gameClass:SetWave(1)
    gameClass:SetMaxWave(nil)
    gameClass:SetPaused(false)
    gameClass.MapClass:ClearGroupPlacementParts()
    self:RestoreUnitsFromField()
    self:SetAllUnitsRelocatable(false)
end

function WaveNode.OnNodeArrived(self: Class, sectionCF: CFrame)
    local gameClass = self.GameClass
    gameClass.NodeArrived:Fire("Defense")
    gameClass:SetPayloadSpeed(0)
    gameClass:SetStatus("Defense")
end

-- Called when the player selects the node
function WaveNode.OnNodeReached(self: Class)
    local gameClass = self.GameClass
    gameClass:SetSpawningPaused(true)

    gameClass.WaveEncounterId = (gameClass.WaveEncounterId or 0) + 1
    local encounterId = gameClass.WaveEncounterId
    --  warn(string.format("OnNodeReached encounterId=%d time=%.2f", encounterId,
    --  workspace:GetServerTimeNow()))

    while gameClass:IsActive() and #gameClass.Enemies > 0 do
        if not self:Wait(0.5) then
            return
        end
    end

    gameClass.MapClass:SetPendingSection("Defense")
    self:ChangeSpawningPaths("Defense")
    gameClass:ClearSummons()

    if not self:Wait(2) then
        return
    end
    gameClass:SetPayloadSpeed(ExpeditionsInfo.FastPayloadSpeed)

    if not self:WaitForSignal(gameClass.NodeCompleted) then
        return
    end
    if not self:Wait(5) then
        return
    end
    if gameClass.WaveEncounterId ~= encounterId then
        return
    end

    gameClass.MapClass:ClearGroupPaths()
    self:ChangeSpawningPaths()
end

function WaveNode.GetNewWaveData(self: Class)
    return self.GameClass.MapData.DefenseWaves or self.GameClass.Waves
end

-- Called when the payload physically stops at the section
function WaveNode.OnNodeStarted(self: Class, sectionCF: CFrame)
    local gameClass = self.GameClass

    gameClass:SetPayloadSpeed(0)
    gameClass:SetPaused(true)
    gameClass:SetSpawningPaused(true)

    local newWaves = self:GetNewWaveData()
    gameClass:SetWave(0)
    gameClass:SetMaxWave(#newWaves)
    gameClass.Waves = newWaves
    gameClass.Settings.WaveSkipVoteDisabled = false
    gameClass.Settings.IntermissionVisualDisabled = false
    gameClass.Settings.IntermissionTime = 3

    self:SetAllUnitsRelocatable(true)
    self:SendGameWarning({
        Text = "Enemies Incoming!",
        SubText = "You can rearrange your unit placements before the game starts.",
        Label = "NOTICE!",
        Icon = "Shield",
        Color = Information.Colors.DeepBlue,
        Duration = 4,
        UseOsTime = true
    })

    gameClass:PromptStartGameVote()

    self:SetAllUnitsRelocatable(false)
    if not gameClass:IsActive() then
        return
    end

    local currentNode = gameClass:GetCurrentNode()
    if currentNode.Modifiers then
        gameClass:SetEnemyModifiers(currentNode.Modifiers)
    end
    if currentNode.Resistances then
        gameClass:SetResistances(currentNode.Resistances)
    end

    gameClass:SetPaused(false)
    gameClass.WaveCompleted = true
    gameClass:SetSpawningPaused(false)
    self:SendNodeStarted()

    self.Maid.NodeWaveEnded = gameClass.WaveEnded:Connect(function(waveIndex: number)
        if waveIndex ~= #newWaves then
            return
        end
        self.Maid.NodeWaveEnded = nil

        gameClass:SetSpawningPaused(true)
        while gameClass:IsActive() and #gameClass.Enemies > 0 do
            if not self:Wait(0.5) then
                return
            end
        end

        self:RestoreState()
        if not self:Wait(3) then
            return
        end

        gameClass:SendNodeCompleted()
    end)
end

function WaveNode.OnPayloadStopped(self: Class, sectionCF: CFrame)
    local gameClass = self.GameClass
    local status = gameClass:GetStatus()
    if not gameClass:IsWaveNode(status) then
        return
    end

    gameClass.CurrentSectionCF = sectionCF
    gameClass.MapClass:ApplyGroupPathsAtPosition(sectionCF)
    gameClass.MapClass:ApplyGroupPlacementPartsAtPosition("Defense", sectionCF)
    self:RelocateUnitsToField(sectionCF)
    self:OnNodeStarted(sectionCF)
end

function WaveNode.RelocateUnitsToField(self: Class, sectionCF: CFrame)
    local gameClass = self.GameClass

    for _, gamePlayer in gameClass.GamePlayers do
        for _, phantom in gamePlayer.GamePhantoms do
            phantom:Destroy()
        end
    end

    -- Always capture current positions first, before any placement attempt, so
    -- RestoreUnitsFromField has something to work with even if placement fails.
    self.storedUnitCFrames = {}
    for _, gamePlayer in gameClass.GamePlayers do
        for unitId, unit in gamePlayer.GameUnits do
            self.storedUnitCFrames[unitId] = unit:GetCFrame()
        end
    end

    local pointsPerPath = gameClass:GetFieldPlacementPoints(sectionCF)
    if #pointsPerPath == 0 then
        local activePathGroup = gameClass.MapClass.Replica.Data.ActivePathGroup
        return
    end

    local preferredUnits = {}
    local remainingUnits = {}
    local followUnits = {}

    for _, gamePlayer in gameClass.GamePlayers do
        for unitId, unit in gamePlayer.GameUnits do
            if unit:IsClone() then
                continue
            end
            if getFollowUnit(unit) then
                table.insert(followUnits, { unitId = unitId, unit = unit })
                continue
            end

            local preferredCF = gamePlayer.DefenseUnitLocations[unitId]
            if preferredCF then
                -- table.insert(preferredUnits, { unitId = unitId, unit = unit,
                -- preferredCF = preferredCF })
                table.insert(preferredUnits, {
                    unitId = unitId,
                    unit = unit,
                    preferredCF = sectionCF:ToWorldSpace(preferredCF)
                })
            else
                table.insert(remainingUnits, { unitId = unitId, unit = unit })
            end
        end
        for _, phantom in gamePlayer.GamePhantoms do
            table.insert(remainingUnits, { unit = phantom, isPhantom = true })
        end
    end

    local usedPoints = {}

    local function placeUnitAt(unit: any, point: {})
        local boundingBox = UnitUtils:GetUnitBoundingBoxSize(unit:GetUnitName())
        unit:MoveToCFrame(point.CFrame + Vector3.new(0, boundingBox.Y / 2, 0), UNIT_SPEED, true)
        usedPoints[pointKey(point.CFrame)] = true
    end

    for _, data in preferredUnits do
        local nearestPoint = gameClass:FindNearestFieldPoint(pointsPerPath, data.preferredCF, usedPoints)
        if nearestPoint then
            placeUnitAt(data.unit, nearestPoint)
            for _, clone in data.unit.Clones do
                local clonePoint = gameClass:FindNearestFieldPoint(pointsPerPath, nearestPoint.CFrame, usedPoints)
                if clonePoint then
                    placeUnitAt(clone, clonePoint)
                end
            end
        else
            table.insert(remainingUnits, { unitId = data.unitId, unit = data.unit })
        end
    end

    for i, data in remainingUnits do
        local placed = false
        for attempt = 1, #pointsPerPath do
            local pathSlot = ((i - 1 + attempt - 1) % #pointsPerPath) + 1
            for _, point in pointsPerPath[pathSlot] do
                if usedPoints[pointKey(point.CFrame)] then
                    continue
                end
                placeUnitAt(data.unit, point)
                placed = true
                for _, clone in data.unit.Clones do
                    local clonePoint = gameClass:FindNearestFieldPoint(pointsPerPath, point.CFrame, usedPoints)
                    if clonePoint then
                        placeUnitAt(clone, clonePoint)
                    end
                end
                break
            end
            if placed then
                break
            end
        end
        if not placed then
            warn("Ran out of placement points for defense relocation")
            break
        end
    end

    for _, data in followUnits do
        moveFollowUnit(data.unit)
    end
end

function WaveNode.RestoreUnitsFromField(self: Class)
    if not self.storedUnitCFrames then
        return
    end

    local gameClass = self.GameClass
    if not gameClass or not next(gameClass) then
        return
    end

    for _, gamePlayer in gameClass.GamePlayers do
        for _, phantom in gamePlayer.GamePhantoms do
            phantom:Destroy()
        end
    end

    local followUnits = {}

    for _, gamePlayer in gameClass.GamePlayers do
        local toRelocate = {}
        for unitId, unit in gamePlayer.GameUnits do
            if not unit:IsActive() then
                continue
            end
            if getFollowUnit(unit) then
                table.insert(followUnits, { unitId = unitId, unit = unit })
                continue
            end

            local storedCF = self.storedUnitCFrames[unitId]
            if storedCF then
                unit:MoveToCFrame(storedCF, UNIT_SPEED, true, true, PAYLOAD_RESTORE_REASON)
            else
                table.insert(toRelocate, { unitId = unitId, unit = unit })
            end
        end
        for _, data in toRelocate do
            if not data.unit or not next(data.unit) or not data.unit:IsActive() then
                continue
            end
            local placed = self:TryPlaceOnPayload(data.unit, PAYLOAD_RESTORE_REASON)
            if not placed then
                gamePlayer:SellUnit(data.unitId)
            else
                for _, clone in data.unit.Clones do
                    if getFollowUnit(clone) then
                        continue
                    end
                    self:TryPlaceOnPayload(clone, PAYLOAD_RESTORE_REASON)
                end
            end
        end
    end

    for _, data in followUnits do
        moveFollowUnit(data.unit, PAYLOAD_RESTORE_REASON)
    end

    self.storedUnitCFrames = nil
end

function WaveNode.TryPlaceOnPayload(self: Class, unit: any, movementReason: string?): boolean
    local gameClass = self.GameClass
    local payload = gameClass.MapClass:GetPayload()
    if
        payload
        and UnitUtils:IsPlacementAllowed(unit:GetUnitName(), unit:GetCFrame(), {
            GameID = unit:GetGameID(),
            PlacementRoot = payload,
            IgnoreUnit = unit
        })
    then
        return true
    end

    local worldCF = gameClass:FindPayloadPlacementCFrame(unit:GetUnitName(), unit:GetGameID())
    if not worldCF then
        return false
    end
    return unit:MoveToCFrame(worldCF, UNIT_SPEED, true, true, movementReason)
end

return WaveNode
