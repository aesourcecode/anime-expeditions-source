local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local Keys = require(Package.Keys)
local State = require(Package.State)
local peek = Fusion.peek

local Components = {
    AreaButton = require(script.Parent.AreaButton)
}

return function(scope: Fusion.Scope, props)
    local scope = Fusion.innerScope(scope, Fusion, State, Components)

    -- Waypoint Data
    local waypoint = scope:KeyOf(props.Waypoints, props.Waypoint)
    local area = scope:KeyOf(waypoint, "Area")
    local areaInfo = scope:KeyOf(Dependencies.Information.Areas.List, area)
    local displayName = scope:KeyOf(waypoint, "Name")
    local placeId = scope:KeyOf(waypoint, "PlaceId")
    local isOtherPlace = scope:Computed(function(use)
        return use(placeId) ~= game.PlaceId
    end)
    local isConfirming = scope:IsEqual(props.ConfirmingDelete, props.Waypoint)
    local areaStates = {
        Area = props.Waypoint,
        Info = areaInfo,
        DisplayName = displayName,
        Image = scope:KeyOf(areaInfo, "Image"),
        Gradient = Colors.Gradients.Areas,
        Description = scope:Computed(function(use)
            if use(isOtherPlace) then
                return "Saved in another place."
            end
            local info = use(areaInfo) or {}
            return `Near {info.DisplayName or use(area) or "the lobby"}`
        end)
    }

    -- Actions
    local function removeWaypoint(id: string)
        if peek(props.Busy) then
            return
        end
        if peek(isConfirming) then
            props.ConfirmingDelete:set(nil)
            props.OnDelete(id)
        else
            props.ConfirmingDelete:set(id)
        end
    end

    return scope:AreaButton({
        Name = "WaypointCard",
        Size = props.Size,
        LayoutOrder = props.LayoutOrder,
        AreaStates = areaStates,
        FavoriteTime = scope:KeyOf(waypoint, "FavoritedAt"),
        FavoriteLabel = "Waypoint",
        Disabled = scope:Or(props.Busy, isOtherPlace),
        ActionsDisabled = props.Busy,
        RemoveIcon = scope:Switch(isConfirming)({
            Default = Images.Icons_26px.Trash,
            [true] = Images.Icons_26px.Check
        }),
        RemoveTooltip = scope:Switch(isConfirming)({
            Default = "Remove Waypoint",
            [true] = "Confirm Removal"
        }),
        NameProperties = {
            Size = UDim2.fromScale(1, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            TextTruncate = Enum.TextTruncate.AtEnd,
            TextXAlignment = Enum.TextXAlignment.Left,
            RichText = false
        },

        [Keys.Tooltip] = scope:Computed(function(use)
            local name = use(displayName) or ""
            return name:gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;")
        end),
        OnTeleport = props.OnTeleport,
        OnFavorite = props.OnFavorite,
        OnRemove = removeWaypoint
    })
end
