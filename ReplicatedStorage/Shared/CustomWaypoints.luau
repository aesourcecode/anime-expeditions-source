local CustomWaypoints = {}

CustomWaypoints.Limit = 8
CustomWaypoints.NameLimit = 24
CustomWaypoints.Zones = {
    LobbyZone = "Spawn",
    ExpeditionLobbyZone = "Expedition"
}

export type Waypoint = {
    Name: string,
    PlaceId: number,
    Position: { number },
    Yaw: number,
    Zone: string,
    Area: string,
    CreatedAt: number,
    FavoritedAt: number?
}
export type Waypoints = { [string]: Waypoint }

function CustomWaypoints.NormalizeName(value: unknown): string?
    if type(value) ~= "string" or #value > CustomWaypoints.NameLimit * 4 then
        return
    end
    if value:find("%c") then
        return
    end
    local name = value:match("^%s*(.-)%s*$")
    local length = utf8.len(name)
    if not length or length == 0 or length > CustomWaypoints.NameLimit then
        return
    end
    return name
end

function CustomWaypoints.Count(waypoints: Waypoints?): number
    local count = 0
    for _ in waypoints or {} do
        count += 1
    end
    return count
end

function CustomWaypoints.IsFinite(value: unknown): boolean
    return type(value) == "number" and value == value and math.abs(value) < math.huge
end

function CustomWaypoints.GetCFrame(waypoint: Waypoint): CFrame?
    if type(waypoint) ~= "table" or type(waypoint.Position) ~= "table" then
        return
    end
    if not CustomWaypoints.IsFinite(waypoint.Yaw) then
        return
    end
    for index = 1, 3 do
        if not CustomWaypoints.IsFinite(waypoint.Position[index]) then
            return
        end
    end
    return CFrame.new(waypoint.Position[1], waypoint.Position[2], waypoint.Position[3])
        * CFrame.fromOrientation(0, waypoint.Yaw, 0)
end

function CustomWaypoints.Contains(zone: BasePart, position: Vector3): boolean
    local offset = zone.CFrame:PointToObjectSpace(position)
    local halfSize = zone.Size / 2
    return math.abs(offset.X) <= halfSize.X and math.abs(offset.Y) <= halfSize.Y and math.abs(offset.Z) <= halfSize.Z
end

return CustomWaypoints
