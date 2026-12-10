local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local innerScope = Fusion.innerScope

local LeaderboardEntry = require(Package.Components.Menu.LeaderboardDisplay.Leaderboard.Entry)
local Components = {
    Stroke = require(Package.Components.Base.Stroke),
    LeaderboardEntry = require(Package.Components.Menu.LeaderboardDisplay.Leaderboard.Entry)
}

type Properties = LeaderboardEntry.Properties
local DefaultProperties: Properties = {
    BackgroundTransparency = 0
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    return scope:LeaderboardEntry(props)
end
