local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local HttpService = game:GetService("HttpService")
local TextService = game:GetService("TextService")
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")

local Nodes = require(ReplicatedStorage.Nodes)
local Information = require(ReplicatedStorage.Shared.Information)
local CustomWaypoints = require(ReplicatedStorage.Shared.CustomWaypoints)
local PlayerClasses = require(ServerStorage.Modules.PlayerClasses)
local WaypointService = require(script.Parent.WaypointService)
local Zones = workspace:WaitForChild("Zones")

local function canAccessArea(playerClass, areaName: string): (boolean, string?)
    local info = Information.Areas.List[areaName]
    if not info then
        return false, "This area is no longer available."
    end
    if info.RequiredLevel and (playerClass:GetPlayerLevel() or 0) < info.RequiredLevel then
        return false, `You must be level {info.RequiredLevel}+ to access this area.`
    end
    if info.TrustedOnly and not Information:IsTrusted(playerClass.Player) then
        return false, "This area is unavailable."
    end
    if info.RequiredRole and not Information:HasMinimumGroupRole(playerClass.Player, info.RequiredRole) then
        return false, "This area is unavailable."
    end
    if
        info.Type == "Expedition"
        and not RunService:IsStudio()
        and not Information:HasMinimumGroupRank(playerClass.Player, Information.RoleRanks.Expedition)
    then
        return false, "Expeditions are not available to you yet."
    end
    return true
end

local function hasGround(position: Vector3): boolean
    local excluded = {}
    for _, player in Players:GetPlayers() do
        if player.Character then
            table.insert(excluded, player.Character)
        end
    end
    local parameters = RaycastParams.new()
    parameters.FilterType = Enum.RaycastFilterType.Exclude
    parameters.FilterDescendantsInstances = excluded
    parameters.RespectCanCollide = true
    local result = workspace:Raycast(position, Vector3.new(0, -16, 0), parameters)
    return result ~= nil
        and result.Normal.Y >= 0.5
        and result.Material ~= Enum.Material.Water
        and (result.Instance:IsA("Terrain") or result.Instance.Anchored)
end

local function validateDestination(playerClass, waypoint: CustomWaypoints.Waypoint): (CFrame?, string?)
    if waypoint.PlaceId ~= game.PlaceId then
        return nil, "This waypoint belongs to a different place."
    end
    local destination = CustomWaypoints.GetCFrame(waypoint)
    local areaName = CustomWaypoints.Zones[waypoint.Zone]
    local zone = areaName and Zones:FindFirstChild(waypoint.Zone)
    if
        not destination
        or not zone
        or not zone:IsA("BasePart")
        or not CustomWaypoints.Contains(zone, destination.Position)
    then
        return nil, "This waypoint is outside the available lobby. Remove it and save a new one."
    end
    for _, checkArea in { areaName, waypoint.Area } do
        local allowed, message = canAccessArea(playerClass, checkArea)
        if not allowed then
            return nil, message
        end
    end
    local character = playerClass.Player.Character
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    if not humanoid or humanoid.Health <= 0 or not character.PrimaryPart then
        return nil, "Wait for your character to respawn."
    end
    if humanoid.SeatPart then
        return nil, "Stand up before using a waypoint."
    end
    if not hasGround(destination.Position) then
        return nil, "This spot no longer has safe ground. Remove it and save a new waypoint."
    end
    return destination
end

local service = WaypointService.new({
    GetPlayerClass = function(player)
        return PlayerClasses[player]
    end,
    Capture = function(playerClass)
        local character = playerClass.Player.Character
        local humanoid = character and character:FindFirstChildOfClass("Humanoid")
        if not humanoid or humanoid.Health <= 0 or not character.PrimaryPart then
            return nil, "Wait for your character to respawn."
        end
        if humanoid.FloorMaterial == Enum.Material.Air or humanoid.SeatPart then
            return nil, "Stand on solid ground before saving a waypoint."
        end
        local pivot = character:GetPivot()
        local _, yaw = pivot:ToOrientation()
        for zoneName, defaultArea in CustomWaypoints.Zones do
            local zone = Zones:FindFirstChild(zoneName)
            if not zone or not zone:IsA("BasePart") or not CustomWaypoints.Contains(zone, pivot.Position) then
                continue
            end
            local nearestArea, nearestDistance = defaultArea, math.huge
            for areaName, info in Information.Areas.List do
                if not info.CFrame or not CustomWaypoints.Contains(zone, info.CFrame.Position) then
                    continue
                end
                local distance = (info.CFrame.Position - pivot.Position).Magnitude
                if distance < nearestDistance then
                    nearestArea, nearestDistance = areaName, distance
                end
            end
            local waypoint = {
                Name = "",
                PlaceId = game.PlaceId,
                Position = { pivot.X, pivot.Y, pivot.Z },
                Yaw = yaw,
                Zone = zoneName,
                Area = nearestArea,
                CreatedAt = os.time()
            }
            local destination, message = validateDestination(playerClass, waypoint)
            if not destination then
                return nil, message
            end
            return waypoint
        end
        return nil, "Save waypoints while exploring the lobby."
    end,
    Validate = validateDestination,
    FilterName = function(player, name)
        local result = TextService:FilterStringAsync(name, player.UserId, Enum.TextFilterContext.PrivateChat)
        return result:GetNonChatStringForUserAsync(player.UserId)
    end,
    Teleport = function(playerClass, destination)
        playerClass:TeleportCFrame(destination, { CloseAllMenus = true })
    end,
    NewId = function()
        return HttpService:GenerateGUID(false)
    end
})

Nodes.CUSTOM_WAYPOINT_ACTION:Connect(function(player: Player, requestId: unknown, operation: unknown, value: unknown)
    if type(requestId) ~= "string" or #requestId > 64 then
        return
    end
    local success, message = service.Handle(player, operation, value)
    if player.Parent == Players then
        Nodes.CUSTOM_WAYPOINT_RESULT:FireClient(player, requestId, success, message)
    end
end)
