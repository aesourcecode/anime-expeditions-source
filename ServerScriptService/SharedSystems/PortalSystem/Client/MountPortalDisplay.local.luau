local ReplicatedStorage = game:GetService("ReplicatedStorage")

local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Fusion = require("@packages/Fusion")
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local ReplicaClient = require("@game/ReplicatedStorage/Shared/ReplicaClientBindings")
local State = require(FusionPackage:WaitForChild("State"))
local scoped = Fusion.scoped

local Components = {
    ScreenGui = require(FusionPackage.Components.Base.ScreenGui),
    PortalDisplay = require(FusionPackage.Components.Game.PortalDisplay)
}

local scope = scoped(Fusion, State, Components)

local screenGui = scope:ScreenGui({})

local function setupPortal(portalModel: Model, replica: ReplicaClient.Replica)
    local scope = scope.innerScope(scope, Fusion, State, Components)
    local portalState = scope:Value()

    replica.Maid:Add(Nodes.HOOK_REPLICA_TO_STATE:InvokeSelf(replica, portalState))
    replica.Maid:Add(function()
        scope:doCleanup()
    end)

    scope:PortalDisplay({
        Data = portalState,
        Adornee = portalModel,
        Parent = screenGui
    })
end

Nodes.PORTAL_SETUP_DISPLAY:Connect(setupPortal)
