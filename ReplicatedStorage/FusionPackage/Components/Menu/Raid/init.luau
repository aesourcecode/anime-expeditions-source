local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local Components = {
    MapSelection = require(Package.Components.Menu.MapSelection),
    EntryMenu = require(Package.Components.Menu.MapSelection.EntryMenu)
}

type Properties = {
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    local selectedMap = scope:GetState("SelectedMap")
    local hasSelectedMap = scope:IsValid(selectedMap, "string")

    return {
        scope:MapSelection(Utils.merge(props, {
            Gamemode = "Raid",
            SelectedMap = selectedMap
        })),
        Menu = scope:New "Frame" {
            Size = UDim2.fromScale(1, 1),
            BackgroundTransparency = scope:Spring(
                scope:Computed(function(use, scope: typeof(scope))
                    return if use(hasSelectedMap) then 0.35 else 1
                end),
                12
            ),
            BackgroundColor3 = Colors.Black,
            ZIndex = 10000,

            [Children] = {
                scope:Computed(function(use, scope: typeof(scope))
                    if use(hasSelectedMap) then
                        return scope:EntryMenu(Utils.merge(props, {
                            Gamemode = "Raid",
                            OnClose = function() end
                        }))
                    end
                end)
            }
        }
    }
end
