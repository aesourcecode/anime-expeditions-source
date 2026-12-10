local ReplicatedStorage = game:GetService("ReplicatedStorage")

local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Dependencies = require(FusionPackage:WaitForChild("Dependencies"))
local Fusion = require("@packages/Fusion")
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local ReplicaClient = require("@game/ReplicatedStorage/Shared/ReplicaClientBindings")
local Shared = require(FusionPackage:WaitForChild("Shared"))
local State = require(FusionPackage:WaitForChild("State"))
local Children = Fusion.Children
local scoped = Fusion.scoped
local peek = Fusion.peek

local Components = {
    ScreenGui = require(FusionPackage.Components.Base.ScreenGui),
    VoteWindow = require(FusionPackage.Components.Notifications.VoteWindow),
    AcceptWindow = require(FusionPackage.Components.Notifications.AcceptWindow),
    PartyInvite = require(FusionPackage.Components.Notifications.PartyInvite),
    MatchmakingWindow = require(FusionPackage.Components.Notifications.MatchmakingWindow)
}

local scope = scoped(Fusion, State, Components)
local notificationStack = scope:Value({})
local nextNotification = scope:KeyOf(notificationStack, 1)
local isMatchmaking = scope:KeyOf(Dependencies.SessionData, "Matchmaking")

local isLowPriorityHidden = scope:Switch(Shared.ActiveMenu)(Shared.FullscreenMenus)

local highPriority = scope:ScreenGui({
    Name = "PriorityNotifications",
    DisplayOrder = 5100,

    [Children] = scope:New "Frame" {
        Size = UDim2.fromScale(1, 1),
        Position = UDim2.new(0.5, 0, 0, 0),
        AnchorPoint = Vector2.new(0.5, 0),
        BackgroundTransparency = 1,

        [Children] = {
            scope:New "UIPadding" {
                PaddingTop = scope:InsetPadding("Top", UDim.new(0, 8))
            },
            Matchmaking = scope:Computed(function(use, scope: typeof(scope))
                if use(isMatchmaking) then
                    return scope:MatchmakingWindow({
                        ZIndex = -100
                    })
                end
            end),
            PartyInvite = scope:Computed(function(use, scope: typeof(scope))
                local props = use(nextNotification)
                if props and props.Type == "PartyInvite" then
                    local replica: ReplicaClient.Replica = props.Replica
                    local state = props.State

                    return scope:PartyInvite({
                        PartyData = scope:KeyOf(state, "PartyData"),
                        EndTime = scope:KeyOf(state, "EndTime"),

                        OnResponse = function(response: boolean)
                            replica:FireServer("Response", response)
                        end
                    })
                end
            end)
        }
    }
})
local lowPriority = scope:ScreenGui({
    Name = "Notifications",
    DisplayOrder = 14,

    [Children] = scope:New "Frame" {
        Size = UDim2.fromScale(1, 1),
        Position = UDim2.new(0.5, 0, 0, 0),
        AnchorPoint = Vector2.new(0.5, 0),
        BackgroundTransparency = 1,

        [Children] = {
            scope:New "UIPadding" {
                PaddingTop = scope:InsetPadding("Top", UDim.new(0, 8))
            },
            scope:Computed(function(use, scope: typeof(scope))
                if not use(isLowPriorityHidden) then
                    return {
                        Vote = scope:Computed(function(use, scope: typeof(scope))
                            local props = use(nextNotification)
                            if props and props.Type == "Vote" then
                                local replica: ReplicaClient.Replica = props.Replica
                                local state = props.State
                                local parameters = scope:KeyOf(state, "Parameters")

                                return scope:VoteWindow({
                                    Title = scope:KeyOf(parameters, "Title"),
                                    Text = scope:KeyOf(parameters, "Text"),
                                    AcceptText = scope:KeyOf(parameters, "AcceptText"),
                                    DeclineText = scope:KeyOf(parameters, "DeclineText"),
                                    DisableDecline = scope:KeyOf(parameters, "DisableDecline"),
                                    EndTime = scope:KeyOf(parameters, "EndTime"),
                                    Players = scope:KeyOf(state, "Players"),
                                    PlayerResponses = scope:KeyOf(state, "Responses"),

                                    OnResponse = function(response: boolean)
                                        replica:FireServer("Response", response)
                                    end
                                })
                            end
                        end),
                        Accept = scope:Computed(function(use, scope: typeof(scope))
                            local props = use(nextNotification)
                            if props and props.Type == "Accept" then
                                local replica: ReplicaClient.Replica = props.Replica
                                local state = props.State
                                local parameters = scope:KeyOf(state, "Parameters")

                                return scope:AcceptWindow({
                                    Title = scope:KeyOf(parameters, "Title"),
                                    Text = scope:KeyOf(parameters, "Text"),
                                    AcceptText = scope:KeyOf(parameters, "AcceptText"),
                                    DeclineText = scope:KeyOf(parameters, "DeclineText"),
                                    EndTime = scope:KeyOf(parameters, "EndTime"),

                                    OnResponse = function(response: boolean)
                                        replica:FireServer("Response", response)
                                    end
                                })
                            end
                        end)
                    }
                end
            end)
        }
    }
})

local function addNotification(replica: ReplicaClient.Replica, notificationType: string)
    local scope = scope.innerScope(scope, Fusion, Components)
    local notificationState = scope:Value()

    replica.Maid:Add(Nodes.HOOK_REPLICA_TO_STATE:InvokeSelf(replica, notificationState))

    local currentStack = peek(notificationStack)
    local props = table.freeze({
        State = notificationState,
        Replica = replica,
        Type = notificationType
    })
    table.insert(currentStack, props)
    notificationStack:set(currentStack)

    replica.Maid:Add(function()
        local index = table.find(currentStack, props)
        if index then
            table.remove(currentStack, index)
            notificationStack:set(currentStack)
        end

        scope:doCleanup()
    end)
end
ReplicaClient.OnNew("VotePrompt", function(replica: ReplicaClient.Replica)
    addNotification(replica, "Vote")
end)
ReplicaClient.OnNew("AcceptPrompt", function(replica: ReplicaClient.Replica)
    addNotification(replica, "Accept")
end)
ReplicaClient.OnNew("PartyInvite", function(replica: ReplicaClient.Replica)
    addNotification(replica, "PartyInvite")
end)
