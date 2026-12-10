local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Fusion = require("@packages/Fusion")
local GeneralUtils = require(Shared:WaitForChild("Utils"))
local Maid = require("@packages/Maid")
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
const ReplicaClient = require("@game/ReplicatedStorage/Shared/ReplicaClientBindings")
local State = require(FusionPackage:WaitForChild("State"))
local scoped = Fusion.scoped

local Components = {}
local _scope = scoped(Fusion, State, Components)

local Player = Players.LocalPlayer
local Assets = ReplicatedStorage.Assets
local Crate = Assets:WaitForChild("Misc"):WaitForChild("Crate")

local hasCrate = false
local maid = Maid.new()
local returnDialogue = require(script:WaitForChild("ReturnDialogue"))
local startDialogue
local updateDialogue = function() end

Nodes.LOST_SHIPMENT_SPAWN_CRATE:Connect(function(spawnPoint: CFrame)
    if maid.Crate then
        return
    end

    local crate = Crate:Clone()
    local primary = crate.PrimaryPart

    crate:PivotTo(spawnPoint)
    crate.Parent = workspace

    primary:SetAttribute("MaxActivationDistance", 16)
    primary:SetAttribute("ActionText", "Pick Up")
    primary:AddTag("Interactable")

    local conn
    conn = Nodes.ADD_INTERACT_CALLBACK:InvokeSelf(primary, function()
        if hasCrate then
            return
        end

        local requestSignal = Nodes.LOST_SHIPMENT_PICKUP_CRATE:Request()
        requestSignal:Timeout(5)
        local success = requestSignal:Wait()
        if not success then
            return
        end

        hasCrate = true
        updateDialogue()

        if conn then
            conn()
        end
        crate:Destroy()
        maid.Crate = nil
    end)
    maid.Crate = crate
end)

Nodes.LOST_SHIPMENT_CRATE_PICKED_UP:Connect(function()
    local character = Player.Character
    if not character then
        return
    end
    local animationTrack =
        GeneralUtils:PlayAnimation(character, Assets.Animations.CrateHold, Enum.AnimationPriority.Action4, true)
    maid:GiveTask(function()
        if animationTrack then
            animationTrack:Stop()
            animationTrack = nil
        end
    end)
end)

Nodes.LOST_SHIPMENT_CLEANUP:Connect(function()
    maid:DoCleaning()
    hasCrate = false
    updateDialogue()
end)

Nodes.NPC_MODEL_REPLICATED:Connect(function(npcModel: Model, replica: ReplicaClient.Replica)
    local replicaData = replica.Data
    local extraData = replicaData.ExtraData or {}

    local source = extraData.Source
    if source ~= "LostShipment" then
        return
    end

    -- TODO: i want to do this another way, cause, could be flexible, but idk im tired rn,
    -- and well it works
    startDialogue = replica.Data.Dialogue

    updateDialogue = function()
        if not replica or not replica.Data then
            return
        end
        replica.Data.Dialogue = if hasCrate then returnDialogue else startDialogue
    end
    updateDialogue()
end)
