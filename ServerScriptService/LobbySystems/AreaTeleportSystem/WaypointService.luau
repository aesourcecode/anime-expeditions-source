local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CustomWaypoints = require(ReplicatedStorage.Shared.CustomWaypoints)

-- Keep the request lifecycle separate from world queries so it can be exercised with
-- isolated player data.
export type Dependencies = {
    GetPlayerClass: (Player) -> any?,
    Capture: (any) -> (CustomWaypoints.Waypoint?, string?),
    Validate: (any, CustomWaypoints.Waypoint) -> (CFrame?, string?),
    FilterName: (Player, string) -> string?,
    Teleport: (any, CFrame) -> (),
    NewId: () -> string
}

local WaypointService = {}

function WaypointService.new(dependencies: Dependencies)
    local pending = {}
    local service = {}

    local function handle(playerClass, operation: string, value: unknown): (boolean, string)
        if operation ~= "Save" and operation ~= "Delete" and operation ~= "Teleport" and operation ~= "Favorite" then
            return false, "Unknown waypoint action."
        end
        if not playerClass:Debounce("CUSTOM_WAYPOINT_REQUEST", 0.5) then
            return false, "Please wait before doing that again!"
        end

        local waypoints = playerClass:Get({ "CustomWaypoints" }) or {}
        if operation == "Delete" then
            if type(value) ~= "string" or not waypoints[value] then
                return false, "That waypoint no longer exists."
            end
            local updated = table.clone(waypoints)
            updated[value] = nil
            playerClass:Set({ "CustomWaypoints" }, updated)
            return true, "Waypoint removed."
        end

        if operation == "Favorite" then
            local waypoint = type(value) == "string" and waypoints[value]
            if not waypoint then
                return false, "That waypoint no longer exists."
            end
            local updated = table.clone(waypoints)
            local record = table.clone(waypoint)
            record.FavoritedAt = if waypoint.FavoritedAt then nil else os.time()
            updated[value] = record
            playerClass:Set({ "CustomWaypoints" }, updated)
            return true, if record.FavoritedAt then "Waypoint favorited." else "Waypoint unfavorited."
        end

        if playerClass:IsInGame() or playerClass:IsInAFKChamber() then
            return false, "Waypoints are only available while exploring the lobby."
        end

        if operation == "Teleport" then
            local waypoint = type(value) == "string" and waypoints[value]
            if not waypoint then
                return false, "That waypoint no longer exists."
            end
            local destination, message = dependencies.Validate(playerClass, waypoint)
            if not destination then
                return false, message or "That destination is unavailable."
            end
            if not playerClass:Debounce("PLAYER_TELEPORT", 1) then
                return false, "Please wait before teleporting again!"
            end
            dependencies.Teleport(playerClass, destination)
            return true, "Teleported to your waypoint."
        end

        local name = CustomWaypoints.NormalizeName(value)
        if not name then
            return false, `Enter a name with 1–{CustomWaypoints.NameLimit} characters.`
        end
        if CustomWaypoints.Count(waypoints) >= CustomWaypoints.Limit then
            return false, `You can save up to {CustomWaypoints.Limit} waypoints. Remove one first.`
        end

        local waypoint, message = dependencies.Capture(playerClass)
        if not waypoint then
            return false, message or "You cannot save a waypoint here."
        end
        local filteredName = dependencies.FilterName(playerClass.Player, name)
        if not filteredName or not CustomWaypoints.NormalizeName(filteredName) then
            return false, "Unable to check that name. Please try again."
        end

        -- Filtering yields; recheck the session, access and capacity before committing.
        if dependencies.GetPlayerClass(playerClass.Player) ~= playerClass then
            return false, "Your player data is no longer available."
        end
        if playerClass:IsInGame() or playerClass:IsInAFKChamber() then
            return false, "Waypoints are only available while exploring the lobby."
        end
        local destination, validationMessage = dependencies.Validate(playerClass, waypoint)
        if not destination then
            return false, validationMessage or "That destination is unavailable."
        end
        waypoints = playerClass:Get({ "CustomWaypoints" }) or {}
        if CustomWaypoints.Count(waypoints) >= CustomWaypoints.Limit then
            return false, `You can save up to {CustomWaypoints.Limit} waypoints. Remove one first.`
        end
        local updated = table.clone(waypoints)
        waypoint.Name = filteredName
        updated[dependencies.NewId()] = waypoint
        playerClass:Set({ "CustomWaypoints" }, updated)
        return true, "Waypoint saved."
    end

    function service.Handle(player: Player, operation: unknown, value: unknown): (boolean, string)
        local playerClass = dependencies.GetPlayerClass(player)
        if not playerClass then
            return false, "Your player data is not ready yet."
        end
        if pending[playerClass] then
            return false, "Please wait for your previous waypoint action."
        end
        pending[playerClass] = true
        local ok, success, message = pcall(handle, playerClass, operation, value)
        pending[playerClass] = nil
        if not ok then
            warn(`Waypoint request failed: {success}`)
            return false, "Unable to complete that waypoint action. Please try again."
        end
        return success, message
    end

    return service
end

return WaypointService
