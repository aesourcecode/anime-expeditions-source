local ReplicatedStorage = game:GetService("ReplicatedStorage")

local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Fusion = require("@packages/Fusion")
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local ReplicaClient = require("@game/ReplicatedStorage/Shared/ReplicaClientBindings")
local Shared = require(FusionPackage:WaitForChild("Shared"))
local State = require(FusionPackage:WaitForChild("State"))
local Children = Fusion.Children

local Components = {
    ScreenGui = require(FusionPackage.Components.Base.ScreenGui),
    AbilityInput = require(FusionPackage.Components.Game.AbilityInput)
}

local scope = Fusion.scoped(Fusion, State, Components)
local replicaQueue: { ReplicaClient.Replica } = {}
local activeReplica: ReplicaClient.Replica?
local cleanup: (() -> ())?

local function updateState()
    if replicaQueue[1] == activeReplica then
        return
    end

    activeReplica = replicaQueue[1]

    if cleanup then
        cleanup()
    end
    if activeReplica then
        cleanup = Nodes.HOOK_REPLICA_TO_STATE:InvokeSelf(activeReplica, Shared.AbilityInput)
    end
end

local function removeActiveReplica()
    local index = table.find(replicaQueue, activeReplica)
    if index then
        table.remove(replicaQueue, index)
        updateState()
    end
end

scope:ScreenGui({
    Name = "AbilityInput",
    DisplayOrder = 11,

    [Children] = scope:Computed(function(use, scope: typeof(scope))
        if use(Shared.HasAbilityInput) then
            return scope:AbilityInput({
                Parameters = Shared.AbilityInput,

                OnInput = function(...)
                    activeReplica:FireServer("Response", ...)
                end,
                OnCancel = function()
                    activeReplica:FireServer("Cancel")
                    removeActiveReplica()
                end
            })
        end
    end)
})

ReplicaClient.OnNew("AbilityInput", function(replica: ReplicaClient.Replica)
    table.insert(replicaQueue, replica)
    updateState()

    replica.Maid:Add(function()
        local index = table.find(replicaQueue, replica)
        if index then
            table.remove(replicaQueue, index)
            updateState()
        end
    end)
end)

scope:BindAction("CancelAbilityInput", function()
    if activeReplica then
        activeReplica:FireServer("Cancel")
    end
end)
