local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

local BattlepassNotificationHandler = require(script.Parent.Battlepass)
local Components = {
    BattlepassNotificationHandler = require(script.Parent.Battlepass)
}

type Properties = BattlepassNotificationHandler.Properties
local DefaultProperties: Properties = {
    DataKey = "SummerFishingEvent"
}

return function(scope: Fusion.Scope, button: Fusion.Value<GuiObject?>, props: Properties?)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props or {})
    return scope:BattlepassNotificationHandler(button, props)
end
