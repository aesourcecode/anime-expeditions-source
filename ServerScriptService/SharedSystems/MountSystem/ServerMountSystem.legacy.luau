local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local Players = game:GetService("Players")

local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local PlayerClasses = require(ServerStorage.Modules.PlayerClasses)
local MountPlayerClass = require(script.Parent.MountPlayerClass)
local CosmeticMountBridge = require(script.Parent.CosmeticMountBridge)
local _random = Random.new()

local PlayerMounts = {}
local Cooldowns = {}
local ParticipantOf = {}

-- Occupants
local function requestSeatOnMount(participant: Player, driverUserId: number, seatName: string): boolean
    if Nodes.IS_PLAYER_EMOTING:InvokeSelf(participant) then
        return false
    end
    if PlayerMounts[participant] and PlayerMounts[participant]:HasCosmeticMount() then
        return false
    end
    if ParticipantOf[participant] then
        return false
    end
    if PlayerMounts[participant] and PlayerMounts[participant]:GetRidingMountId() then
        return false
    end
    if typeof(driverUserId) ~= "number" then
        return false
    end

    local driverPlayer = Players:GetPlayerByUserId(driverUserId)
    if not driverPlayer then
        return false
    end
    if driverPlayer == participant then
        return false
    end

    local driverMountClass = PlayerMounts[driverPlayer]
    if not driverMountClass then
        return false
    end

    local mountId = driverMountClass:GetRidingMountId()
    if not mountId then
        return false
    end

    local driverCharacter = driverPlayer.Character
    local mountModel = driverCharacter and driverCharacter:FindFirstChild("Mount_" .. mountId)
    if not mountModel then
        return false
    end

    local playerClass = PlayerClasses[participant]
    if not playerClass then
        return false
    end

    if not playerClass:Debounce("RequestSeat", 1) then
        return false
    end

    local success = driverMountClass:AddParticipant(participant, mountModel, seatName)
    if success then
        ParticipantOf[participant] = driverPlayer
    end
    return success
end

local function requestUnseatFromMount(participant: Player): boolean
    local driverPlayer = ParticipantOf[participant]
    if not driverPlayer then
        return false
    end

    ParticipantOf[participant] = nil
    local driverMountClass = PlayerMounts[driverPlayer]
    if driverMountClass then
        driverMountClass:RemoveParticipant(participant)
    end
    return true
end

-- Non-blocking bind: BIND_TO_PLAYER_CLASSES:InvokeSelf can yield at boot until the binder
-- registers, which would delay every node registration below this line. Connect for
-- future class loads and sweep already-loaded classes instead (no yield between the two,
-- so a player cannot be double-handled).
local function onPlayerClassLoaded(player: Player)
    if PlayerMounts[player] then
        return
    end
    local mountClass = MountPlayerClass.new(player, ParticipantOf)
    PlayerMounts[player] = mountClass
    mountClass.Maid:GiveTask(CosmeticMountBridge.Bind(player, function()
        if mountClass:HasCosmeticMount() then
            requestUnseatFromMount(player)
        end
        mountClass:RefreshCosmetic()
    end, function(unitName, unitData)
        mountClass:ValidateCosmeticMount(unitName, unitData)
    end))
    if player.Character and player:HasAppearanceLoaded() then
        CosmeticMountBridge.Refresh(player)
    end
end

Nodes.PLAYER_CLASS_LOADED:Connect(onPlayerClassLoaded)
for player in PlayerClasses do
    task.spawn(onPlayerClassLoaded, player)
end

Players.PlayerRemoving:Connect(function(player)
    requestUnseatFromMount(player)
    if PlayerMounts[player] then
        PlayerMounts[player]:Destroy()
        PlayerMounts[player] = nil
    end
    Cooldowns[player] = nil
end)

-- Normal mount add/remove/equipping
local function addMount(player: Player, mountName: string, extraData: {}?)
    local playerClass = PlayerClasses[player]
    return playerClass:AddMount(mountName, extraData or {})
end

local function removeMount(player: Player, mountId: string)
    local playerClass = PlayerClasses[player]
    return playerClass:RemoveMount(mountId)
end

