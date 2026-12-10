local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MountController = require(script.Parent.MountController)
local MountCosmeticVisibility = require(script.Parent.MountCosmeticVisibility)
local Nodes = require(ReplicatedStorage.Nodes)
local ReplicaClient = require("@game/ReplicatedStorage/Shared/ReplicaClientBindings")
local bindCosmeticMountVisibility = require(script.Parent.CosmeticMountVisibility)
local bindCosmeticRide = require(script.Parent.CosmeticRideBinding)
local Player = Players.LocalPlayer
local ActiveMounts = {}
local _EquippedMountId = nil

-- Seat occupancy, tracked client-side purely from the broadcasts the server
local occupantsBySeatPart: { [BasePart]: Player } = {}
local localSeatPart: BasePart? = nil -- the seat, if any, the local player currently occupies
local knownSeatParts: { [BasePart]: true } = {}

local function createController(mountName: string, mountId: string, mountData: {}, params: {})
    local mountModules = script.Parent.Mounts
    local specificModule = mountModules:FindFirstChild(mountName)

    if specificModule then
        local mountClass = require(specificModule)
        return mountClass.new(mountName, mountId, mountData, params)
    else
        return MountController.new(mountName, mountId, mountData, params)
    end
end

local function findMountModel(instance: Instance): Model?
    local current = instance
    while current and current ~= workspace do
        if current:IsA("Model") and current:HasTag("Mount") then
            return current
        end
        current = current.Parent
    end
    return nil
end

local function resolveSeatPart(mountModel: Model, seatName: string): BasePart?
    return mountModel:FindFirstChild(seatName, true)
end

-- Single source of truth for what a seat's prompt should look like.
local function refreshSeatPrompt(seatPart: BasePart)
    local prompt = seatPart:FindFirstChildOfClass("ProximityPrompt")
    if not prompt then
        return
    end

    local mountModel = findMountModel(seatPart)
    if not mountModel then
        return
    end

    local driverPlayer = Players:GetPlayerFromCharacter(mountModel.Parent)
    if driverPlayer == Player then
        prompt.Enabled = false
        return
    end

    local occupant = occupantsBySeatPart[seatPart]
    if occupant == Player then
        prompt.ActionText = "Hop Off"
        prompt.Enabled = true
        return
    end

    prompt.ActionText = "Hop On"
    prompt.Enabled = (occupant == nil) and (localSeatPart == nil)
end

local function refreshAllKnownSeatPrompts()
    for seatPart in knownSeatParts do
        refreshSeatPrompt(seatPart)
    end
end

local function handleRideStart(player: Player, mountId: string, mountInfo: {}, params: {})
    local active = ActiveMounts[player]
    if
        active
        and active.Parameters.StartTime
        and params.StartTime
        and params.StartTime < active.Parameters.StartTime
    then
        return nil
    end
    if
        active
        and active.MountId == mountId
        and active.Parameters.StartTime == params.StartTime
        and active.RideCharacter == player.Character
    then
        return active
    end
    if ActiveMounts[player] then
        ActiveMounts[player]:Destroy()
        ActiveMounts[player] = nil
    end
    local mountName = mountInfo.Asset
    local controller = createController(mountName, mountId, mountInfo, params)

    if controller then
        controller.RideCharacter = player.Character
        ActiveMounts[player] = controller
        controller.Maid:GiveTask(MountCosmeticVisibility.Bind(player))
        if params.CosmeticUnitId then
            controller.Maid:GiveTask(bindCosmeticMountVisibility(player, mountId))
        end
        controller:OnMountStart(player)
    end
    return controller
end

local function handleRideStop(player: Player)
    if ActiveMounts[player] then
        ActiveMounts[player]:Destroy()
        ActiveMounts[player] = nil
    end
end

local function handleParticipantAdded(
    driverPlayer: Player,
    participant: Player,
    seatName: string,
    mountId: string,
    mountData: {},
    params: {}
)
    if ActiveMounts[participant] then
        ActiveMounts[participant]:Destroy()
    end
    local controller = createController(mountData.Asset, mountId, mountData, params)
    if not controller then
        return
    end

    local driverCharacter = driverPlayer.Character
    local mountModel = driverCharacter and driverCharacter:FindFirstChild("Mount_" .. mountId)
    local seatPart = mountModel and resolveSeatPart(mountModel, seatName)

    ActiveMounts[participant] = controller
    controller.Maid:GiveTask(MountCosmeticVisibility.Bind(participant))
    controller:OnParticipantStart(participant, mountModel, seatPart, seatName)

    if seatPart then
        occupantsBySeatPart[seatPart] = participant
        if participant == Player then
            localSeatPart = seatPart
            refreshAllKnownSeatPrompts()
        else
            refreshSeatPrompt(seatPart)
        end
    end
