local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Package = script:FindFirstAncestor("FusionPackage")
local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Rules = require(ReplicatedStorage.Shared.CustomWaypoints)
local State = require(Package.State)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local peek = Fusion.peek

local Components = {
    Areas = require(Package.Components.Menu.Areas),
    Block = require(Package.Components.Base.Block),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel)
}

return function(target, parentScope: Fusion.Scope)
    local scope = if parentScope
        then Fusion.innerScope(parentScope, Fusion, State, Components)
        else Fusion.scoped(Fusion, State, Components)
    local waypoints = scope:Value({})
    local favorites = scope:Value({ Spawn = 1 })
    local name = scope:Value("")
    local status = scope:Value("")
    local visible = scope:Value(true)
    local hostSize = scope:Value(Vector2.new(1280, 900))
    local nextId = 0
    local deviceScale = scope:Computed(function(use)
        local size = use(hostSize)
        return math.max(0.1, math.min((size.X - 110) / 1220, (size.Y - 110) / 720, 1))
    end)

    local function addWaypoint(waypointName)
        local normalized = Rules.NormalizeName(waypointName)
        if not normalized or Rules.Count(peek(waypoints)) >= Rules.Limit then
            return
        end
        nextId += 1
        local updated = table.clone(peek(waypoints))
        updated[tostring(nextId)] = {
            Name = normalized,
            PlaceId = game.PlaceId,
            Position = { 3000, 12, 0 },
            Yaw = 0,
            Zone = "LobbyZone",
            Area = if nextId % 2 == 0 then "Crafting" else "Spawn",
            CreatedAt = nextId
        }
        waypoints:set(updated)
        name:set("")
        status:set("Preview: waypoint saved.")
    end
    for _, waypointName in { "Fishing Spot", "Summon View", "Upgrade Corner" } do
        addWaypoint(waypointName)
    end
    local initial = table.clone(peek(waypoints))
    initial["1"] = table.clone(initial["1"])
    initial["1"].FavoritedAt = 2
    waypoints:set(initial)
    status:set("")

    scope:New "Frame" {
        Name = "AreasWaypointsStory",
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        Parent = target,
        [Fusion.Out("AbsoluteSize")] = hostSize,
        [Children] = {
            scope:Block({
                Size = UDim2.new(1, -24, 0, 36),
                Position = UDim2.fromOffset(12, 8),
                AutomaticSize = Enum.AutomaticSize.None,
                FillDirection = Enum.FillDirection.Horizontal,
                VerticalAlignment = Enum.VerticalAlignment.Center,
                Padding = UDim.new(0, 8),
                [Children] = {
                    scope:PrimaryButton({
                        Size = UDim2.fromOffset(96, 32),
                        Text = "Empty",
                        TextSize = 18,
                        Gradient = Colors.Gradients.DarkGrey,
                        [OnEvent("Activated")] = function()
                            waypoints:set({})
                            status:set("")
                        end
                    }),
                    scope:PrimaryButton({
                        Size = UDim2.fromOffset(96, 32),
                        Text = "Fill 8",
                        TextSize = 18,
                        Gradient = Colors.Gradients.Areas,
                        LayoutOrder = 10,
                        [OnEvent("Activated")] = function()
                            waypoints:set({})
                            for index = 1, Rules.Limit do
                                addWaypoint(`Waypoint {index}`)
                            end
                            status:set("")
                        end
                    }),
                    scope:PrimaryButton({
                        Size = UDim2.fromOffset(110, 32),
                        Text = "Reopen",
                        TextSize = 18,
                        Gradient = Colors.Gradients.DarkGrey,
                        LayoutOrder = 20,
                        [OnEvent("Activated")] = function()
                            visible:set(true)
                        end
                    }),
                    scope:StyledTextLabel({
                        Size = UDim2.new(0, 460, 1, 0),
                        Text = "Preview only — actions use temporary story data.",
                        TextSize = 16,
                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.SemiBold),
                        TextXAlignment = Enum.TextXAlignment.Left,
                        LayoutOrder = 30
                    })
                }
            }),
            scope:New "Frame" {
                Name = "MenuCanvas",
                Size = UDim2.new(1, 0, 1, -48),
                Position = UDim2.fromOffset(0, 48),
                BackgroundTransparency = 1,
                [Children] = scope:Computed(function(use, scope: typeof(scope))
                    if not use(visible) then
                        return
                    end
                    return scope:Areas({
                        Waypoints = waypoints,
                        FavoriteAreas = favorites,
                        WaypointName = name,
                        WaypointStatus = status,
                        WaypointBusy = false,
                        DeviceScale = deviceScale,
                        OnSaveWaypoint = addWaypoint,
                        OnDeleteWaypoint = function(id)
                            local updated = table.clone(peek(waypoints))
                            updated[id] = nil
                            waypoints:set(updated)
                            status:set("Preview: waypoint removed.")
                        end,
                        OnFavoriteWaypoint = function(id)
                            local updated = table.clone(peek(waypoints))
                            local record = table.clone(updated[id])
                            record.FavoritedAt = if record.FavoritedAt then nil else os.time()
                            updated[id] = record
                            waypoints:set(updated)
                            status:set("")
                        end,
                        OnTeleportWaypoint = function(id)
                            status:set(`Preview: teleport requested for {peek(waypoints)[id].Name}.`)
                        end,
                        OnTeleport = function(area)
                            status:set(`Preview: area teleport requested for {area}.`)
                        end,
                        OnFavorite = function(area)
                            local updated = table.clone(peek(favorites))
                            updated[area] = if updated[area] then nil else os.time()
                            favorites:set(updated)
                        end,
                        OnClose = function()
                            visible:set(false)
                        end
                    })
                end)
            }
        }
    }

    return function()
        scope:doCleanup()
    end
end
