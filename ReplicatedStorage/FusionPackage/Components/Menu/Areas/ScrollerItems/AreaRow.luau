local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local VirtualMapScroller = require(Package.Components.Base.VirtualMapScroller)
local Components = {
    Block = require(Package.Components.Base.Block),
    AreaButton = require(Package.Components.Menu.Areas.AreaButton),
    WaypointButton = require(Package.Components.Menu.Areas.WaypointButton)
}
type Properties = {
    Layout: VirtualMapScroller.Layout,
    [any]: any
}

return function(props: Properties)
    return {
        ItemHeight = 160,
        RenderItem = function(scope: Fusion.Scope, index: Fusion.UsedAs<number>)
            local scope = innerScope(scope, Fusion, State, Components)
            local layoutItem = scope:KeyOf(props.Layout, index)
            local gradient = scope:KeyOf(layoutItem, "Gradient")
            local row = scope:KeyOf(layoutItem, "Value")

            return scope:Block({
                Size = UDim2.new(1, 0, 0, 160),
                AutomaticSize = Enum.AutomaticSize.None,
                FillDirection = Enum.FillDirection.Horizontal,
                HorizontalFlex = Enum.UIFlexAlignment.Fill,
                Padding = UDim.new(0, 12),

                [Children] = {
                    scope:ForPairs(table.create(3, true), function(use, scope: typeof(scope), columnIndex: number)
                        local entry = scope:KeyOf(row, columnIndex)
                        local area = scope:KeyOf(entry, "Area")
                        local waypoint = scope:KeyOf(entry, "Waypoint")

                        return columnIndex,
                            scope:Computed(function(use, scope: typeof(scope))
                                if use(waypoint) then
                                    return scope:WaypointButton({
                                        Size = UDim2.fromScale(1, 1),
                                        Waypoint = waypoint,
                                        Waypoints = props.Waypoints,
                                        Busy = props.WaypointBusy,
                                        ConfirmingDelete = props.ConfirmingDelete,
                                        LayoutOrder = columnIndex,

                                        OnTeleport = props.OnTeleportWaypoint,
                                        OnFavorite = props.OnFavoriteWaypoint,
                                        OnDelete = props.OnDeleteWaypoint
                                    })
                                elseif use(area) then
                                    return scope:AreaButton({
                                        Size = UDim2.fromScale(1, 1),
                                        Area = area,
                                        FavoriteAreas = props.FavoriteAreas,
                                        Gradient = gradient,
                                        LayoutOrder = columnIndex,

                                        OnTeleport = props.OnTeleport,
                                        OnFavorite = props.OnFavorite
                                    })
                                end
                                return scope:New "Frame" {
                                    Size = UDim2.fromScale(1, 1),
                                    BackgroundTransparency = 1,
                                    LayoutOrder = columnIndex
                                }
                            end)
                    end)
                }
            })
        end
    }
end
