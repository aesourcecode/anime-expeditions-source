local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")

local UnitUtils = require(Shared:WaitForChild("UnitUtils"))
local Utils = require(Shared:WaitForChild("Utils"))

local Maid = require("@packages/Maid")
local ReplicaClient = require("@game/ReplicatedStorage/Shared/ReplicaClientBindings")

local function createZone(replica: ReplicaClient.Replica, zoneMaid: Maid.Class)
    local replicaData = replica.Data

    local zonePart = Instance.new("Part")
    zonePart.Parent = game.Workspace.CurrentCamera
    zonePart.Anchored = true
    zonePart.CanCollide = false
    zonePart.CanQuery = false
    zonePart.CanTouch = false
    zonePart.Transparency = 0.8
    zonePart.Material = Enum.Material.SmoothPlastic
    zonePart.Shape = Enum.PartType.Cylinder
    zoneMaid:Add(zonePart)

    -- Update Color
    zonePart.Color = replicaData.Color
    zoneMaid:Add(replica:OnSet({ "Color" }, function(newColor)
        zonePart.Color = newColor
    end))

    -- Update Size
    local function updateSize()
        local size = replicaData.Size
        local sizeMulti = replicaData.SizeMultiplier
        local finalSize = size * sizeMulti * 2
        zonePart.Size = Vector3.new(0.1, finalSize, finalSize)
    end
    updateSize()

    zoneMaid:Add(replica:OnSet({ "Size" }, function()
        updateSize()
    end))

    zoneMaid:Add(replica:OnSet({ "SizeMultiplier" }, function()
        updateSize()
    end))

    -- Update CFrame
    local origin = replicaData.CFrame
    local ignoreList = UnitUtils:GetRaycastIgnoreList()
    local groundPosition = Utils:GetPositionOnGround(origin.Position, nil, ignoreList)
    zonePart.CFrame = CFrame.new(groundPosition) * CFrame.Angles(0, 0, math.rad(90))

    zoneMaid:Add(replica:OnSet({ "CFrame" }, function(newCFrame)
        local ignoreList = UnitUtils:GetRaycastIgnoreList()
        local groundPosition = Utils:GetPositionOnGround(newCFrame.Position, nil, ignoreList)
        zonePart.CFrame = CFrame.new(groundPosition) * CFrame.Angles(0, 0, math.rad(90))
    end))

    return zonePart
end

ReplicaClient.OnNew("GameZone", function(replica: ReplicaClient.Replica)
    local replicaData = replica.Data
    local zoneMaid = Maid.new()

    if replicaData.Visualize then
        createZone(replica, zoneMaid)
    end

    replica:OnSet({ "Visualize" }, function(newValue)
        zoneMaid:Destroy()
        if not newValue then
            return
        end
        createZone(replica, zoneMaid)
    end)

    replica.Maid:Add(zoneMaid)
end)
