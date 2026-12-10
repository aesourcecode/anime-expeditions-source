local Package = script:FindFirstAncestor("FusionPackage")

local ClientData = require(Package.ClientData)
local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local Shared = require(Package.Shared)
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

local IconLabel = require(Package.Components.HUD.Game.TopHUD.IconLabel)
local Components = {
    IconLabel = require(Package.Components.HUD.Game.TopHUD.IconLabel)
}

type Properties = IconLabel.Properties
local DefaultProperties: Properties = {
    Icon = Images.Icons_26px.Skull,
    Label = "Enemies",
    Color = Colors.Red
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local value = scope:Switch(Shared.GameStates.Gamemode)({
        Default = Shared.GameStates.EnemyCount,
        Lobby = scope:Length(ClientData.Enemies:Keys(scope))
    })
    local hasValue = scope:IsValid(value, "number")

    return scope:Computed(function(use, scope: typeof(scope))
        if use(hasValue) then
            return scope:IconLabel(Utils.merge(props, {
                Text = value
            }))
        end
    end)
end
