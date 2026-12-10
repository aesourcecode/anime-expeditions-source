--!optimize 2
--!strict

local main = script.Parent.Parent
local module = main.SimpleZone

local Types = require(main.Types)
local Zone = require(module)
local Geometry = require(main.Geometry)

local PartQueryFunction = require(script.PartQueryFunction)

local BVH = require(module.Utility.BVH)
local UtilityFunctions = require(module.Utility.UtilityFunctions)

local s_assert = UtilityFunctions.s_assert
local t_assert = UtilityFunctions.t_assert
local T_TYPES = UtilityFunctions.TTypes

const Vertices = (Geometry.Vertices :: unknown) :: { [string]: (Part) -> { Vector3 } }
local RANDOM_POINT_DIMENSION = 3

type Box = BVH.Box
type Volume = {
    partToPointIndex: { Part },
    points: { { Vector3 } },
    boxes: { Box },
    parts: { Part },
    bvh: BVH.BoxNode
}
type VolumeConsumer = { Volume: Volume }
const updateBVH = (BVH.updateBVH :: unknown) :: (BVH.BoxNode, { Box }, { Box }) -> (boolean, BVH.BoxNode)

@native
local function getGeometry(parts: { Part }): ({ Box }, { { Vector3 } }, { Part })
    local engineBoxes, points, partToPointIndex = Geometry.getBoxesVerticesForParts(Vertices, parts)
    local boxes: { Box } = {}
    for i, box in engineBoxes do
        local size = box.size
        boxes[i] = {
            cframe = box.cframe,
            -- BVH updates read engine-vector Magnitude; retain that scalar
            -- representation.
            size = (size :: unknown) :: vector,
            part = box.part
        }
    end
    return boxes, points, partToPointIndex
end

@native
local function getVolume(parts: { Part }): Volume
    local boxes, points, partToPointIndex = getGeometry(parts)
    local bvh = BVH.createBVH(boxes)

    return {
        partToPointIndex = partToPointIndex,
        points = points,
        boxes = boxes,
        parts = parts,
        bvh = bvh
    }
end

local PartsZone = {}

@native
function PartsZone.UpdateVolume(self: VolumeConsumer, parts: { Part })
    t_assert("parts", parts, T_TYPES.partArray, "{Part}")

    local boxes, points, partToPointIndex = getGeometry(parts)

    local volume = self.Volume
    local success, updated = updateBVH(volume.bvh, volume.boxes, boxes)

    if not success then
        return
    end

    self.Volume = {
        partToPointIndex = partToPointIndex,
        points = points,
        boxes = boxes,
        parts = parts,
        bvh = updated
    }
end

@native
function PartsZone.GetRandomPoint(self: VolumeConsumer): vector
    local points = self.Volume.points

    local randomvgroup = points[math.random(1, #points)]

    local geometryVertices: { vector } = {}
    for i, point in randomvgroup do
        geometryVertices[i] = vector.create(point.X, point.Y, point.Z)
    end
    return Geometry.getRandomPointInSimplex(RANDOM_POINT_DIMENSION, geometryVertices)
end

@native
function PartsZone.IsPointWithinZone(self: VolumeConsumer, point: vector): (boolean, ...Part?)
    t_assert("point", point, "vector")

    local bvh = self.Volume.bvh

    if not Geometry.isPointInBox(bvh.cframe, bvh.size, point) then
        return false
    end

    local isPointWithinZone = false
    local part: Part? = nil

    BVH.traverseBVH(bvh, function(box, stop)
        if isPointWithinZone then
            return false
        end
        if not Geometry.isPointInBox(box.cframe, box.size, point) then
            return false
        end
        -- If not yet at a leaf node, keep going
        if box.left or box.right then
            return true
        end
        assert(box.part ~= nil and box.part:IsA("Part"), "invalid part type, expected Part")

        -- Is a leaf node
        if not Geometry.isPointInShape(point, box.part) then
            return false
        end

        isPointWithinZone = true
        part = box.part
        stop()
        return false
    end)
    return isPointWithinZone, part
end

@native
function PartsZone.IsBoxWithinZone(self: VolumeConsumer, cframe: CFrame, size: vector): (boolean, ...Part?)
    t_assert("cframe", cframe, "CFrame")
    t_assert("size", size, "vector")

    local bvh = self.Volume.bvh
    if not Geometry.doBoxesIntersect(cframe, size, bvh.cframe, bvh.size) then
        return false
    end

    local isPointWithinZone = false
    local part: Part? = nil

    BVH.traverseBVH(bvh, function(box, stop)
        if isPointWithinZone then
            return false
        end
        if not Geometry.doBoxesIntersect(cframe, size, box.cframe, box.size) then
            return false
        end
        -- If not yet at a leaf node, keep going
        if box.left or box.right then
            return true
        end
        assert(box.part ~= nil and box.part:IsA("Part"), "invalid part type, expected Part")
        -- Is a leaf node
        if not Geometry.isBoxInShape(cframe, size, box.part) then
            return false
        end

        isPointWithinZone = true
        part = box.part
        stop()
        return false
    end)
    return isPointWithinZone, part
end

@native
function PartsZone.CombineWith(
    self: VolumeConsumer & { UpdateVolume: (VolumeConsumer, { Part }) -> () },
    other: VolumeConsumer & { read ZoneType: string }
)
    s_assert(other.ZoneType == "Parts", "Can only merge Boxes zones with other Boxes zones.")
    local otherV = other.Volume

    local thisParts = self.Volume.parts
    local mergedParts = table.move(otherV.parts, 1, #otherV.parts, #thisParts + 1, thisParts)

    self:UpdateVolume(mergedParts)
end

-- Creates a new <code>Zone</code> based on an array of Parts.
local function pz_new(parts: { Part }, queryOp: Zone.QueryOptions?)
    local volume = getVolume(parts)

    local zone = Zone.fromCustom(PartQueryFunction, queryOp) :: Types.LessSimpleZone<Part, { Part }>
    zone.UpdateVolume = PartsZone.UpdateVolume
    zone.GetRandomPoint = PartsZone.GetRandomPoint
    zone.IsPointWithinZone = PartsZone.IsPointWithinZone
    zone.IsBoxWithinZone = PartsZone.IsBoxWithinZone
    zone.CombineWith = PartsZone.CombineWith

    zone.ZoneType = "Parts"
    zone.Volume = volume

    return zone
end

return pz_new