end

-- local function handleParticipantRemoved(driverPlayer: Player, participant: Player,
-- seatName: string, mountId: string) if ActiveMounts[participant] then
-- ActiveMounts[participant]:Destroy() ActiveMounts[participant] = nil end

--  local driverCharacter = driverPlayer.Character local mountModel = driverCharacter and
--  driverCharacter:FindFirstChild("Mount_" .. mountId) local seatPart = mountModel and
--  resolveSeatPart(mountModel, seatName)

--  if seatPart then occupantsBySeatPart[seatPart] = nil if participant == Player then
--  localSeatPart = nil refreshAllKnownSeatPrompts() else refreshSeatPrompt(seatPart) end
--  end end

local function handleParticipantRemoved(driverPlayer: Player, participant: Player, seatName: string, mountId: string)
    if ActiveMounts[participant] then
        ActiveMounts[participant]:Destroy()
        ActiveMounts[participant] = nil
    end

    if participant == Player then
        localSeatPart = nil
    end

    local driverCharacter = driverPlayer.Character
    local mountModel = driverCharacter and driverCharacter:FindFirstChild("Mount_" .. mountId)
    local seatPart = mountModel and resolveSeatPart(mountModel, seatName)

    if seatPart then
        occupantsBySeatPart[seatPart] = nil
        refreshSeatPrompt(seatPart)
    end

    if participant == Player then
        refreshAllKnownSeatPrompts()
    end
end

local function handleMountRequest(player: Player, requestName: string, ...: any)
    local controller = ActiveMounts[player]
    if not controller or typeof(controller[requestName]) ~= "function" then
        return
    end
    controller[requestName](controller, ...)
end

ReplicaClient.OnNew("MountData", function(replica)
    bindCosmeticRide(replica, function(player, ride)
        local controller = handleRideStart(player, ride.Id, ride.Data, ride.Parameters)
        return function()
            if controller and ActiveMounts[player] == controller then
                handleRideStop(player)
            end
        end
    end)
end)

Nodes.MOUNT_RIDE_STOP:Connect(function(player, mountId, startTime)
    local active = ActiveMounts[player]
    if active and mountId and (active.MountId ~= mountId or active.Parameters.StartTime ~= startTime) then
        return
    end
    if not active or not active.Parameters.CosmeticUnitId then
        handleRideStop(player)
    end
end)
Nodes.MOUNT_RIDE_START:Connect(function(player, mountId, mountData, params)
    if not params.CosmeticUnitId then
        handleRideStart(player, mountId, mountData, params)
    end
end)
Nodes.MOUNT_PARTICIPANT_ADDED:Connect(handleParticipantAdded)
Nodes.MOUNT_PARTICIPANT_REMOVED:Connect(handleParticipantRemoved)
Nodes.MOUNT_REQUEST:Connect(handleMountRequest)
Players.PlayerRemoving:Connect(handleRideStop)

local function setupSeatPrompt(seatPart: Instance)
    local mountModel = findMountModel(seatPart)
    if not mountModel then
        return
    end

    local driverPlayer = Players:GetPlayerFromCharacter(mountModel.Parent)
    if driverPlayer == Player or not driverPlayer then
        return
    end

    knownSeatParts[seatPart :: BasePart] = true

    local removeCallback = Nodes.ADD_INTERACT_CALLBACK:InvokeSelf(seatPart, function()
        if occupantsBySeatPart[seatPart] == Player then
            Nodes.MOUNT_REQUEST_UNSEAT:FireServer()
        else
            Nodes.MOUNT_REQUEST_SEAT:FireServer(driverPlayer.UserId, seatPart:GetAttribute("SeatName"))
        end
    end)

    seatPart.Destroying:Once(function()
        knownSeatParts[seatPart :: BasePart] = nil
        removeCallback()
    end)
end

for _, tagged in CollectionService:GetTagged("MountSeat") do
    setupSeatPrompt(tagged)
end
CollectionService:GetInstanceAddedSignal("MountSeat"):Connect(setupSeatPrompt)

-- Catches cases this client wasn't around for the state change that produced current
-- occupancy (e.g. walking up to a mount that already has riders), and is also what hides
-- the owner's own seat prompts.
ProximityPromptService.PromptShown:Connect(function(prompt: ProximityPrompt)
    local seatPart = prompt.Parent
    if not seatPart or not seatPart:HasTag("MountSeat") then
        return
    end
    refreshSeatPrompt(seatPart)
end)
