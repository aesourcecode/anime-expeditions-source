--!optimize 2
--!strict

local main = script.Parent.Parent.Parent

local module = main.SimpleZone

local Zone = require(module)
local BVH = require(module.Utility.BVH)
local UtilityFunctions = require(module.Utility.UtilityFunctions)

local areAnyItemPointsInBox = UtilityFunctions.areAnyItemPointsInBox

type QueryReceiver = {
    QueryOptions: Zone.QueryOptions,
    QuerySpace: Zone.QuerySpace?,
    Volume: { bvh: BVH.BoxNode },
    WorldRoot: WorldRoot
}
type QueryResult = BasePart | { item: BasePart, metadata: { box: BVH.BoxNode } }

return function(self: QueryReceiver, params: OverlapParams?): { QueryResult }
    local _queryOp = self.QueryOptions
    local querySpace = self.QuerySpace
    local worldModel = self.WorldRoot
    local result: { QueryResult } = {}

    BVH.traverseBVH(self.Volume.bvh, function(box)
        if (box.right or box.left) and querySpace ~= nil then
            return areAnyItemPointsInBox(querySpace.dynamic.replicas, box.cframe, box.size)
        end

        local size = box.size
        local query = worldModel:GetPartBoundsInBox(box.cframe, Vector3.new(size.x, size.y, size.z), params)
        -- Is empty, don't continue
        if #query == 0 then
            return false
        end
        -- Is not a leaf node, but isnt empty, so should contiune
        if box.right or box.left then
            return true
        end

        -- Is leaf node
        if self.QueryOptions.AcceptMetadata then
            for _, item in query do
                table.insert(result, { item = item, metadata = { box = box } })
            end
        else
            for _, item in query do
                table.insert(result, item)
            end
        end

        return false
    end)

    return result
end
