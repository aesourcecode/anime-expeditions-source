local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Shared = ReplicatedStorage:WaitForChild("Shared")

local GeneralUtils = require(Shared:WaitForChild("Utils"))
local MaidClass = require("@packages/Maid")
local Types = require(Shared:WaitForChild("Types"))
local UnitUtils = require(Shared:WaitForChild("UnitUtils"))

local loadedUnits = {}
local buildingMaid = MaidClass.new()
local activeReplica = nil

local function getArea(): {}
    return {
        CFrame = CFrame.new(9897.301, 2.377, -59.299),
        Size = Vector3.new(18.669, 0.267, 18.422)
    }
end

local function getCFrameWithinArea(area: {}): CFrame
    local radius = math.min(area.Size.X, area.Size.Z) * 0.5

    local theta = math.random() * math.pi * 2
    local r = math.sqrt(math.random()) * radius

    local x = math.cos(theta) * r
    local z = math.sin(theta) * r

    local worldPosition = area.CFrame:PointToWorldSpace(Vector3.new(x, 0, z))
    return CFrame.new(worldPosition) * CFrame.Angles(0, math.rad(math.random(-360, 360)), 0)
end

local actions = {
    [1] = function(unitName: string, unitModel: Model, maid: MaidClass.Class) -- push up
        local newTrack = GeneralUtils:PlayAnimation(unitModel, script.PushUp, Enum.AnimationPriority.Action4)
        newTrack.Looped = true
        task.wait(3)
        newTrack.Looped = false
        newTrack.Stopped:Wait()
    end,

    [2] = function(unitName: string, unitModel: Model, maid: MaidClass.Class)
        local area = getArea()
        local targetCFrame = getCFrameWithinArea(area)
        local boundingBoxSize = UnitUtils:GetUnitBoundingBoxSize(unitName, unitModel)
        targetCFrame = targetCFrame + Vector3.new(0, boundingBoxSize.Y / 2, 0)

        local startCFrame = unitModel:GetPivot()
        local progress = 0
        local speed = 0.5
        local connection

        local animations = unitModel:FindFirstChild("Animations")
        local walkAnimation = animations and animations:FindFirstChild("Walk") or script.WalkAnim
        local animation = walkAnimation

        local newTrack = GeneralUtils:PlayAnimation(unitModel, animation, Enum.AnimationPriority.Action4)
        maid:Add(newTrack)

        connection = RunService.RenderStepped:Connect(function(dt)
            progress += dt * speed

            if progress >= 1 then
                connection:Disconnect()
                connection = nil

                newTrack:Stop()
                newTrack:Destroy()
                return
            end

            local alpha = math.clamp(progress, 0, 1)
            local rawCFrame = startCFrame:Lerp(targetCFrame, alpha)

            local rotation = CFrame.lookAt(startCFrame.Position, targetCFrame.Position)
            local goalCFrame = CFrame.new(rawCFrame.Position) * CFrame.Angles(rotation:ToEulerAnglesXYZ())
            unitModel:PivotTo(goalCFrame)
        end)

        maid:Add(connection)
    end
}

local function unloadUnit(unitId: string)
    if not loadedUnits[unitId] then
        return
    end
    loadedUnits[unitId]:Destroy()
    loadedUnits[unitId] = nil
end

local function loadUnit(unitId: string, unitData: Types.UnitData)
    if loadedUnits[unitId] then
        return
    end

    local newMaid = MaidClass.new()
    loadedUnits[unitId] = newMaid

    local unitName = unitData.Asset
    local unitModel = UnitUtils:BuildUnitClient(unitName, unitData)
    unitModel.Parent = game.Workspace.CurrentCamera
    newMaid:Add(unitModel)

    local area = getArea()
    local newCFrame = getCFrameWithinArea(area)
    local boundingBoxSize = UnitUtils:GetUnitBoundingBoxSize(unitName, unitModel)
    unitModel:PivotTo(newCFrame + Vector3.new(0, boundingBoxSize.Y / 2, 0))

    local animation = unitModel.Animations.Idle
    GeneralUtils:PlayAnimation(unitModel, animation, Enum.AnimationPriority.Action)

    newMaid:Add(task.spawn(function()
        while loadedUnits[unitId] do
            task.wait(math.random(5, 15))
            actions[math.random(1, #actions)](unitName, unitModel, newMaid)
        end
    end))
end

local function updateUnits(units: { [Types.UnitID]: Types.UnitData })
    for unitId, unitModel in loadedUnits do
        if units[unitId] then
            continue
        end
        unloadUnit(unitId)
    end

    for unitId, unitData in units do
        task.spawn(loadUnit, unitId, unitData)
    end
end

local function disableUnits()
    for unitId in loadedUnits do
        unloadUnit(unitId)
    end
end

local function getUnitsData(replica)
    local replicaData = replica.Data or {}
    local expeditionData = replicaData.ExpeditionData or {}
    local buildingsData = expeditionData.Buildings or {}
    local trainingGroundsData = buildingsData.TrainingGrounds or {}
    local trainingUnits = trainingGroundsData.Units or {}

    local output = {}

    for unitId in trainingUnits do
        output[unitId] = replica.Data.UnitData[unitId]
    end

    return output
end

local TrainingGrounds = {}

function TrainingGrounds.OnToggle(isVisible: boolean, buildingModel: Model, buildingData: { any }, replica)
    if isVisible then
        if activeReplica == replica then
            updateUnits(getUnitsData(replica))
            return
        end

        buildingMaid:DoCleaning()
        activeReplica = replica
        buildingMaid:Add(replica:OnChange(function(_, path: { string })
            local replicaPath = { "ExpeditionData", "Buildings", "TrainingGrounds", "Units" }
            for index, value in replicaPath do
                if not path[index] or path[index] ~= value then
                    return
                end
            end
            updateUnits(getUnitsData(replica))
        end))

        updateUnits(getUnitsData(replica))

        buildingMaid:Add(function()
            activeReplica = nil
            disableUnits()
            table.clear(loadedUnits)
        end)
    else
        buildingMaid:DoCleaning()
    end
end

return TrainingGrounds

-- return function(replica: ReplicaClient.Replica) local replicaPath = {"ExpeditionData",
-- "Buildings", "TrainingGrounds", "Units"} local player = game.Players.LocalPlayer

--  replica:OnChange(function(_, path: { string }, newValue, oldValue) for index, value in
--  replicaPath do if not path[index] or path[index] ~= value then return end end

--      local newData = getUnitsData(replica)
--      updateUnits(newData)
--  end)

--  local newData = getUnitsData(replica) updateUnits(newData)

--  replica.Maid:Add(function() for k, v in loadedUnits do v:Destroy() end
--  table.clear(loadedUnits) end) end
