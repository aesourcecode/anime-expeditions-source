--!optimize 2
--!strict

local main = script.Parent.Parent
local module = main.SimpleZone

local Types = require(main.Types)
local Zone = require(module)
local Geometry = require(main.Geometry)

local PartQueryFunction = require(script.Parent.PartsZone.PartQueryFunction)

local BVH = require(module.Utility.BVH)
local UtilityFunctions = require(module.Utility.UtilityFunctions)

local s_assert = UtilityFunctions.s_assert
local t_assert = UtilityFunctions.t_assert
local T_TYPES = UtilityFunctions.TTypes

local RANDOM_POINT_DIMENSION = 3

type Box = BVH.Box
type Tetrahedron = { bound: { CFrame | vector }, t: { vector } }
-- The generator's array is wrapped in place, so it contains both shapes while building.
type Tetrahedrons = { { vector } | Tetrahedron }
type Volume = {
    parts: { BasePart },
    points: { Vector3 },
    tetrahedrons: Tetrahedrons,
    boxes: { Box },
    bvh: BVH.BoxNode
}
type VolumeConsumer = { Volume: Volume }
-- Keep the BVH's concrete contract at its inferred recursive-function boundary.
const updateBVH = (BVH.updateBVH :: unknown) :: (BVH.BoxNode, { Box }, { Box }) -> (boolean, BVH.BoxNode)
const generateTetrahedrons = (Geometry.generateTetrahedrons :: unknown) :: ({ vector }) -> Tetrahedrons

@native
local function getGeometry(parts: { BasePart }, vertices: { Vector3 }): ({ Box }, Tetrahedrons)
    local geometryVertices: { vector } = {}
    for i, point in vertices do
        geometryVertices[i] = vector.create(point.X, point.Y, point.Z)
    end
    local tetrahedrons = generateTetrahedrons(geometryVertices)
    local boxes: { Box } = {}

    for _, part in parts do
        local size = part.Size
        table.insert(boxes, {
            cframe = part.CFrame,
            -- BVH updates read engine-vector Magnitude; retain that scalar
            -- representation.
            size = (size :: unknown) :: vector,
            part = part
        })
    end
    for i, entry in tetrahedrons do
        local tetra = entry :: { vector }
        tetrahedrons[i] = { t = tetra, bound = { Geometry.getBoundingBox(tetra) } }
    end

    return boxes, tetrahedrons
end

@native
local function getVolume(parts: { BasePart }, vertices: { Vector3 }): Volume
    local boxes, tetrahedrons = getGeometry(parts, vertices)
    local bvh = BVH.createBVH(boxes)

    return {
        parts = parts,
        points = vertices,
        tetrahedrons = tetrahedrons,
        boxes = boxes,
        bvh = bvh
    }
end

local BasePartsVertexZone = {}

@native
function BasePartsVertexZone.UpdateVolume(self: VolumeConsumer, parts: { BasePart }, vertices: { Vector3 })
    t_assert("parts", parts, T_TYPES.partArray, "{BasePart}")

    local boxes, tetrahedrons = getGeometry(parts, vertices)
    local volume = self.Volume
    local success, updated = updateBVH(volume.bvh, volume.boxes, boxes)

    if not success then
        return
    end

    self.Volume = {
        parts = parts,
        points = vertices,
        tetrahedrons = tetrahedrons,
        boxes = boxes,
        bvh = updated
    }
end

@native
function BasePartsVertexZone.GetRandomPoint(self: VolumeConsumer): vector
    local tetrahedrons = self.Volume.tetrahedrons
    local tetra = tetrahedrons[math.random(1, #tetrahedrons)] :: Tetrahedron

    return Geometry.getRandomPointInSimplex(RANDOM_POINT_DIMENSION, tetra.t)
end

@native
function BasePartsVertexZone.IsPointWithinZone(self: VolumeConsumer, point: vector): (boolean, ...Tetrahedron)
    t_assert("point", point, "vector")

    for _, entry in self.Volume.tetrahedrons do
        local tetra = entry :: Tetrahedron
        local bound = tetra.bound
        local cf, size = bound[1] :: CFrame, bound[2] :: vector

        local halfSize = size / 2
        local localPoint = cf:PointToObjectSpace(Vector3.new(point.x, point.y, point.z))

        local withinX = math.abs(localPoint.X) <= halfSize.x
        local withinY = math.abs(localPoint.Y) <= halfSize.y
        local withinZ = math.abs(localPoint.Z) <= halfSize.z

        if not (withinX and withinY and withinZ) then
            return false
        end
        local points = tetra.t
        if not Geometry.isPointInTetrahedron(point, points[1], points[2], points[3], points[4]) then
            continue
        end

        return true, tetra
    end
    return false
end

@native
function BasePartsVertexZone.IsBoxWithinZone(_self: VolumeConsumer, cframe: CFrame, size: vector)
    t_assert("cframe", cframe, "CFrame")
    t_assert("size", size, "vector")

    error("BasePartsVertexZone:IsBoxWithinZone() is not implemented yet.")
    return false, nil
end

@native
function BasePartsVertexZone.CombineWith(
    self: VolumeConsumer & { UpdateVolume: (VolumeConsumer, { BasePart }, { Vector3 }) -> () },
    other: VolumeConsumer & { read ZoneType: string }
)
    s_assert(other.ZoneType == "BasePartsVertex", "Can only merge Boxes zones with other Boxes zones.")
    local otherV = other.Volume

    local thisparts = self.Volume.parts
    local thisPoints = self.Volume.points
    local mergedParts = table.move(otherV.parts, 1, #otherV.parts, #thisparts + 1, thisparts)
    local mergedPoints = table.move(otherV.points, 1, #otherV.points, #thisPoints + 1, thisPoints)

    self:UpdateVolume(mergedParts, mergedPoints)
end

-- Creates a new <code>Zone</code> using an array of BaseParts and vertices defining the
-- bounds of each one.
local function bvz_new(parts: { BasePart }, vertices: { Vector3 }, queryOp: Zone.QueryOptions?)
    local volume = getVolume(parts, vertices)

    local zone =
        Zone.fromCustom(PartQueryFunction, queryOp) :: Types.LessSimpleZone<Tetrahedron, ({ BasePart }, { Vector3 })>
    zone.UpdateVolume = BasePartsVertexZone.UpdateVolume
    zone.GetRandomPoint = BasePartsVertexZone.GetRandomPoint
    zone.IsPointWithinZone = BasePartsVertexZone.IsPointWithinZone
    zone.IsBoxWithinZone = BasePartsVertexZone.IsBoxWithinZone
    zone.CombineWith = BasePartsVertexZone.CombineWith

    zone.ZoneType = "BasePartsVertex"
    zone.Volume = volume

    return zone
end

return bvz_new
