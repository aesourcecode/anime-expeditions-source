local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Maid = require("@packages/Maid")
local ReplicaClient = require("@game/ReplicatedStorage/Shared/ReplicaClientBindings")

local Assets = ReplicatedStorage:WaitForChild("Assets")
local VisualEffects = Assets:WaitForChild("VisualEffects")
local UnitEffects = VisualEffects:WaitForChild("UnitEffects")

local Utils = require(Shared:WaitForChild("Utils"))

local function findLines(waypoints: { [number]: Vector3 }, startPosition: Vector3, endPosition: Vector3)
    local lines = {}

    local startIndex = Utils:FindClosestSegment(waypoints, startPosition)
    local endIndex = Utils:FindClosestSegment(waypoints, endPosition)

    if startIndex > endIndex then
        startIndex, endIndex = endIndex, startIndex
        startPosition, endPosition = endPosition, startPosition
    end

    table.insert(lines, {
        Start = startPosition,
        End = waypoints[startIndex + 1],
        Length = Utils:GetMagnitude(startPosition, waypoints[startIndex + 1])
    })

    for i = startIndex + 1, endIndex - 1 do
        local current = waypoints[i]
        local next = waypoints[i + 1]
        if not next then
            break
        end

        table.insert(lines, {
            Start = current,
            End = next,
            Length = Utils:GetMagnitude(current, next)
        })
    end

    table.insert(lines, {
        Start = waypoints[endIndex],
        End = endPosition,
        Length = Utils:GetMagnitude(waypoints[endIndex], endPosition)
    })

    return lines
end

local function getTextureLength(length: number)
    local baseLength = 0.35
    local baseDistance = 7.78
    return (length / baseDistance) * baseLength
end

local function createLink(
    waypoints: { [number]: Vector3 },
    startPosition: Vector3,
    endPosition: Vector3,
    maid: Maid.Class
)
    local lines = findLines(waypoints, startPosition, endPosition)

    for _, lineData in lines do
        local beamPart = UnitEffects.JudarLightningBeam:Clone()
        beamPart.Parent = workspace.CurrentCamera

        beamPart.CFrame = CFrame.new(lineData.Start)
        beamPart.BeamStart.WorldPosition = lineData.Start
        beamPart.BeamEnd.WorldPosition = lineData.End

        local textureLenght = getTextureLength(lineData.Length)
        beamPart.Beam1.TextureLength = textureLenght
        beamPart.Beam2.TextureLength = textureLenght

        maid:Add(beamPart)
    end
end

return function(unitModel: Model, replica: ReplicaClient.Replica)
    local replicaData = replica.Data
    local maid = Maid.new()

    replica.OnClientEvent:Connect(function(...)
        local args = { ... }
        if args[1] ~= "JudarBeam" then
            return
        end

        maid:Destroy()
        if not Utils:CanDisplayUnitEffect(replica) then
            return
        end
        if not args[2] then
            return
        end

        local waypoints = args[2]
        local startPosition = args[3]
        local endPosition = args[4]
        createLink(waypoints, startPosition, endPosition, maid)
    end)

    replica.Maid:Add(maid)
end
