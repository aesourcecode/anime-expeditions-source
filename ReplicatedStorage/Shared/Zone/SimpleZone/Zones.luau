local RunService = game:GetService("RunService")

type QueryInfo = {
    QueryParams: OverlapParams | (zone: Zone) -> OverlapParams,
    QueryOptions: QueryOptions
}

local Zones = {
    ActiveZones = {},
    TotalZoneVolume = 0
}

function Zones.registerZone(zone: any, options: QueryInfo)
    Zones.ActiveZones[zone] = options
end

function Zones.deregisterZone(zone: any)
    Zones.ActiveZones[zone] = nil
end

RunService.PostSimulation:Connect(function(dt)
    for zone, params in Zones.ActiveZones do
        local queryOp = params.QueryOptions

        local now = os.clock()
        if now - zone.LastUpdate < queryOp.UpdateInterval then
            continue
        end
        zone.LastUpdate = now

        local onEnter = (queryOp.FireMode == "OnEnter" or queryOp.FireMode == "Both") and queryOp.FireMode ~= "None"
        local onExit = (queryOp.FireMode == "OnExit" or queryOp.FireMode == "Both") and queryOp.FireMode ~= "None"

        if queryOp.InSeperateQuerySpace then
            local worldModel: WorldRoot = zone.WorldRoot
            local querySpace = zone.QuerySpace
            if not querySpace then
                warn("a")
                return
            end
            local dynamic = querySpace.dynamic

            local cframes = table.create(#dynamic.replicas)

            for index, part in dynamic.index do
                cframes[index] = part.CFrame
            end
            worldModel:BulkMoveTo(dynamic.replicas, cframes, Enum.BulkMoveMode.FireCFrameChanged)
        end

        local overlapParams
        local queryParams = params.QueryParams

        if typeof(queryParams) == "function" then
            overlapParams = queryParams(zone)
        else
            overlapParams = queryParams
        end
        zone:Update(overlapParams, onEnter, onExit)
    end
end)

return Zones
