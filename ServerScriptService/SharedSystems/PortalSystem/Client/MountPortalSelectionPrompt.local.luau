local ReplicatedStorage = game:GetService("ReplicatedStorage")

local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Fusion = require("@packages/Fusion")
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local ReplicaClient = require("@game/ReplicatedStorage/Shared/ReplicaClientBindings")
local State = require(FusionPackage:WaitForChild("State"))
local Children = Fusion.Children
local scoped = Fusion.scoped
local peek = Fusion.peek

local Components = {
    ScreenGui = require(FusionPackage.Components.Base.ScreenGui),
    PortalSelectionPrompt = require(FusionPackage.Components.Game.PortalSelectionPrompt)
}

local scope = scoped(Fusion, State, Components)
local notificationStack = scope:Value({})
local nextNotification = scope:KeyOf(notificationStack, 1)

scope:ScreenGui({
    Name = "PortalSelection",
    DisplayOrder = 15,

    [Children] = {
        PortalSelectionPrompt = scope:Computed(function(use, scope: typeof(scope))
            local props = use(nextNotification)
            if not props or props.Type ~= "PortalSelectionPrompt" then
                return
            end

            local replica: ReplicaClient.Replica = props.Replica
            local state = props.State
            local parameters = scope:KeyOf(state, "Parameters")

            scope:PortalSelectionPrompt({
                Title = scope:KeyOf(parameters, "Title"),
                Text = scope:KeyOf(parameters, "Text"),
                Portals = scope:KeyOf(parameters, "Portals"),
                SelectionAmount = scope:KeyOf(parameters, "SelectionAmount"),
                EndTime = scope:KeyOf(parameters, "EndTime"),
                Result = scope:KeyOf(state, "Result"),
                StackOrder = 3,

                OnResponse = function(...)
                    replica:FireServer("Response", ...)
                end
            })
        end)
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
ReplicaClient.OnNew("PortalSelectionPrompt", function(replica: ReplicaClient.Replica)
    addNotification(replica, "PortalSelectionPrompt")
end)
