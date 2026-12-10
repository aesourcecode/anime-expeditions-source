local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Keys = require(Package.Keys)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local MinorStatLabel = require(Package.Components.Menu.UnitInventory.MinorStatLabel)
local Components = {
    Stroke = require(Package.Components.Base.Stroke),
    PlayerIcon = require(Package.Components.Icons.Player),
    MinorStatLabel = require(Package.Components.Menu.UnitInventory.MinorStatLabel)
}

type Properties = MinorStatLabel.Properties & {
    Label: Fusion.UsedAs<string>?,
    Player: Fusion.UsedAs<Player>?
}
local DefaultProperties = {
    BackgroundColor3 = Colors.Black,
    BackgroundTransparency = 0.5,
    Label = "Player"
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    return scope:MinorStatLabel(Utils.merge(props, {
        Stat = props.Label,
        Value = scope:PropertyOf(props.Player, "DisplayName"),

        [Keys.Tooltip] = scope:PropertyOf(props.Player, "Name"),

        Content = {
            props.Content,

            scope:PlayerIcon({
                Size = UDim2.fromOffset(24, 24),
                Player = props.Player,
                LayoutOrder = 100,

                [Children] = {
                    scope:New "UICorner" {
                        CornerRadius = UDim.new(1, 0)
                    },
                    scope:Stroke({
                        Thickness = 2,
                        Inset = 2,
                        Color = Colors.Gray,
                        Transparency = 0.5,
                        CornerRadius = UDim.new(1, 0)
                    })
                }
            })
        }
    }))
end