local function equipMount(player: Player, mountId: string, mountSlot: number)
    local playerClass = PlayerClasses[player]
    return playerClass:EquipMount(mountId, mountSlot)
end

-- local function unequipMountFromSlotIndex(player: Player, mountSlot: number) local
-- playerClass = PlayerClasses[player] return
-- playerClass:UnequipMountFromSlotIndex(mountSlot) end

-- local function unequipMountFromMountId(player: Player, mountId: string) local
-- playerClass = PlayerClasses[player] return playerClass:UnequipMountFromMountID(mountId)
-- end

local function unequipMountFromSlotIndex(player: Player, mountSlot: number)
    local playerClass = PlayerClasses[player]
    local mountId = playerClass:GetMountIdFromIndex(mountSlot)
    if mountId and PlayerMounts[player] and PlayerMounts[player]:GetRidingMountId() == mountId then
        PlayerMounts[player]:StopRiding()
    end
    return playerClass:UnequipMountFromSlotIndex(mountSlot)
end

local function unequipMountFromMountId(player: Player, mountId: string)
    local playerClass = PlayerClasses[player]
    if PlayerMounts[player] and PlayerMounts[player]:GetRidingMountId() == mountId then
        PlayerMounts[player]:StopRiding()
    end
    return playerClass:UnequipMountFromMountID(mountId)
end

local function isRidingMount(player: Player)
    if ParticipantOf[player] then
        return true
    end
    if not PlayerMounts[player] then
        return false
    end
    return PlayerMounts[player]:GetRidingMountId() ~= nil
end

-- Mount handling
local function requestRideMount(player: Player, slotIndex: number)
    if Cooldowns[player] and tick() - Cooldowns[player] < 0.5 then
        return false
    end
    Cooldowns[player] = tick()

    if PlayerMounts[player] then
        return PlayerMounts[player]:StartRiding(slotIndex)
    end
end

local function requestDismountRide(player: Player, forced: boolean)
    -- Removing the Model cosmetic is the only user-driven exit from a cosmetic ride.
    -- Internal death/character cleanup calls StopRiding directly.
    if PlayerMounts[player] and PlayerMounts[player]:HasCosmeticMount() then
        return false
    end
    if Cooldowns[player] and tick() - Cooldowns[player] < 0.5 and not forced then
        return false
    end
    Cooldowns[player] = tick()

    if PlayerMounts[player] then
        return PlayerMounts[player]:StopRiding()
    end
end

local function dismountIfGroupMount(player: Player)
    if ParticipantOf[player] then
        requestUnseatFromMount(player)
        return
    end

    local mountClass = PlayerMounts[player]
    if not mountClass or not mountClass:GetRidingMountId() then
        return
    end

    local hasPassengers = false
    if mountClass.SeatOccupants then
        for _ in mountClass.SeatOccupants do
            hasPassengers = true
            break
        end
    end

    if hasPassengers then
        requestDismountRide(player, true)
    end
end
-- Server
Nodes.ADD_MOUNT:Connect(addMount)
Nodes.REMOVE_MOUNT:Connect(removeMount)
Nodes.IS_PLAYER_ON_MOUNT:Connect(isRidingMount)

Nodes.ADD_MOUNT:IgnoreClient()
Nodes.REMOVE_MOUNT:IgnoreClient()
Nodes.IS_PLAYER_ON_MOUNT:IgnoreClient()

-- Server & Client
Nodes.MOUNT_EQUIP:Connect(equipMount)
Nodes.MOUNT_UNEQUIP:Connect(unequipMountFromMountId)
Nodes.MOUNT_UNEQUIP_FROM_SLOT_INDEX:Connect(unequipMountFromSlotIndex)

Nodes.MOUNT_REQUEST_RIDE:Connect(requestRideMount)
Nodes.MOUNT_REQUEST_DISMOUNT:Connect(requestDismountRide)

Nodes.MOUNT_REQUEST_SEAT:Connect(requestSeatOnMount)
Nodes.MOUNT_REQUEST_UNSEAT:Connect(requestUnseatFromMount)

Nodes.DISMOUNT_IF_GROUP_MOUNT:Connect(dismountIfGroupMount)
Nodes.DISMOUNT_IF_GROUP_MOUNT:IgnoreClient()
