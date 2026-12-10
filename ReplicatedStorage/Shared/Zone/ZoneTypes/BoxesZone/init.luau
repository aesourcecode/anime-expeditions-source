--!optimize 2
--!strict

local main = script.Parent.Parent
local module = main.SimpleZone

local Types = require(main.Types)
local Zone = require(module)
local Geometry = require(main.Geometry)

local BoxQueryFunction = require(script.BoxQueryFunction)

local BVH = require(module.Utility.BVH)
local UtilityFunctions = require(module.Utility.UtilityFunctions)

local s_assert = UtilityFunctions.s_assert
local t_assert = UtilityFunctions.t_assert
local T_TYPES = UtilityFunctions.TTypes

type Box = BVH.Box
type BoxNode = BVH.BoxNode
type Volume = {
    bvh: BoxNode,
    boxes: { Box },
    leaves: { BoxNode }
}
type VolumeConsumer = { Volume: Volume }

@native
local function initializeVolume(boxes: { Box }): Volume
    local bvh = BVH.createBVH(boxes)
    local leaves: { BoxNode } = {}

    BVH.traverseBVH(bvh, function(box)
        if not box.left and not box.right then
            table.insert(leaves, box)
            return false
        end
        return true
    end)

    return {
        bvh = bvh,
        boxes = boxes,
        leaves = leaves
    }
end

local BoxesZone = {}

@native
function BoxesZone.UpdateVolume(self: VolumeConsumer, boxes: { Box })
    t_assert("boxes", boxes, T_TYPES.boxArray, "{Box}")

    local volume = self.Volume
    -- The inferred BVH intersections do not retain its concrete box/node contract.
    const updateBVH: (BoxNode, { Box }, { Box }) -> (boolean, BoxNode) = BVH.updateBVH :: any
    local success, updated = updateBVH(volume.bvh, volume.boxes, boxes)

    -- It means no changes could be made
    if not success then
        return
    end

    local leaves: { BoxNode } = {}

    BVH.traverseBVH(updated, function(box)
        if not box.left and not box.right then
            table.insert(leaves, box)
            return false
        end
        return true
    end)

    self.Volume = {
        bvh = updated,
        boxes = boxes,
        leaves = leaves
    }
end

@native
function BoxesZone.GetRandomPoint(self: VolumeConsumer): vector
    local leafNodes = self.Volume.leaves

    assert(#leafNodes > 0, "No leaf nodes found in BVH")

    local randomLeaf = leafNodes[math.random(1, #leafNodes)]
    local cframe = randomLeaf.cframe
    -- Roblox vectors expose Vector3 components; the host typedef separates the types.
    const size: Vector3 = randomLeaf.size :: any

    local randomX = math.random() * size.X - size.X / 2
    local randomY = math.random() * size.Y - size.Y / 2
    local randomZ = math.random() * size.Z - size.Z / 2

    local randomPoint = cframe:PointToWorldSpace(vector.create(randomX, randomY, randomZ))

    return randomPoint :: any
end

@native
function BoxesZone.IsPointWithinZone(self: VolumeConsumer, point: vector): (boolean, BoxNode?)
    t_assert("point", point, "vector")

    local bvh = self.Volume.bvh
    if not Geometry.isPointInBox(bvh.cframe, bvh.size, point) then
        return false, nil
    end
    local found = false
    local foundBox = nil

    BVH.traverseBVH(bvh, function(box, stop)
        if found then
            return false
        end
        if not Geometry.isPointInBox(box.cframe, box.size, point) then
            return false
        end
        if box.left or box.right then
            return true
        end
        found = true
        foundBox = box

        stop() -- Point is within a leaf node, no need to continue
        return false
    end)

    return found, foundBox
end

@native
function BoxesZone.IsBoxWithinZone(self: VolumeConsumer, cframe: CFrame, size: vector): (boolean, BoxNode?)
    t_assert("cframe", cframe, "CFrame")
    t_assert("size", size, "vector")

    local found = false
    local foundBox = nil

    local bvh = self.Volume.bvh
    if not Geometry.doBoxesIntersect(cframe, size, bvh.cframe, bvh.size) then
        return false, nil
    end

    BVH.traverseBVH(bvh, function(node, stop)
        if found then
            return false
        end
        if not Geometry.doBoxesIntersect(cframe, size, node.cframe, node.size) then
            return false
        end
        -- If it's an internal node, continue traversing
        if node.left or node.right then
            return true
        end

        -- Found a leaf node intersection
        found = true
        foundBox = node

        stop() -- Stop traversal
        return false
    end)

    return found, foundBox
end

@native
function BoxesZone.CombineWith(self: VolumeConsumer, other: VolumeConsumer & { read ZoneType: string })
    s_assert(other.ZoneType == "Boxes", "Can only merge Boxes zones with other Boxes zones.")
    local otherV = other.Volume

    local thisBoxes = self.Volume.boxes
    local mergedBoxes = table.move(otherV.boxes, 1, #otherV.boxes, #thisBoxes + 1, thisBoxes)

    -- Combining adds topology that the incremental updater cannot insert.
    self.Volume = initializeVolume(mergedBoxes)
end

-- Creates a <code>Zone</code> based on an array of bounding boxes utilizing a BVH
-- structure for optimal efficiency.
local function bz_new(boxes: { Box }, queryOp: Zone.QueryOptions?): Types.LessSimpleZone<BoxNode, { Box }>
    local volume = initializeVolume(boxes)

    -- The custom factory returns the base zone before these mixin fields are assigned.
    local zone = Zone.fromCustom(BoxQueryFunction, queryOp) :: Types.LessSimpleZone<BoxNode, { Box }>
    zone.UpdateVolume = BoxesZone.UpdateVolume
    zone.GetRandomPoint = BoxesZone.GetRandomPoint
    zone.IsPointWithinZone = BoxesZone.IsPointWithinZone
    zone.IsBoxWithinZone = BoxesZone.IsBoxWithinZone
    zone.CombineWith = BoxesZone.CombineWith

    zone.ZoneType = "Boxes"
    zone.Volume = volume

    return zone
end

return bz_new
