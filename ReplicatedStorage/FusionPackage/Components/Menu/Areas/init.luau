local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CustomWaypoints = require(ReplicatedStorage.Shared.CustomWaypoints)
local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Constants = require(Package.Constants)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local searchFuzzy = require(Package.Components.Processors.Searchers.searchFuzzy)
local Components = {
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    Menu = require(Package.Components.Base.Menu),
    TextBox = require(Package.Components.Base.TextBox),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    TextPrompt = require(Package.Components.Prompts.Text),
    VirtualMapScroller = require(Package.Components.Base.VirtualMapScroller),
    ItemPosition = require(Package.Components.Base.VirtualMapScroller.ItemPosition)
}
export type Properties = {
    Waypoints: Fusion.UsedAs<CustomWaypoints.Waypoints>?,
    WaypointName: Fusion.Value<string>?,
    WaypointBusy: Fusion.UsedAs<boolean>?,
    WaypointStatus: Fusion.UsedAs<string>?,
    FavoriteAreas: Fusion.UsedAs<{ [string]: number }>?,
    OnSaveWaypoint: ((name: string) -> ())?,
    OnDeleteWaypoint: ((id: string) -> ())?,
    OnFavoriteWaypoint: ((id: string) -> ())?,
    PromptStackOrder: number?,
    OnTeleportWaypoint: ((id: string) -> ())?,
    OnTeleport: ((area: string) -> ())?,
    OnFavorite: ((area: string) -> ())?,
    OnClose: (() -> ())?,
    Gradient: Fusion.UsedAs<ColorSequence>?,
    CornerRadius: Fusion.UsedAs<UDim>?,
    [any]: any
}
local DefaultProperties = {
    Gradient = Colors.Gradients.Areas,
    CornerRadius = UDim.new(0, 8)
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    local areas = Dependencies.Information.Areas.List
    local areaTypes = Utils.merge(Dependencies.Information.Areas.Types, {
        Waypoints = {
            DisplayName = "Waypoints",
            Icon = Images.Icons_26px.Compass,
            Gradient = Colors.Gradients.Areas,
            LayoutOrder = -4
        }
    })

    -- States
    local searchText = scope:Value("")
    local canvasPosition = scope:Value(Vector2.zero)
    local currentType = scope:Value()

    local favoriteAreas = props.FavoriteAreas
        or scope:TKeyOf(Dependencies.PlayerData, { "Settings", "FavoriteAreas" }, {})
    local waypoints = props.Waypoints or scope:TKeyOf(Dependencies.PlayerData, { "CustomWaypoints" }, {})
    local hasFavoriteAreas = scope:Computed(function(use)
        if next(use(favoriteAreas)) then
            return true
        end
        for _, waypoint in use(waypoints) do
            if waypoint.FavoritedAt then
                return true
            end
        end
        return false
    end)

    local waypointName = props.WaypointName or scope:Value("")
    local waypointCount = scope:Output(CustomWaypoints.Count, waypoints)
    local confirmingDelete = scope:Value()
    local orderedWaypoints = scope:Computed(function(use)
        local toSearch, processed, output = {}, {}, {}
        local waypoints = use(waypoints)
        for id, waypoint in waypoints do
            toSearch[id] = true
            local info = areas[waypoint.Area] or {}
            processed[id] = { waypoint.Name, info.DisplayName or waypoint.Area or "" }
        end
        for id in searchFuzzy(toSearch, use(searchText), processed) do
            table.insert(output, id)
        end
        table.sort(output, function(a, b)
            local timeA, timeB = waypoints[a].CreatedAt or 0, waypoints[b].CreatedAt or 0
            return if timeA == timeB then a < b else timeA < timeB
        end)
        return output
    end)

    -- Scroller Items
    local orderedAreas = scope:Computed(function(use)
        local areas = Dependencies.Information.Areas.List
        local searchText = use(searchText)
        local favoriteAreas = use(favoriteAreas)
        local toSearch, processed, output = {}, {}, {}

        for areaName, areaInfo in areas do
            if areaInfo.Hidden then
                continue
            end
            if toSearch[areaName] then
                continue
            end

            toSearch[areaName] = true
            processed[areaName] = { areaInfo.DisplayName }
        end

        local searchedAreas = searchFuzzy(toSearch, searchText, processed)
        for areaName in searchedAreas do
            table.insert(output, areaName)
        end
        table.sort(output, function(a, b)
            local favoriteTimeA = favoriteAreas[a] or math.huge
            local favoriteTimeB = favoriteAreas[b] or math.huge
            if favoriteTimeA ~= favoriteTimeB then
                return favoriteTimeA < favoriteTimeB
            end
            return a < b
        end)
        return output
    end)
    local orderedTypes = scope:Computed(function(use, scope: typeof(scope))
        local areas = Dependencies.Information.Areas.List
        local orderedAreas = use(orderedAreas)
        local visibleTypes, output = {}, {}
        if use(waypointCount) > 0 then
            visibleTypes.Waypoints = true
        end

        for _, areaName in orderedAreas do
            local areaInfo = areas[areaName] or {}
            local areaType = areaInfo.Type
            if areaType then
                visibleTypes[areaType] = true
            end
        end

        local hasFavoriteAreas = use(hasFavoriteAreas)
        if hasFavoriteAreas then
            visibleTypes.Favorites = true
        end

        for areaType in visibleTypes do
            table.insert(output, areaType)
        end
        table.sort(output, function(a, b)
            local orderA = areaTypes[a].LayoutOrder or 0
            local orderB = areaTypes[b].LayoutOrder or 0
            if orderA ~= orderB then
                return orderA < orderB
            end
            return a < b
        end)
        return output
    end)
    local layout = scope:Computed(function(use, scope: typeof(scope))
        local areas = Dependencies.Information.Areas.List
        local favoriteAreas = use(favoriteAreas)
        local waypoints = use(waypoints)
        local groups, output = {}, {}

        for _, areaName in use(orderedAreas) do
            local areaType = if favoriteAreas[areaName] then "Favorites" else areas[areaName].Type
            if not areaType then
                continue
            end
            groups[areaType] = groups[areaType] or {}
            table.insert(groups[areaType], {
                Area = areaName,
                FavoriteTime = favoriteAreas[areaName],
                SortKey = `Area:{areaName}`
            })
        end
        for _, id in use(orderedWaypoints) do
            local waypoint = waypoints[id]
            local areaType = if waypoint.FavoritedAt then "Favorites" else "Waypoints"
            groups[areaType] = groups[areaType] or {}
            table.insert(groups[areaType], {
                Waypoint = id,
                FavoriteTime = waypoint.FavoritedAt,
                SortKey = `Waypoint:{id}`
            })
        end
        if groups.Favorites then
            table.sort(groups.Favorites, function(a, b)
                if a.FavoriteTime ~= b.FavoriteTime then
                    return a.FavoriteTime < b.FavoriteTime
                end
                return a.SortKey < b.SortKey
            end)
        end

        for _, areaType in use(orderedTypes) do
            local typeInfo = areaTypes[areaType]
            local displayName = typeInfo.DisplayName or areaType
            table.insert(output, {
                Type = "Label",
                AreaType = areaType,
                Icon = typeInfo.Icon,
                Text = if areaType == "Waypoints"
                    then `Waypoints ({use(waypointCount)}/{CustomWaypoints.Limit})`
                    else `{displayName} Areas`,
                Gradient = typeInfo.Gradient
            })

            for _, entry in groups[areaType] or {} do
                local row = output[#output]
                if row.Type ~= "AreaRow" or #row.Value >= 3 then
                    row = { Type = "AreaRow", Value = {} }
                    table.insert(output, row)
                end
                table.insert(row.Value, entry)
            end
        end
        return output
    end)

    local itemProperties = Utils.merge(props, {
        Layout = layout,
        OnTeleport = props.OnTeleport or Actions.TeleportToArea,
        OnFavorite = props.OnFavorite or Actions.FavoriteArea,
        Waypoints = waypoints,
        FavoriteAreas = favoriteAreas,
        WaypointName = waypointName,
        WaypointCount = waypointCount,
        ConfirmingDelete = confirmingDelete,
        OnSaveWaypoint = props.OnSaveWaypoint or Actions.SaveCustomWaypoint,
        OnDeleteWaypoint = props.OnDeleteWaypoint or Actions.DeleteCustomWaypoint,
        OnFavoriteWaypoint = props.OnFavoriteWaypoint or Actions.FavoriteCustomWaypoint,
        OnTeleportWaypoint = props.OnTeleportWaypoint or Actions.TeleportToCustomWaypoint
    })
    local itemMap = scope:Computed(function(use, scope: typeof(scope))
        local moduleScripts = script.ScrollerItems:GetChildren()
        local output = {}

        for _, moduleScript in moduleScripts do
            local success, result = pcall(require, moduleScript)
            if not success then
                warn(result)
                continue
            end
            local success, result = pcall(result, itemProperties)
            if not success then
                warn(result)
                continue
            end

            output[moduleScript.Name] = result
        end
        return output
    end)
    local itemKeys = scope:Computed(function(use, scope: typeof(scope))
        local layout = use(layout)
        local output = {}

        for index, info in layout do
            output[index] = info.Type
        end
        return output
    end)
    local itemPadding = 18

    -- Styling
    local _intro = scope:Intro(8)
    local component = scope:Value()
    local gradient = scope:Fallback(scope:KeyOf(areaTypes, currentType, "Gradient"), Colors.Gradients.Areas)

    -- Waypoint Creation
    local waypointPrompt
    local isWaypointFull = scope:Computed(function(use)
        return use(waypointCount) >= CustomWaypoints.Limit
    end)
    local cannotAddWaypoint = scope:Or(props.WaypointBusy, isWaypointFull)
    local cannotConfirmWaypoint = scope:Computed(function(use)
        return use(cannotAddWaypoint) or CustomWaypoints.NormalizeName(use(waypointName)) == nil
    end)

    local function addWaypoint()
        if peek(cannotAddWaypoint) then
            return
        end
        if waypointPrompt then
            waypointPrompt:doCleanup()
        end
        waypointPrompt = scope:TextPrompt({
            Input = waypointName,
            Title = "Add Waypoint",
            Text = "What would you like to name this waypoint?",
            SubText = `Save your current location. Use 1–{CustomWaypoints.NameLimit} characters.`,
            PlaceholderText = "Waypoint Name...",
            AcceptText = "Create Waypoint",
            CancelText = "Cancel",
            Gradient = Colors.Gradients.Areas,
            AutoFocus = true,
            Disabled = cannotConfirmWaypoint,
            StackOrder = props.PromptStackOrder,

            OnAccept = function(name: string)
                if peek(cannotConfirmWaypoint) then
                    return
                end
                (props.OnSaveWaypoint or Actions.SaveCustomWaypoint)(name)
            end,
            OnCancel = function() end
        })
        table.insert(waypointPrompt, function()
            waypointPrompt = nil
        end)
    end

    return component:set(scope:Menu({
        Size = props.Size or Constants.Size.Menu + UDim2.fromOffset(80, 40),
        DeviceScale = props.DeviceScale,
        Position = props.Position,
        AnchorPoint = props.AnchorPoint,
        Title = "Areas",
        Gradient = gradient,
        LayoutOrder = props.LayoutOrder,
        ZIndex = props.ZIndex,
        Parent = props.Parent,

        HeaderChildren = scope:Block({
            Size = UDim2.fromScale(1, 1),
            AutomaticSize = Enum.AutomaticSize.None,
            FillDirection = Enum.FillDirection.Horizontal,
            VerticalAlignment = Enum.VerticalAlignment.Center,
            Padding = UDim.new(0, 8),

            [Children] = {
                scope:TextBox({
                    Size = UDim2.fromOffset(0, 44),
                    Text = searchText,
                    TextSize = 20,

                    [Children] = scope:New "UIFlexItem" {
                        FlexMode = Enum.UIFlexMode.Fill
                    }
                })
            }
        }),

        OnClose = props.OnClose or function()
            Actions.ToggleMenu("Areas")
        end,

        [Children] = {
            scope:New "UIListLayout" {
                FillDirection = Enum.FillDirection.Horizontal,
                SortOrder = Enum.SortOrder.LayoutOrder
            },
            scope:StyledBlock({
                Size = UDim2.new(0, 240, 1, 0),
                AutomaticSize = Enum.AutomaticSize.None,
                Padding = UDim.new(0, 8),

                Content = {
                    scope:New "UIPadding" {
                        PaddingLeft = UDim.new(0, 12),
                        PaddingRight = UDim.new(0, 12),
                        PaddingTop = UDim.new(0, 12),
                        PaddingBottom = UDim.new(0, 12)
                    },
                    scope:Block({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.None,
                        Padding = UDim.new(0, 8),

                        [Children] = {
                            scope:New "UIFlexItem" {
                                FlexMode = Enum.UIFlexMode.Fill
                            },
                            scope:ForPairs(
                                scope:StableKeys(orderedTypes),
                                function(use, scope: typeof(scope), index: number)
                                    local areaType = scope:KeyOf(orderedTypes, index)
                                    local areaInfo = scope:KeyOf(areaTypes, areaType)
                                    local nextType = scope:KeyOf(orderedTypes, index + 1)

                                    local itemIndex = scope:Computed(function(use, scope: typeof(scope))
                                        local areaType: string = use(areaType)
                                        if not areaType then
                                            return
                                        end

                                        local layout = use(layout)
                                        for index, layoutItem in layout do
                                            if layoutItem.Type ~= "Label" then
                                                continue
                                            end
                                            if layoutItem.AreaType == areaType then
                                                return index
                                            end
                                        end
                                    end)
                                    local nextItemIndex = scope:Computed(function(use, scope: typeof(scope))
                                        local nextType: string = use(nextType)
                                        if not nextType then
                                            return
                                        end

                                        local layout = use(layout)
                                        for index, layoutItem in layout do
                                            if layoutItem.Type ~= "Label" then
                                                continue
                                            end
                                            if layoutItem.AreaType == nextType then
                                                return index
                                            end
                                        end
                                    end)

                                    local itemPosition = scope:ItemPosition({
                                        UIScale = props.DeviceScale,
                                        ItemIndex = itemIndex,
                                        ItemKeys = itemKeys,
                                        ItemMap = itemMap,
                                        ItemPadding = itemPadding
                                    })
                                    local nextItemPosition = scope:ItemPosition({
                                        UIScale = props.DeviceScale,
                                        ItemIndex = nextItemIndex,
                                        ItemKeys = itemKeys,
                                        ItemMap = itemMap,
                                        ItemPadding = itemPadding
                                    })
                                    local isSelected = scope:Computed(function(use, scope: typeof(scope))
                                        local canvasPosition = use(canvasPosition) or Vector2.zero
                                        local itemPosition = use(itemPosition)
                                        if canvasPosition.Y < itemPosition then
                                            return false
                                        end

                                        if use(nextType) then
                                            local nextItemPosition = use(nextItemPosition)
                                            if canvasPosition.Y >= nextItemPosition then
                                                return false
                                            end
                                        end
                                        return true
                                    end)

                                    local function updateSelection()
                                        if peek(isSelected) then
                                            currentType:set(peek(areaType))
                                        end
                                    end
                                    scope:Observer(isSelected):onChange(updateSelection)
                                    scope:Observer(areaType):onBind(updateSelection)

                                    return index,
                                        scope:PrimaryButton({
                                            Size = UDim2.new(1, 0, 0, 56),
                                            Text = scope:KeyOf(areaInfo, "DisplayName"),
                                            TextSize = 24,
                                            Icon = scope:KeyOf(areaInfo, "Icon"),
                                            Gradient = scope:Switch(isSelected)({
                                                Default = Colors.Gradients.DarkGrey,
                                                [true] = scope:KeyOf(areaInfo, "Gradient")
                                            }),
                                            LayoutOrder = index,

                                            [OnEvent("Activated")] = function()
                                                local itemPosition = peek(itemPosition) or 0
                                                canvasPosition:set(Vector2.new(0, itemPosition + 1))
                                            end
                                        })
                                end
                            )
                        }
                    }),
                    scope:StyledTextLabel({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        Text = scope:Fallback(props.WaypointStatus, ""),
                        TextSize = 14,
                        TextWrapped = true,
                        TextXAlignment = Enum.TextXAlignment.Left,
                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.SemiBold),
                        LayoutOrder = 10
                    }),
                    scope:PrimaryButton({
                        Name = "AddWaypoint",
                        Size = UDim2.new(1, 0, 0, 44),
                        Text = scope:Switch(isWaypointFull)({
                            Default = "Add Waypoint",
                            [true] = "Waypoints Full (8/8)"
                        }),
                        TextSize = 20,
                        Gradient = Colors.Gradients.Areas,
                        Disabled = cannotAddWaypoint,
                        LayoutOrder = 20,

                        [OnEvent("Activated")] = addWaypoint
                    })
                },
                Styling = scope:RoundFrame({
                    Size = UDim2.fromScale(1, 1),
                    BackgroundColor3 = Colors.DarkerGray,
                    CornerRadius = Constants.CornerRadius.Menu,
                    CornerPosition = Vector2.yAxis
                })
            }),
            scope:Block({
                Size = UDim2.fromScale(0, 1),
                AutomaticSize = Enum.AutomaticSize.None,
                LayoutOrder = 10,

                [Children] = {
                    scope:New "UIFlexItem" {
                        FlexMode = Enum.UIFlexMode.Fill
                    },
                    scope:VirtualMapScroller({
                        UIScale = props.DeviceScale,
                        Size = UDim2.new(1, -8, 1, 0),
                        ScrollBarImageColor3 = scope:KeyOf(gradient, "Keypoints", 1, "Value"),
                        ScrollBarThickness = 8,
                        CanvasPosition = canvasPosition,

                        ItemKeys = itemKeys,
                        ItemMap = itemMap,
                        ItemPadding = itemPadding,

                        [Children] = {
                            scope:New "UIPadding" {
                                PaddingTop = UDim.new(0, 16),
                                PaddingBottom = UDim.new(0, 440),
                                PaddingLeft = UDim.new(0, 16),
                                PaddingRight = UDim.new(0, 24)
                            }
                        }
                    })
                }
            })
        },

        Styling = {}
    }))
end
