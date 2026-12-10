--!strict
--[[

BoxQuery

Queries a zone's bounding volume hierarchy. Branch nodes inside a separate query space are
pruned by their replicated points, and every other node is checked against the zone's
world. Leaf hits are collected, optionally with the box that matched them.

--]]

const BVH = require("./BVH")
const UtilityFunctions = require("./UtilityFunctions")
const t = require("./t")

const ZONE_CHECK = t.interface({ QueryOptions = t.table, WorldRoot = t.any })

const BoxQuery = {}

function BoxQuery.query(zone: any, bvh: BVH.BoxNode, params: OverlapParams?): { any }
    assert(ZONE_CHECK(zone))
    assert(t.table(bvh))

    const querySpace = zone.QuerySpace
    const worldModel = zone.WorldRoot
    const result: { any } = {}

    BVH.traverseBVH(bvh, function(box)
        if (box.right or box.left) and querySpace ~= nil then
            return UtilityFunctions.areAnyItemPointsInBox(querySpace.dynamic.replicas, box.cframe, box.size)
        end

        const query = worldModel:GetPartBoundsInBox(box.cframe, (box.size :: any) :: Vector3, params)
        -- An empty node stops this branch.
        if #query == 0 then
            return false
        end
        -- A non-empty branch keeps descending.
        if box.right or box.left then
            return true
        end

        if zone.QueryOptions.AcceptMetadata then
            for _, item in query do
                table.insert(result, { item = item, metadata = { box = box } })
            end
        else
            table.move(query, 1, #query, #result + 1, result)
        end
        return false
    end)

    return result
end

return BoxQuery
