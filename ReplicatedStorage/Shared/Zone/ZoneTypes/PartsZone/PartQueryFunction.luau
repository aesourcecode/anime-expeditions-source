--!optimize 2
--!strict

local main = script.Parent.Parent.Parent

local module = main.SimpleZone

local Zone = require(module)
local BVH = require(module.Utility.BVH)
local UtilityFunctions = require(module.Utility.UtilityFunctions)

local areAnyItemPointsInBox = UtilityFunctions.areAnyItemPointsInBox

local PartQueryJumpTable: { [string]: (_: WorldRoot, _: BasePart, _: OverlapParams?) -> { BasePart } } = {
    Block = function(worldModel, part, params)
        return worldModel:GetPartBoundsInBox(part.CFrame, part.Size, params)
    end,
    Ball = function(worldModel, part, params)
        return worldModel:GetPartBoundsInRadius(part.Position, part.ExtentsSize.Y, params)
    end
}

type QueryReceiver = {
    QueryOptions: Zone.QueryOptions,
    QuerySpace: Zone.QuerySpace?,
    Volume: { bvh: BVH.BoxNode },
    WorldRoot: WorldRoot
}
type QueryResult = BasePart | { item: BasePart, metadata: { part: BasePart } }

return function(self: QueryReceiver, params: OverlapParams?): { QueryResult }
    local querySpace = self.QuerySpace
    local queryOp = self.QueryOptions
    local worldModel = self.WorldRoot
    local result: { QueryResult } = {}

    local zonePlace = if querySpace ~= nil then (queryOp.Static and querySpace.static or querySpace.dynamic) else nil

    BVH.traverseBVH(self.Volume.bvh, function(box)
        local blockQuery = nil
        if not box.part then
            if querySpace then
                return areAnyItemPointsInBox(querySpace.dynamic.replicas, box.cframe, box.size)
            else
                local size = box.size
                blockQuery = worldModel:GetPartBoundsInBox(box.cframe, Vector3.new(size.x, size.y, size.z), params)
                return #blockQuery > 0
            end
        end

        local query
        local part = box.part

        if part:IsA("Part") then
            if part.Shape == Enum.PartType.Block and blockQuery then
                query = blockQuery
            else
                local fn = PartQueryJumpTable[part.Shape.Name]
                query = fn and fn(worldModel, part, params) or worldModel:GetPartsInPart(part, params)
            end
        else
            query = worldModel:GetPartsInPart(part, params)
        end

        if #query == 0 then
            return false
        end

        -- Is leaf node
        if queryOp.AcceptMetadata then
            local metadataPart = box.part
            if queryOp.InSeperateQuerySpace and zonePlace then
                local index = table.find(zonePlace.replicas, box.part)
                if index then
                    metadataPart = zonePlace.index[index]
                end
            end

            for _, item in query do
                table.insert(result, { item = item, metadata = { part = metadataPart } })
            end
        else
            for _, item in query do
                table.insert(result, item)
            end
        end

        return false -- Stop traversing this branch
    end)

    return result
end
