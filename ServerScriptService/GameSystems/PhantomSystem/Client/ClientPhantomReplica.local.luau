--[[
    Note: Disabled/moved to ClientUnitReplica

    ClientUnitReplica connects CLIENT_PHANTOM_MODEL_LOADED and tracks phantom
    replicas through the shared ImportBatcher pipeline (including the
    select-on-placement behavior). The hook this script used to register wrote
    the same Dependencies.GameUnits key through a second, incompatible pipeline
    (HOOK_REPLICA_TO_STATE_KEY mutating the ImportState-managed state map),
    which both doubled the per-change work for every phantom and risked state
    corruption on cleanup. The early return below makes the "disabled" note in
    this header actually true.
]]

if true then
    return
end

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Player = Players.LocalPlayer

local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Dependencies = require(FusionPackage:WaitForChild("Dependencies"))
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local ReplicaClient = require("@game/ReplicatedStorage/Shared/ReplicaClientBindings")

local showUnitPreviewOnPlacement = true
Nodes.BIND_SETTING:InvokeSelf("SelectOnPlacement", function(doShow: boolean)
    showUnitPreviewOnPlacement = doShow
end)

Nodes.CLIENT_PHANTOM_MODEL_LOADED:Connect(function(unitModel: Model, replica: ReplicaClient.Replica)
    local cleanup = Nodes.HOOK_REPLICA_TO_STATE_KEY:InvokeSelf(replica, Dependencies.GameUnits, unitModel, 1 / 20)
    replica.Maid:Add(cleanup)

    if replica.Data.Owner == Player then
        local shouldSelect = replica.Data.SelectedOnPlacement or showUnitPreviewOnPlacement
        if shouldSelect then
            task.delay(0, function()
                if unitModel.Parent then
                    Nodes.SELECTED_INSTANCE:Set(unitModel)
                end
            end)
        end
    end
end)
