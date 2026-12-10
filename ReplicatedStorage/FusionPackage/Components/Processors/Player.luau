local Players = game:GetService("Players")

local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local innerScope = Fusion.innerScope

local Components = {
    PlayerModel = require(Package.Components.Processors.PlayerModel),
    UserIDFromUsername = require(Package.Components.Processors.UserIDFromUsername),
    UsernameFromUserID = require(Package.Components.Processors.UsernameFromUserID),
    UserInfoFromUserID = require(Package.Components.Processors.UserInfoFromUserID)
}

type Properties = {
    Player: Fusion.UsedAs<Player>?,
    UserId: Fusion.UsedAs<number>?,
    Username: Fusion.UsedAs<string>?,
    [any]: any
}

local loadedUnits = {}

local function processor(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    local username =
        scope:Fallback(props.Username, scope:UsernameFromUserID(props.UserId), scope:PropertyOf(props.Player, "Name"))
    local userId =
        scope:Fallback(props.UserId, scope:UserIDFromUsername(props.Username), scope:PropertyOf(props.Player, "UserId"))
    local player = scope:Fallback(props.Player, scope:Output(Players.GetPlayerByUserId, Players, userId))
    local displayName = scope:UserInfoFromUserID(userId).DisplayName
    local hasDisplayName = scope:IsNotEqual(username, displayName)

    return {
        Player = player,
        UserId = userId,
        Model = scope:PlayerModel(userId),

        Username = username,
        DisplayName = displayName,
        HasDisplayName = hasDisplayName,
        NameLabel = scope:Computed(function(use, scope: typeof(scope))
            local username = use(username)
            local displayName = use(displayName)
            if displayName ~= username then
                return `{displayName} (@{username})`
            end
            return displayName
        end)
    }
end

export type State = typeof(processor())
return processor
