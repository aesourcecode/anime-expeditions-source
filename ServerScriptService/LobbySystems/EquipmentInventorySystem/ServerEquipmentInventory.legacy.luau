local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Nodes = require(ReplicatedStorage.Nodes)
local Types = require(ReplicatedStorage.Shared.Types)
local PlayerClasses = require(ServerStorage.Modules.PlayerClasses)
local _random = Random.new()

local Equipment = {}

-- // Utils
function Equipment.Add(
    player: Player,
    equipmentName: string,
    quality: number?,
    extraData: {}?,
    ignoreInventoryLimit: boolean?
): string
    local playerClass = PlayerClasses[player]
    assert(playerClass, `PlayerClass not found for {player.Name}`)
    return playerClass:AddEquipment(equipmentName, quality, extraData, ignoreInventoryLimit)
end

function Equipment.Remove(player: Player, equipmentId: string)
    local playerClass = PlayerClasses[player]
    assert(playerClass, `PlayerClass not found for {player.Name}`)
    return playerClass:RemoveEquipment(equipmentId)
end

function Equipment.GetEquippedUnitID(player: Player, equipmentId: string): Types.UnitID
    local playerClass = PlayerClasses[player]
    assert(playerClass, `PlayerClass not found for {player.Name}`)
    return playerClass:GetEquipmentEquippedUnit(equipmentId)
end

function Equipment.UnequipFromEquipmentID(player: Player, equipmentId: string)
    local playerClass = PlayerClasses[player]
    assert(playerClass, `PlayerClass not found for {player.Name}`)

    if not playerClass:IsUnitManagementAllowed() then
        playerClass:SendWarning("You cannot edit your equipment right now!")
        return
    end
    return playerClass:UnequipEquipmentFromEquipmentID(equipmentId)
end

function Equipment.UnequipEquipmentFromSlotIndex(player: Player, unitId: Types.UnitID, slotIndex: number | string)
    local playerClass = PlayerClasses[player]
    assert(playerClass, `PlayerClass not found for {player.Name}`)

    if not playerClass:IsUnitManagementAllowed() then
        playerClass:SendWarning("You cannot edit your team right now!")
        return
    end
    return playerClass:UnequipEquipmentFromSlotIndex(unitId, slotIndex)
end

function Equipment.Equip(player: Player, equipmentId: string, unitId: string, slotIndex: number): boolean
    local playerClass = PlayerClasses[player]
    assert(playerClass, `PlayerClass not found for {player.Name}`)

    if not playerClass:IsUnitManagementAllowed() then
        playerClass:SendWarning("You cannot edit your team right now!")
        return
    end
    return playerClass:EquipEquipment(equipmentId, unitId, slotIndex)
end

function Equipment.Favorite(player: Player, equipmentId: string)
    local playerClass = PlayerClasses[player]
    assert(playerClass, `PlayerClass not found for {player.Name}`)
    return playerClass:FavoriteEquipment(equipmentId)
end

function Equipment.Lock(player: Player, equipmentId: string)
    local playerClass = PlayerClasses[player]
    assert(playerClass, `PlayerClass not found for {player.Name}`)
    return playerClass:LockEquipment(equipmentId)
end

function Equipment.Scrap(player: Player, equipmentIds: { string })
    local playerClass = PlayerClasses[player]

    if not playerClass:IsUnitManagementAllowed() then
        playerClass:SendWarning("You cannot edit your equipment right now!")
        return
    end
    return playerClass:ScrapEquipments(equipmentIds)
end

function Equipment.TryRerollStats(player: Player, equipmentId: string, locked: { string }, clientStats)
    local playerClass = PlayerClasses[player]

    if not playerClass:IsUnitManagementAllowed() then
        playerClass:SendWarning("You cannot edit your equipment right now!")
        return
    end
    return playerClass:RerollEquipmentStats(equipmentId, locked, clientStats)
end

-- // NODE Connections SERVER ONLY
Nodes.EQUIPMENT_REMOVE:IgnoreClient()
Nodes.EQUIPMENT_REMOVE:Connect(Equipment.Remove)

Nodes.EQUIPMENT_ADD:IgnoreClient()
Nodes.EQUIPMENT_ADD:Connect(Equipment.Add)

-- SERVER/CLIENT
Nodes.EQUIPMENT_EQUIP:Connect(Equipment.Equip)
Nodes.EQUIPMENT_UNEQUIP:Connect(Equipment.UnequipFromEquipmentID)

Nodes.EQUIPMENT_FAVORITE:Connect(Equipment.Favorite)
Nodes.EQUIPMENT_LOCK:Connect(Equipment.Lock)

Nodes.EQUIPMENT_SCRAP:Connect(Equipment.Scrap)
Nodes.EQUIPMENT_REROLLSTATS:Connect(Equipment.TryRerollStats)
