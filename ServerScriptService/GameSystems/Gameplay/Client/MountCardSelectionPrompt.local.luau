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
    CardSelectionPrompt = require(FusionPackage.Components.Game.CardSelectionPrompt)
}

local scope = scoped(Fusion, State, Components)
local notificationStack = scope:Value({})
local nextNotification = scope:KeyOf(notificationStack, 1)

scope:ScreenGui({
    Name = "CardSelection",
    DisplayOrder = 15,

    [Children] = scope:New "Frame" {
        Size = UDim2.fromScale(1, 1),
        Position = UDim2.new(0.5, 0, 0, 0),
        AnchorPoint = Vector2.new(0.5, 0),
        BackgroundTransparency = 1,

        [Children] = {
            scope:New "UIPadding" {
                PaddingTop = scope:InsetPadding("Top", UDim.new(0, 8))
            },
            CardSelectionPrompt = scope:Computed(function(use, scope: typeof(scope))
                local props = use(nextNotification)
                if props and props.Type == "CardSelectionPrompt" then
                    local replica: ReplicaClient.Replica = props.Replica
                    local state = props.State
                    local parameters = scope:KeyOf(state, "Parameters")

                    scope:CardSelectionPrompt({
                        Title = scope:KeyOf(parameters, "Title"),
                        Text = scope:KeyOf(parameters, "Text"),
                        Cards = scope:KeyOf(parameters, "Cards"),
                        SelectionAmount = scope:KeyOf(parameters, "SelectionAmount"),
                        RerollAmount = scope:KeyOf(parameters, "RerollAmount"),
                        RerollPerCard = scope:KeyOf(parameters, "RerollPerCard"),
                        EndTime = scope:KeyOf(parameters, "EndTime"),
                        Players = scope:KeyOf(state, "Players"),
                        PlayerResponses = scope:KeyOf(state, "Responses"),
                        Result = scope:KeyOf(state, "Result"),
                        PlayerRerollsUsed = scope:KeyOf(state, "RerollsUsed"),
                        CardRerollsUsed = scope:KeyOf(state, "CardRerollsUsed"),
                        StackOrder = 3,

                        OnResponse = function(...)
                            replica:FireServer("Response", ...)
                        end,
                        OnReroll = function(...)
                            replica:FireServer("Reroll", ...)
                        end
                    })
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
ReplicaClient.OnNew("CardSelectionPrompt", function(replica: ReplicaClient.Replica)
    addNotification(replica, "CardSelectionPrompt")
end)
